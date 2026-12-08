#include "bunot_session.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

void BunotSession::_bind_methods() {
    ClassDB::bind_method(D_METHOD("setup", "gs", "seed"), &BunotSession::setup);
    ClassDB::bind_method(D_METHOD("get_prize_list"), &BunotSession::get_prize_list);
    ClassDB::bind_method(D_METHOD("get_removed_slots"), &BunotSession::get_removed_slots);
    ClassDB::bind_method(D_METHOD("draw", "index"), &BunotSession::draw);
    ClassDB::bind_method(D_METHOD("ticket_price"), &BunotSession::ticket_price);
    ClassDB::bind_method(D_METHOD("get_board_number"), &BunotSession::get_board_number);
}

void BunotSession::setup(const Ref<KantoGameState>& gs, int64_t seed) {
    game_.reset();
    game_state_ = gs;
    if (game_state_.is_valid()) {
        game_ = std::make_unique<kanto::BunotGame>(game_state_->raw(), static_cast<unsigned>(seed));
    }
}

Array BunotSession::get_prize_list() const {
    Array result;
    if (!game_) return result;
    for (int i = 0; i < 6; ++i) {
        const auto kind = static_cast<kanto::PrizeKind>(i);
        Dictionary entry;
        entry["prize_id"] = StringName(kanto::bunot_prize_id(kind));
        entry["name"] = String(kanto::bunot_prize_name(kind));
        entry["remaining"] = game_->prizes_left(kind);
        result.push_back(entry);
    }
    return result;
}

Array BunotSession::get_removed_slots() const {
    Array result;
    if (game_) {
        for (int i = 0; i < kanto::BunotGame::kSlotCount; ++i) {
            if (game_->slot_removed(i)) result.push_back(i);
        }
    }
    return result;
}

Dictionary BunotSession::draw(int index) {
    const kanto::DrawResult result = game_ ? game_->draw(index) : kanto::DrawResult{};
    Dictionary output;
    output["ok"] = result.ok;
    output["reason"] = game_ ? String(kanto::bunot_error_message(result.error)) :
        String("Bunot-Bunot is not ready.");
    output["number"] = result.number;
    output["prize_id"] = StringName(kanto::bunot_prize_id(result.prize.kind));
    output["prize_name"] = String(kanto::bunot_prize_name(result.prize.kind));
    output["new_board"] = result.new_board;
    output["board_number"] = get_board_number();
    Array ids;
    for (int i = 0; i < result.pog_count; ++i) ids.push_back(result.design_ids[i]);
    output["design_ids"] = ids;
    return output;
}

int BunotSession::ticket_price() const {
    return kanto::BunotGame::kTicketPrice;
}

int BunotSession::get_board_number() const {
    return game_ ? game_->board_number() : 0;
}

}  // namespace godot
