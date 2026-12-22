#include "bunot_rules.h"
#include "pogs_loot.h"

namespace kanto {

const char* bunot_prize_id(PrizeKind kind) {
    switch (kind) {
        case PrizeKind::Nothing: return "nothing";
        case PrizeKind::Candy: return "candy";
        case PrizeKind::Peso5: return "peso5";
        case PrizeKind::BlindPack: return "blind_pack";
        case PrizeKind::RarePog: return "rare_pog";
        case PrizeKind::LegendaryPog: return "legendary_pog";
    }
    return "nothing";
}

const char* bunot_prize_name(PrizeKind kind) {
    switch (kind) {
        case PrizeKind::Nothing: return "Too bad!";
        case PrizeKind::Candy: return "Candy";
        case PrizeKind::Peso5: return "5 Pesos";
        case PrizeKind::BlindPack: return "Blind Pack";
        case PrizeKind::RarePog: return "Rare Pog";
        case PrizeKind::LegendaryPog: return "Legendary Pog";
    }
    return "Too bad!";
}

const char* bunot_error_message(DrawError error) {
    switch (error) {
        case DrawError::None: return "";
        case DrawError::InvalidSlot: return "Pick a paper on the board.";
        case DrawError::SlotAlreadyOpen: return "That paper is already open.";
        case DrawError::NotEnoughPesos: return "Not enough pesos.";
    }
    return "Unable to draw.";
}

BunotGame::BunotGame(GameState& state, unsigned seed)
    : state_(state), board_(state.bunot_board()) {
    // Numbers keep fixed prizes; shuffling only changes their positions.
    const int counts[6] = {10, 8, 5, 4, 2, 1};
    int number = 1;
    for (int kind = 0; kind < 6; ++kind) {
        for (int i = 0; i < counts[kind]; ++i) {
            prizes_.put(number++, Prize{static_cast<PrizeKind>(kind)});
        }
    }
    if (!board_.seeded) {  // once per game session; a loaded board keeps its layout but needs a fresh rng
        board_.seeded = true;
        board_.rng.seed(seed);
        if (board_.board_number == 0) new_board();
    }
}

void BunotGame::new_board() {
    ++board_.board_number;
    board_.removed_count = 0;
    board_.removed.fill(false);
    for (int i = 0; i < kSlotCount; ++i) board_.numbers[i] = i + 1;
    // Fisher-Yates: each remaining position has an equal chance of being chosen.
    for (int i = kSlotCount - 1; i > 0; --i) {
        std::uniform_int_distribution<int> pick(0, i);
        const int other = pick(board_.rng);
        const int temporary = board_.numbers[i];
        board_.numbers[i] = board_.numbers[other];
        board_.numbers[other] = temporary;
    }
}

void BunotGame::award(DrawResult& result) {
    switch (result.prize.kind) {
        case PrizeKind::Nothing: break;
        case PrizeKind::Candy: state_.add_item("candy", 1); break;
        case PrizeKind::Peso5: state_.earn(5); break;
        case PrizeKind::BlindPack:
            result.pog_count = 3;
            roll_blind_pack(board_.rng, result.design_ids);
            break;
        case PrizeKind::RarePog:
            result.pog_count = 1;
            result.design_ids[0] = roll_design(PogRarity::Rare, board_.rng);
            break;
        case PrizeKind::LegendaryPog:
            result.pog_count = 1;
            result.design_ids[0] = board_.board_number % 2 == 1 ? 29 : 30;
            break;
    }
    for (int i = 0; i < result.pog_count; ++i) state_.add_pog(result.design_ids[i]);
}

DrawResult BunotGame::draw(int slot_index) {
    DrawResult result;
    if (!board_.numbers.in_range(slot_index)) {
        result.error = DrawError::InvalidSlot;
        return result;
    }
    if (board_.removed[slot_index]) {
        result.error = DrawError::SlotAlreadyOpen;
        return result;
    }
    if (!state_.spend(kTicketPrice)) {
        result.error = DrawError::NotEnoughPesos;
        return result;
    }
    result.ok = true;
    result.number = board_.numbers[slot_index];
    prizes_.get(result.number, result.prize);
    board_.removed[slot_index] = true;
    ++board_.removed_count;
    award(result);
    if (board_.removed_count == kSlotCount) {
        new_board();
        result.new_board = true;
    }
    return result;
}

int BunotGame::prizes_left(PrizeKind kind) const {
    int count = 0;
    for (int i = 0; i < kSlotCount; ++i) {
        Prize prize;
        if (!board_.removed[i] && prizes_.get(board_.numbers[i], prize) && prize.kind == kind) ++count;
    }
    return count;
}

bool BunotGame::slot_removed(int i) const {
    return board_.removed.in_range(i) && board_.removed[i];
}

int BunotGame::board_number() const {
    return board_.board_number;
}

}  // namespace kanto
