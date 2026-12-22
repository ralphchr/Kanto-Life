#ifndef KANTO_BIND_KANTO_GAME_STATE_H
#define KANTO_BIND_KANTO_GAME_STATE_H

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

#include "../rules/game_state.h"

namespace godot {

// Godot-facing wrapper around the shared C++ kanto::GameState.
class KantoGameState : public RefCounted {
    GDCLASS(KantoGameState, RefCounted);

protected:
    static void _bind_methods();

public:
    kanto::GameState& raw();
    const kanto::GameState& raw() const;

    int get_pesos() const;
    int get_bag_count() const;
    int get_album_count() const;
    int get_day() const;
    bool is_game_over() const;
    int get_days_to_pasko() const;
    String get_champion() const;  // the rival's id; the screens pick the name
    float get_time_of_day() const;
    int get_minute_of_day() const;
    bool is_night() const;
    bool is_raining() const;
    float get_rain_amount() const;
    float get_overcast_amount() const;
    Dictionary get_weather_for_day(int p_day) const;
    bool is_raining_at(int p_day, int p_minute) const;
    float get_rain_amount_at(int p_day, int p_minute) const;
    bool is_npc_available(const String& p_id) const;
    bool is_npc_available_at(const String& p_id, int p_minute) const;
    bool any_activity_available() const;
    String get_closed_hint(const String& p_spot_id) const;
    bool is_curfew_reached() const;
    bool consume_curfew_reached();
    void advance_time(float p_dt_seconds);
    void apply_activity_time(int p_minutes);
    int minutes_for_hits(int p_hits) const;
    void set_minute_of_day(int p_minute);
    void sleep_to_dawn();
    Dictionary get_hud_summary() const;
    Array get_items() const;  // [{id, qty}, ...] for the Bag screen
    Dictionary export_save() const;
    bool import_save(const Dictionary& data);

private:
    kanto::GameState state_;
};

}  // namespace godot

#endif  // KANTO_BIND_KANTO_GAME_STATE_H
