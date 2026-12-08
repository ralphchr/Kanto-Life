#ifndef KANTO_RULES_BUNOT_RULES_H
#define KANTO_RULES_BUNOT_RULES_H

#include "../adt/hash_table.h"
#include "game_state.h"

namespace kanto {

enum class PrizeKind { Nothing, Candy, Peso5, BlindPack, RarePog, LegendaryPog };
enum class DrawError { None, InvalidSlot, SlotAlreadyOpen, NotEnoughPesos };

struct Prize {
    PrizeKind kind = PrizeKind::Nothing;
};

struct DrawResult {
    bool ok = false;
    DrawError error = DrawError::None;
    int number = 0;
    Prize prize;
    int design_ids[3]{};
    int pog_count = 0;
    bool new_board = false;
};

// O(1): maps a prize kind to the visual screen's existing icon id.
const char* bunot_prize_id(PrizeKind kind);
// O(1): returns the English label shown on the board and result card.
const char* bunot_prize_name(PrizeKind kind);
// O(1): returns an English error message, or an empty string on success.
const char* bunot_error_message(DrawError error);

class BunotGame {
    GameState& state_;
    BunotBoard& board_;
    HashTable<int, Prize> prizes_;

    void new_board();
    void award(DrawResult& result);
public:
    static constexpr int kSlotCount = 30;
    static constexpr int kTicketPrice = 5;

    // O(30): builds the fixed prize table and seeds the first board only once.
    BunotGame(GameState& state, unsigned seed);
    // O(1) average: validates, charges and awards; O(30) when renewing the board.
    DrawResult draw(int slot_index);
    // O(30): counts prizes still present among unopened papers.
    int prizes_left(PrizeKind kind) const;
    // O(1): reports removal; invalid indexes return false.
    bool slot_removed(int i) const;
    // O(1): returns the current board number, starting at one.
    int board_number() const;
};

}  // namespace kanto
#endif  // KANTO_RULES_BUNOT_RULES_H
