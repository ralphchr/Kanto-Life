#include "game_state.h"

#include <random>

namespace kanto {

namespace {
constexpr float kDayLengthSeconds = 600.0f;  // 10 real minutes = 9:00 AM to 10:00 PM (BRIEF §4)
constexpr float kPlayableSpanMinutes =
    static_cast<float>(GameState::kDayEndMinutes - GameState::kDayStartMinutes);
constexpr int kRainFadeMinutes = 10;
constexpr int kOvercastLeadMinutes = 45;
constexpr int kOvercastClearMinutes = 20;

void week_rain_days(int week, int& out_a, int& out_b) {
    int min_a = (week <= 0) ? 1 : 0;
    if (week > 0) {
        int prev_a = 0;
        int prev_b = 0;
        week_rain_days(week - 1, prev_a, prev_b);
        if (prev_b == 6) {
            min_a = 1;
        }
    }
    int pairs_a[21]{};
    int pairs_b[21]{};
    int count = 0;
    for (int a = min_a; a <= 4; ++a) {
        for (int b = a + 2; b <= 6; ++b) {
            pairs_a[count] = a;
            pairs_b[count] = b;
            ++count;
        }
    }
    std::mt19937 rng(0x5241494Eu ^ static_cast<unsigned int>(week * 7919 + 17));
    std::uniform_int_distribution<int> pick(0, count - 1);
    const int idx = pick(rng);
    out_a = pairs_a[idx];
    out_b = pairs_b[idx];
}
}  // namespace

int december_date_for_day(int day) {
    const int date = kFirstDecemberDate + (day - 1);
    if (date < kFirstDecemberDate) {
        return kFirstDecemberDate;
    }
    return date > kLastDecemberDate ? kLastDecemberDate : date;
}

std::string date_label_for_day(int day) {
    return "Dec " + std::to_string(december_date_for_day(day));
}

DayWeather weather_for_day(int day) {
    DayWeather w;
    if (day <= 1) {
        return w;  // Day 1 is always sunny
    }
    const int week = (day - 1) / 7;
    const int dow = (day - 1) % 7;
    int rain_a = -1;
    int rain_b = -1;
    week_rain_days(week, rain_a, rain_b);
    if (dow != rain_a && dow != rain_b) {
        return w;
    }
    std::mt19937 rng(0x4B414E54u ^ static_cast<unsigned int>(day * 104729));
    std::uniform_int_distribution<int> dur_dist(60, 120);
    const int duration = dur_dist(rng);
    const int max_start = 16 * 60;  // 16:00
    const int latest_for_golden_hour = (17 * 60 + 30) - duration;
    const int hi_start = latest_for_golden_hour < max_start ? latest_for_golden_hour : max_start;
    std::uniform_int_distribution<int> start_dist(11 * 60, hi_start);
    w.has_rain = true;
    w.start_minute = start_dist(rng);
    w.end_minute = w.start_minute + duration;
    return w;
}

bool is_raining_at(int day, int minute_of_day) {
    const DayWeather w = weather_for_day(day);
    return w.has_rain && minute_of_day >= w.start_minute && minute_of_day < w.end_minute;
}

float rain_amount_at(int day, int minute_of_day) {
    const DayWeather w = weather_for_day(day);
    if (!w.has_rain || minute_of_day < w.start_minute || minute_of_day >= w.end_minute) {
        return 0.0f;
    }
    const int since_start = minute_of_day - w.start_minute;
    const int until_end = w.end_minute - minute_of_day;
    float amt = 1.0f;
    if (since_start < kRainFadeMinutes) {
        amt = static_cast<float>(since_start + 1) / static_cast<float>(kRainFadeMinutes);
    } else if (until_end < kRainFadeMinutes) {
        amt = static_cast<float>(until_end) / static_cast<float>(kRainFadeMinutes);
    }
    if (amt < 0.0f) {
        amt = 0.0f;
    } else if (amt > 1.0f) {
        amt = 1.0f;
    }
    return amt;
}

float overcast_amount_at(int day, int minute_of_day) {
    const DayWeather w = weather_for_day(day);
    if (!w.has_rain) {
        return 0.0f;
    }
    if (minute_of_day >= w.start_minute && minute_of_day < w.end_minute) {
        return 1.0f;
    }
    if (minute_of_day >= w.start_minute - kOvercastLeadMinutes && minute_of_day < w.start_minute) {
        return static_cast<float>(minute_of_day - (w.start_minute - kOvercastLeadMinutes)) /
               static_cast<float>(kOvercastLeadMinutes);
    }
    if (minute_of_day >= w.end_minute && minute_of_day < w.end_minute + kOvercastClearMinutes) {
        return 1.0f - static_cast<float>(minute_of_day - w.end_minute) /
                          static_cast<float>(kOvercastClearMinutes);
    }
    return 0.0f;
}

int minutes_for_hits(int hits) {
    if (hits < 10) {
        return 10;
    }
    if (hits < 20) {
        return 20;
    }
    return 30;
}

namespace {
struct NpcScheduleEntry {
    const char* id;
    const char* alias;
    int open_minute;
    int close_minute;
    const char* closed_hint;
};

constexpr NpcScheduleEntry kNpcSchedules[] = {
    {"shed", "buboy", 9 * 60, 20 * 60, "Buboy went home. Come back tomorrow."},
    {"court", "patintero", 9 * 60, 18 * 60, "The kids at the court went home. Come back tomorrow."},
    {"bench", "bunot", 9 * 60, 19 * 60, "The kids at the bench went home. Come back tomorrow."},
    {"store", "aling_nena", 9 * 60, 21 * 60, "Aling Nena closed the store. Come back tomorrow."},
};
}  // namespace

bool npc_available(const std::string& id, int minute_of_day) {
    if (id == "bahay") {
        return true;
    }
    for (const auto& entry : kNpcSchedules) {
        if (id == entry.id || id == entry.alias) {
            return minute_of_day >= entry.open_minute && minute_of_day < entry.close_minute;
        }
    }
    return true;
}

bool any_activity_available(int minute_of_day) {
    for (const auto& entry : kNpcSchedules) {
        if (minute_of_day >= entry.open_minute && minute_of_day < entry.close_minute) {
            return true;
        }
    }
    return false;
}

std::string npc_closed_hint(const std::string& spot_id, int minute_of_day) {
    if (!any_activity_available(minute_of_day)) {
        return "It is too late to play. Head home and get some sleep.";
    }
    for (const auto& entry : kNpcSchedules) {
        if (spot_id == entry.id || spot_id == entry.alias) {
            return entry.closed_hint;
        }
    }
    return "It is too late to play. Head home and get some sleep.";
}

GameState::GameState() {
    // Start with P50 and 10 commons across 6 designs so album opens at 6/30 (BRIEF §5).
    static const int kStarterPogs[10] = {1, 1, 2, 2, 3, 3, 4, 4, 5, 6};
    for (int i = 0; i < 10; ++i) {
        add_pog(kStarterPogs[i]);
    }

    // Initialize persistent NPC collections.
    for (int idx = 0; idx < kOpponentCount; ++idx) {
        int buf[kMaxOpponentCollection]{};
        int count = fill_starting_opponent_collection(
            static_cast<OpponentId>(idx), buf, kMaxOpponentCollection);
        for (int i = 0; i < count; ++i) {
            opponent_bags_[idx].push_back(buf[i]);
        }
    }
}

int GameState::pesos() const {
    return pesos_;
}

bool GameState::spend(int amount) {
    if (amount < 0 || pesos_ < amount) {
        return false;
    }
    pesos_ -= amount;
    return true;
}

void GameState::earn(int amount) {
    if (amount > 0) {
        pesos_ += amount;
    }
}

int GameState::item_count(const std::string& item_id) const {
    for (int i = 0; i < items_.size(); ++i) {
        if (items_[i].id == item_id) {
            return items_[i].qty;
        }
    }
    return 0;
}

void GameState::add_item(const std::string& item_id, int qty) {
    if (qty <= 0) {
        return;
    }
    for (int i = 0; i < items_.size(); ++i) {
        if (items_[i].id == item_id) {
            items_[i].qty += qty;
            return;
        }
    }
    items_.push_back(ItemEntry{item_id, qty});
}

bool GameState::use_item(const std::string& item_id) {
    for (int i = 0; i < items_.size(); ++i) {
        if (items_[i].id == item_id && items_[i].qty > 0) {
            --items_[i].qty;
            return true;
        }
    }
    return false;
}

Vector<int>& GameState::bag() {
    return bag_;
}

const Vector<int>& GameState::bag() const {
    return bag_;
}

void GameState::add_pog(int design_id) {
    if (!is_valid_pog_id(design_id)) {
        return;
    }
    bag_.push_back(design_id);
    album_.stamp(design_id);
}

bool GameState::remove_pog(int design_id) {
    for (int i = 0; i < bag_.size(); ++i) {
        if (bag_[i] == design_id) {
            bag_.remove_at(i);
            return true;
        }
    }
    return false;
}

bool GameState::album_has(int design_id) const {
    return album_.has(design_id);
}

int GameState::album_count() const {
    return album_.count();
}

const PogAlbum& GameState::album() const {
    return album_;
}

Vector<int>& GameState::opponent_bag(OpponentId id) {
    int idx = static_cast<int>(id);
    if (idx < 0 || idx >= kOpponentCount) {
        idx = 0;
    }
    return opponent_bags_[idx];
}

const Vector<int>& GameState::opponent_bag(OpponentId id) const {
    int idx = static_cast<int>(id);
    if (idx < 0 || idx >= kOpponentCount) {
        idx = 0;
    }
    return opponent_bags_[idx];
}

Vector<int>& GameState::betting_history() {
    return betting_history_;
}

const Vector<int>& GameState::betting_history() const {
    return betting_history_;
}

void GameState::record_bet(int stake_n) {
    betting_history_.push_back(stake_n);
}

int GameState::day() const {
    return day_;
}

std::string GameState::date_label() const {
    return date_label_for_day(day_);
}

float GameState::time_of_day() const {
    return minute_of_day_ / static_cast<float>(kMinutesPerDay);
}

int GameState::minute_of_day() const {
    int mins = static_cast<int>(minute_of_day_ + 0.0001f);
    if (mins < 0) {
        mins = 0;
    } else if (mins >= kMinutesPerDay) {
        mins = kMinutesPerDay - 1;
    }
    return mins;
}

void GameState::check_curfew() {
    if (!curfew_triggered_today_ && minute_of_day_ >= static_cast<float>(kDayEndMinutes)) {
        curfew_triggered_today_ = true;
        curfew_pending_ = true;
    }
}

void GameState::advance_time(float dt_seconds) {
    if (dt_seconds <= 0.0f) {
        return;
    }
    minute_of_day_ += dt_seconds * (kPlayableSpanMinutes / kDayLengthSeconds);
    if (minute_of_day_ > static_cast<float>(kDayEndMinutes)) {
        minute_of_day_ = static_cast<float>(kDayEndMinutes);
    }
    check_curfew();
}

void GameState::apply_activity_time(int minutes) {
    if (minutes <= 0) {
        return;
    }
    minute_of_day_ += static_cast<float>(minutes);
    if (minute_of_day_ > static_cast<float>(kDayEndMinutes)) {
        minute_of_day_ = static_cast<float>(kDayEndMinutes);
    }
    check_curfew();
}

void GameState::set_minute_of_day(int minute) {
    int wrapped = ((minute % kMinutesPerDay) + kMinutesPerDay) % kMinutesPerDay;
    minute_of_day_ = static_cast<float>(wrapped);
    check_curfew();
}

bool GameState::is_night() const {
    const int mins = minute_of_day();
    return mins >= kNightStartMinutes || mins < kNightEndMinutes;
}

bool GameState::is_raining() const {
    return is_raining_at(day_, minute_of_day());
}

float GameState::rain_amount() const {
    return rain_amount_at(day_, minute_of_day());
}

float GameState::overcast_amount() const {
    return overcast_amount_at(day_, minute_of_day());
}

bool GameState::curfew_reached() const {
    return curfew_pending_;
}

bool GameState::consume_curfew_reached() {
    if (!curfew_pending_) {
        return false;
    }
    curfew_pending_ = false;
    return true;
}

void GameState::sleep_to_dawn() {
    ++day_;
    minute_of_day_ = static_cast<float>(kDayStartMinutes);
    curfew_triggered_today_ = false;
    curfew_pending_ = false;
    patintero_wins_today_ = 0;

    // NPC kids below their minimum stake get +3 commons at dawn (BRIEF §4).
    for (int idx = 0; idx < kOpponentCount; ++idx) {
        auto opp_id = static_cast<OpponentId>(idx);
        const auto& profile = get_opponent_profile(opp_id);
        if (opponent_bags_[idx].size() < profile.min_stake) {
            for (int k = 0; k < 3; ++k) {
                opponent_bags_[idx].push_back(1 + ((day_ + idx + k) % 15));
            }
        }
    }
}

bool GameState::can_pay_patintero() const {
    return patintero_wins_today_ < 3;
}

void GameState::record_patintero_win() {
    ++patintero_wins_today_;
}

bool GameState::buff_active(Buff b) const {
    return buffs_[static_cast<int>(b)];
}

void GameState::set_buff(Buff b, bool on) {
    buffs_[static_cast<int>(b)] = on;
}

}  // namespace kanto
