#ifndef KANTO_BIND_STORE_SESSION_H
#define KANTO_BIND_STORE_SESSION_H

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>
#include <memory>
#include "kanto_game_state.h"
#include "../rules/store_rules.h"

namespace godot {
// Shared-state C++ bridge. Hub keeps one instance across store visits.
class StoreSession : public RefCounted {
    GDCLASS(StoreSession, RefCounted);
    Ref<KantoGameState> game_state_;
    std::unique_ptr<kanto::StoreRules> rules_;
protected:
    static void _bind_methods();
public:
    void bind_game_state(const Ref<KantoGameState>& game_state);
    int get_pesos() const;
    Array get_visible_items() const;
    Array get_cart_lines() const;
    int get_cart_total() const;
    Array get_pila() const;
    void shelf_next();
    void shelf_prev();
    String add_to_cart(const String& id);
    bool undo_last();
    String checkout();
    Array get_last_packs() const;  // per blind pack of the last checkout: {collected_before, cards}
    Dictionary step_pila(double dt_seconds);  // {changed, cut}: the screen calls this every frame
    void sync_day();
};
} // namespace godot
#endif
