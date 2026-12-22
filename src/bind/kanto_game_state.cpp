#include "kanto_game_state.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <cmath>
#include <limits>

namespace godot {

void KantoGameState::_bind_methods() {
    ClassDB::bind_method(D_METHOD("export_save"), &KantoGameState::export_save);
    ClassDB::bind_method(D_METHOD("import_save", "data"), &KantoGameState::import_save);
    ClassDB::bind_method(D_METHOD("get_pesos"), &KantoGameState::get_pesos);
    ClassDB::bind_method(D_METHOD("get_bag_count"), &KantoGameState::get_bag_count);
    ClassDB::bind_method(D_METHOD("get_album_count"), &KantoGameState::get_album_count);
    ClassDB::bind_method(D_METHOD("get_day"), &KantoGameState::get_day);
    ClassDB::bind_method(D_METHOD("is_game_over"), &KantoGameState::is_game_over);
    ClassDB::bind_method(D_METHOD("get_days_to_pasko"), &KantoGameState::get_days_to_pasko);
    ClassDB::bind_method(D_METHOD("get_champion"), &KantoGameState::get_champion);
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
    ClassDB::bind_method(D_METHOD("get_items"), &KantoGameState::get_items);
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
    state_.drain_events();  // nothing reads fired events, so they would pile up in every save
}

bool KantoGameState::is_game_over() const {
    return state_.is_game_over();
}

int KantoGameState::get_days_to_pasko() const {
    return state_.days_to_pasko();
}

Dictionary KantoGameState::get_champion() const {
    const kanto::OpponentProfile& profile = kanto::get_opponent_profile(state_.champion());
    Dictionary d;
    d["key"] = String(profile.key);
    d["name"] = String(profile.display_name);
    return d;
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

Array KantoGameState::get_items() const {
    Array result;
    const kanto::SaveData data = state_.export_state();
    for (int i = 0; i < data.items.size(); ++i) {
        Dictionary item;
        item["id"] = String(data.items[i].id.c_str());
        item["qty"] = data.items[i].qty;
        result.push_back(item);
    }
    return result;
}

namespace {
Array save_ids(const kanto::Vector<int>& ids) {
    Array result;
    for (int i = 0; i < ids.size(); ++i) result.push_back(ids[i]);
    return result;
}

Array save_events(const kanto::Vector<kanto::Event>& events) {
    Array result;
    for (int i = 0; i < events.size(); ++i) {
        Dictionary entry;
        entry["time"] = events[i].time;
        entry["kind"] = static_cast<int>(events[i].kind);
        entry["number"] = events[i].number;
        result.push_back(entry);
    }
    return result;
}

// JSON represents numbers as floats, so accept only exact, in-range integers.
bool read_int(const Variant& value, int& out) {
    if (value.get_type() != Variant::INT && value.get_type() != Variant::FLOAT) return false;
    const double number = static_cast<double>(value);
    if (!std::isfinite(number) || std::floor(number) != number ||
        number < std::numeric_limits<int>::min() || number > std::numeric_limits<int>::max()) return false;
    out = static_cast<int>(number);
    return true;
}

bool read_number(const Variant& value, double& out) {
    if (value.get_type() != Variant::INT && value.get_type() != Variant::FLOAT) return false;
    out = static_cast<double>(value);
    return std::isfinite(out);
}

bool read_bool(const Variant& value, bool& out) {
    if (value.get_type() != Variant::BOOL) return false;
    out = static_cast<bool>(value);
    return true;
}

bool read_ids(const Variant& value, kanto::Vector<int>& out) {
    if (value.get_type() != Variant::ARRAY) return false;
    const Array entries = value;
    for (int i = 0; i < entries.size(); ++i) {
        int id = 0;
        if (!read_int(entries[i], id)) return false;
        out.push_back(id);
    }
    return true;
}

bool read_events(const Variant& value, kanto::Vector<kanto::Event>& out) {
    if (value.get_type() != Variant::ARRAY) return false;
    const Array entries = value;
    for (int i = 0; i < entries.size(); ++i) {
        if (entries[i].get_type() != Variant::DICTIONARY) return false;
        const Dictionary entry = entries[i];
        kanto::Event event;
        int kind = 0;
        if (!read_number(entry.get("time", Variant()), event.time) ||
            !read_int(entry.get("kind", Variant()), kind) || kind < 0 || kind > 2 ||
            !read_int(entry.get("number", Variant()), event.number)) return false;
        event.kind = static_cast<kanto::EventKind>(kind);
        out.push_back(event);
    }
    return true;
}
}  // namespace

Dictionary KantoGameState::export_save() const {
    const kanto::SaveData data = state_.export_state();
    Dictionary result;
    result["version"] = data.version;
    result["pesos"] = data.pesos;
    result["day"] = data.day;
    result["time_of_day"] = data.time_of_day;
    result["patintero_wins_today"] = data.patintero_wins_today;
    result["bag"] = save_ids(data.bag);
    result["album"] = save_ids(data.album);
    result["betting_history"] = save_ids(data.betting_history);
    Array items;
    for (int i = 0; i < data.items.size(); ++i) {
        Dictionary item;
        item["id"] = String(data.items[i].id.c_str());
        item["qty"] = data.items[i].qty;
        items.push_back(item);
    }
    result["items"] = items;
    Array store_sold;
    for (int i = 0; i < data.store_sold.size(); ++i) {
        Dictionary sold;
        sold["id"] = String(data.store_sold[i].id.c_str());
        sold["qty"] = data.store_sold[i].qty;
        store_sold.push_back(sold);
    }
    result["store_sold"] = store_sold;
    Dictionary bunot;
    bunot["number"] = data.bunot_board_number;
    bunot["numbers"] = save_ids(data.bunot_numbers);
    bunot["removed"] = save_ids(data.bunot_removed);
    result["bunot_board"] = bunot;
    Array opponents;
    for (int i = 0; i < kanto::kOpponentCount; ++i) opponents.push_back(save_ids(data.opponent_bags[i]));
    result["opponent_bags"] = opponents;
    Array buffs;
    for (bool active : data.buffs) buffs.push_back(active);
    result["buffs"] = buffs;
    result["curfew_triggered_today"] = data.curfew_triggered_today;
    result["curfew_pending"] = data.curfew_pending;
    result["elapsed_seconds"] = data.elapsed_seconds;
    result["scheduled_events"] = save_events(data.scheduled_events);
    result["pending_events"] = save_events(data.pending_events);
    return result;
}

bool KantoGameState::import_save(const Dictionary& input) {
    kanto::SaveData data;
    double time = 0.0;
    if (!read_int(input.get("version", Variant()), data.version) ||
        !read_int(input.get("pesos", Variant()), data.pesos) ||
        !read_int(input.get("day", Variant()), data.day) ||
        !read_number(input.get("time_of_day", Variant()), time) ||
        !read_int(input.get("patintero_wins_today", Variant()), data.patintero_wins_today) ||
        !read_ids(input.get("bag", Variant()), data.bag) ||
        !read_ids(input.get("album", Variant()), data.album) ||
        !read_ids(input.get("betting_history", Variant()), data.betting_history) ||
        !read_bool(input.get("curfew_triggered_today", Variant()), data.curfew_triggered_today) ||
        !read_bool(input.get("curfew_pending", Variant()), data.curfew_pending) ||
        !read_number(input.get("elapsed_seconds", Variant()), data.elapsed_seconds) ||
        !read_events(input.get("scheduled_events", Variant()), data.scheduled_events) ||
        !read_events(input.get("pending_events", Variant()), data.pending_events)) return false;
    data.time_of_day = static_cast<float>(time);
    if (!input.has("items") || input["items"].get_type() != Variant::ARRAY ||
        !input.has("opponent_bags") || input["opponent_bags"].get_type() != Variant::ARRAY ||
        !input.has("buffs") || input["buffs"].get_type() != Variant::ARRAY) return false;
    const Array items = input["items"];
    for (int i = 0; i < items.size(); ++i) {
        if (items[i].get_type() != Variant::DICTIONARY) return false;
        const Dictionary entry = items[i];
        kanto::SavedItem item;
        if (!entry.has("id") || entry["id"].get_type() != Variant::STRING ||
            !read_int(entry.get("qty", Variant()), item.qty)) return false;
        const String id = entry["id"];
        item.id = id.utf8().get_data();
        data.items.push_back(item);
    }
    if (input.has("store_sold")) {  // absent in saves from before the store stock was saved
        if (input["store_sold"].get_type() != Variant::ARRAY) return false;
        const Array sold_list = input["store_sold"];
        for (int i = 0; i < sold_list.size(); ++i) {
            if (sold_list[i].get_type() != Variant::DICTIONARY) return false;
            const Dictionary entry = sold_list[i];
            kanto::SavedItem sold;
            if (!entry.has("id") || entry["id"].get_type() != Variant::STRING ||
                !read_int(entry.get("qty", Variant()), sold.qty)) return false;
            const String id = entry["id"];
            sold.id = id.utf8().get_data();
            data.store_sold.push_back(sold);
        }
    }
    if (input.has("bunot_board")) {  // absent in saves from before the board was saved
        if (input["bunot_board"].get_type() != Variant::DICTIONARY) return false;
        const Dictionary bunot = input["bunot_board"];
        if (!read_int(bunot.get("number", Variant()), data.bunot_board_number) ||
            !read_ids(bunot.get("numbers", Variant()), data.bunot_numbers) ||
            !read_ids(bunot.get("removed", Variant()), data.bunot_removed)) return false;
    }
    const Array opponents = input["opponent_bags"];
    const Array buffs = input["buffs"];
    if (opponents.size() != kanto::kOpponentCount || buffs.size() != 2) return false;
    for (int i = 0; i < kanto::kOpponentCount; ++i) {
        if (!read_ids(opponents[i], data.opponent_bags[i])) return false;
    }
    for (int i = 0; i < 2; ++i) if (!read_bool(buffs[i], data.buffs[i])) return false;
    return state_.import_state(data);
}

}  // namespace godot
