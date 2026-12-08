#ifndef KANTO_BIND_BUNOT_SESSION_H
#define KANTO_BIND_BUNOT_SESSION_H

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <memory>
#include "kanto_game_state.h"
#include "../rules/bunot_rules.h"

namespace godot {

class BunotSession : public RefCounted {
    GDCLASS(BunotSession, RefCounted);
    Ref<KantoGameState> game_state_;
    std::unique_ptr<kanto::BunotGame> game_;
protected:
    static void _bind_methods();
public:
    void setup(const Ref<KantoGameState>& gs, int64_t seed);
    Array get_prize_list() const;
    Array get_removed_slots() const;
    Dictionary draw(int index);
    int ticket_price() const;
    int get_board_number() const;
};

}  // namespace godot
#endif  // KANTO_BIND_BUNOT_SESSION_H
