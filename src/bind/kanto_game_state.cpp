#include "kanto_game_state.h"

#include <godot_cpp/core/class_db.hpp>

namespace godot {

void KantoGameState::_bind_methods() {
    ClassDB::bind_method(D_METHOD("get_pesos"), &KantoGameState::get_pesos);
    ClassDB::bind_method(D_METHOD("get_bag_count"), &KantoGameState::get_bag_count);
    ClassDB::bind_method(D_METHOD("get_album_count"), &KantoGameState::get_album_count);
    ClassDB::bind_method(D_METHOD("get_day"), &KantoGameState::get_day);
    ClassDB::bind_method(D_METHOD("get_time_of_day"), &KantoGameState::get_time_of_day);
    ClassDB::bind_method(D_METHOD("get_minute_of_day"), &KantoGameState::get_minute_of_day);
    ClassDB::bind_method(D_METHOD("is_night"), &KantoGameState::is_night);
    ClassDB::bind_method(D_METHOD("is_raining"), &KantoGameState::is_raining);
    ClassDB::bind_method(D_METHOD("get_rain_amount"), &KantoGameState::get_rain_amount);
    ClassDB::bind_method(D_METHOD("get_overcast_amount"), &KantoGameState::get_overcast_amount);
    ClassDB::bind_method(D_METHOD("get_weather_for_day", "day"), &KantoGameState::get_weather_for_day);
    ClassDB::bind_method(D_METHOD("is_raining_at", "day", "minute"), &KantoGameState::is_raining_at);
    ClassDB::bind_method(D_METHOD("get_rain_amount_at", "day", "minute"), &KantoGameState::get_rain_amount_at);
    ClassDB::bind_method(D_METHOD("is_npc_available", "id"), &KantoGameState::is_npc_available);
    ClassDB::bind_method(D_METHOD("is_npc_available_at", "id", "minute"), &KantoGameState::is_npc_available_at);
    ClassDB::bind_method(D_METHOD("any_activity_available"), &KantoGameState::any_activity_available);
    ClassDB::bind_method(D_METHOD("get_closed_hint", "spot_id"), &KantoGameState::get_closed_hint);
    ClassDB::bind_method(D_METHOD("is_curfew_reached"), &KantoGameState::is_curfew_reached);
    ClassDB::bind_method(D_METHOD("consume_curfew_reached"), &KantoGameState::consume_curfew_reached);
    ClassDB::bind_method(D_METHOD("advance_time", "dt_seconds"), &KantoGameState::advance_time);
    ClassDB::bind_method(D_METHOD("apply_activity_time", "minutes"), &KantoGameState::apply_activity_time);
    ClassDB::bind_method(D_METHOD("minutes_for_hits", "hits"), &KantoGameState::minutes_for_hits);
    ClassDB::bind_method(D_METHOD("set_minute_of_day", "minute"), &KantoGameState::set_minute_of_day);
    ClassDB::bind_method(D_METHOD("sleep_to_dawn"), &KantoGameState::sleep_to_dawn);
    ClassDB::bind_method(D_METHOD("get_hud_summary"), &KantoGameState::get_hud_summary);
}

kanto::GameState& KantoGameState::raw() {
    return state_;
}

const kanto::GameState& KantoGameState::raw() const {
    return state_;
}

int KantoGameState::get_pesos() const {
    return state_.pesos();
}

int KantoGameState::get_bag_count() const {
    return state_.bag().size();
}

int KantoGameState::get_album_count() const {
    return state_.album_count();
}

int KantoGameState::get_day() const {
    return state_.day();
}

float KantoGameState::get_time_of_day() const {
    return state_.time_of_day();
}

int KantoGameState::get_minute_of_day() const {
    return state_.minute_of_day();
}

bool KantoGameState::is_night() const {
    return state_.is_night();
}

bool KantoGameState::is_raining() const {
    return state_.is_raining();
}

float KantoGameState::get_rain_amount() const {
    return state_.rain_amount();
}

float KantoGameState::get_overcast_amount() const {
    return state_.overcast_amount();
}

Dictionary KantoGameState::get_weather_for_day(int p_day) const {
    const kanto::DayWeather w = kanto::weather_for_day(p_day);
    Dictionary d;
    d["has_rain"] = w.has_rain;
    d["start_minute"] = w.start_minute;
    d["end_minute"] = w.end_minute;
    return d;
}

bool KantoGameState::is_raining_at(int p_day, int p_minute) const {
    return kanto::is_raining_at(p_day, p_minute);
}

float KantoGameState::get_rain_amount_at(int p_day, int p_minute) const {
    return kanto::rain_amount_at(p_day, p_minute);
}

bool KantoGameState::is_npc_available(const String& p_id) const {
    return kanto::npc_available(p_id.utf8().get_data(), state_.minute_of_day());
}

bool KantoGameState::is_npc_available_at(const String& p_id, int p_minute) const {
    return kanto::npc_available(p_id.utf8().get_data(), p_minute);
}

bool KantoGameState::any_activity_available() const {
    return kanto::any_activity_available(state_.minute_of_day());
}

String KantoGameState::get_closed_hint(const String& p_spot_id) const {
    std::string hint = kanto::npc_closed_hint(p_spot_id.utf8().get_data(), state_.minute_of_day());
    return String(hint.c_str());
}

bool KantoGameState::is_curfew_reached() const {
    return state_.curfew_reached();
}

bool KantoGameState::consume_curfew_reached() {
    return state_.consume_curfew_reached();
}

void KantoGameState::advance_time(float p_dt_seconds) {
    state_.advance_time(p_dt_seconds);
}

void KantoGameState::apply_activity_time(int p_minutes) {
    state_.apply_activity_time(p_minutes);
}

int KantoGameState::minutes_for_hits(int p_hits) const {
    return kanto::minutes_for_hits(p_hits);
}

void KantoGameState::set_minute_of_day(int p_minute) {
    state_.set_minute_of_day(p_minute);
}

void KantoGameState::sleep_to_dawn() {
    state_.sleep_to_dawn();
}

Dictionary KantoGameState::get_hud_summary() const {
    Dictionary d;
    d["pesos"] = state_.pesos();
    d["bag_count"] = state_.bag().size();
    d["album_count"] = state_.album_count();
    d["day"] = state_.day();
    d["date"] = String(state_.date_label().c_str());
    d["time_of_day"] = state_.time_of_day();
    d["minute_of_day"] = state_.minute_of_day();
    d["is_night"] = state_.is_night();
    d["is_raining"] = state_.is_raining();
    d["rain_amount"] = state_.rain_amount();
    d["overcast_amount"] = state_.overcast_amount();
    d["curfew_reached"] = state_.curfew_reached();
    return d;
}

}  // namespace godot
