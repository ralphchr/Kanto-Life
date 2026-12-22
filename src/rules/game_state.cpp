#include "game_state.h"

#include <random>
#include <cmath>

namespace kanto {

namespace {
constexpr float kDayLengthSeconds = 600.0f;  // 10 real minutes = 9:00 AM to 10:00 PM (BRIEF §4)
constexpr float kPlayableSpanMinutes =
    static_cast<float>(GameState::kDayEndMinutes - GameState::kDayStartMinutes);
constexpr int kRainFadeMinutes = 10;
constexpr int kOvercastLeadMinutes = 45;
constexpr int kOvercastClearMinutes = 20;
constexpr int kMaxSavedDay = 100000;  // a damaged save beyond this would stall the weather loop

void week_rain_days(int week, int& out_a, int& out_b) {
    // Each week depends on the one before (no rain on two days in a row), so walk up from week 0.
    int previous_b = 0;
    for (int w = 0; w <= week; ++w) {
        const int min_a = (w == 0 || previous_b == 6) ? 1 : 0;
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
        std::mt19937 rng(0x5241494Eu ^ static_cast<unsigned int>(w * 7919 + 17));
        std::uniform_int_distribution<int> pick(0, count - 1);
        const int idx = pick(rng);
        out_a = pairs_a[idx];
        out_b = pairs_b[idx];
        previous_b = out_b;
    }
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
    {"shed", "buboy", 9 * 60, 20 * 60, "The kids at the shed went home. Come back tomorrow."},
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
    int quantity = 0;
    items_.get(item_id, quantity);
    return quantity;
}

void GameState::add_item(const std::string& item_id, int qty) {
    if (qty <= 0) return;
    items_.put(item_id, item_count(item_id) + qty);
}

bool GameState::use_item(const std::string& item_id) {
    const int quantity = item_count(item_id);
    if (quantity <= 0) return false;
    if (quantity == 1) items_.remove(item_id);
    else items_.put(item_id, quantity - 1);
    return true;
}

int GameState::store_sold_today(const std::string& item_id) const {
    int sold = 0;
    store_sold_.get(item_id, sold);
    return sold;
}

void GameState::add_store_sold(const std::string& item_id, int qty) {
    if (qty <= 0) return;
    store_sold_.put(item_id, store_sold_today(item_id) + qty);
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

int GameState::owned_copies(int design_id) const {
    int copies = 0;
    for (int i = 0; i < bag_.size(); ++i) {
        if (bag_[i] == design_id) ++copies;
    }
    return copies == 0 && album_.has(design_id) ? 1 : copies;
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

bool GameState::is_game_over() const {
    return december_date_for_day(day_) >= kDeadlineDate && !album_.is_complete();
}

int GameState::days_to_pasko() const {
    return kDeadlineDate - december_date_for_day(day_);
}

OpponentId GameState::champion() const {
    int best = 0;
    for (int i = 1; i < kOpponentCount; ++i) {
        if (opponent_bags_[i].size() >= opponent_bags_[best].size()) best = i;  // later kids are sharper
    }
    return static_cast<OpponentId>(best);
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

void GameState::advance_clock(double seconds) {
    minute_of_day_ += static_cast<float>(seconds * (kPlayableSpanMinutes / kDayLengthSeconds));
    if (minute_of_day_ > static_cast<float>(kDayEndMinutes)) {
        minute_of_day_ = static_cast<float>(kDayEndMinutes);
    }
    check_curfew();
}

void GameState::advance_time(float dt_seconds) {
    if (!std::isfinite(dt_seconds) || dt_seconds < 0.0f) return;
    const double target = elapsed_seconds_ + dt_seconds;
    Event event;
    while (scheduler_.pop_due(target, event)) {
        advance_clock(event.time - elapsed_seconds_);
        elapsed_seconds_ = event.time;
        if (event.kind == EventKind::Dawn) begin_day();
        pending_events_.push_back(event);
    }
    advance_clock(target - elapsed_seconds_);
    elapsed_seconds_ = target;
}

void GameState::schedule(EventKind kind, double seconds_from_now, int number) {
    if (!std::isfinite(seconds_from_now) || seconds_from_now < 0.0) return;
    scheduler_.schedule(kind, elapsed_seconds_ + seconds_from_now, number);
}

Vector<Event> GameState::drain_events() {
    Vector<Event> result(pending_events_);
    pending_events_.clear();
    return result;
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
    schedule(EventKind::Dawn, 0.0);
    advance_time(0.0f);
}

void GameState::begin_day() {
    ++day_;
    minute_of_day_ = static_cast<float>(kDayStartMinutes);
    curfew_triggered_today_ = false;
    curfew_pending_ = false;
    patintero_wins_today_ = 0;
    store_sold_.clear();  // the store restocks at dawn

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

int GameState::patintero_wins_left() const {
    return patintero_wins_today_ < 3 ? 3 - patintero_wins_today_ : 0;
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

SaveData GameState::export_state() const {
    SaveData data;
    data.pesos = pesos_;
    data.day = day_;
    data.time_of_day = time_of_day();
    data.patintero_wins_today = patintero_wins_today_;
    data.bag = bag_;
    album_.in_order([&](int id) { data.album.push_back(id); });
    items_.for_each([&](const std::string& id, int qty) { data.items.push_back({id, qty}); });
    store_sold_.for_each([&](const std::string& id, int qty) { data.store_sold.push_back({id, qty}); });
    if (bunot_board_.board_number > 0) {
        data.bunot_board_number = bunot_board_.board_number;
        for (int i = 0; i < bunot_board_.numbers.size(); ++i) {
            data.bunot_numbers.push_back(bunot_board_.numbers[i]);
            if (bunot_board_.removed[i]) data.bunot_removed.push_back(i);
        }
    }
    for (int i = 0; i < kOpponentCount; ++i) data.opponent_bags[i] = opponent_bags_[i];
    data.betting_history = betting_history_;
    for (int i = 0; i < 2; ++i) data.buffs[i] = buffs_[i];
    data.curfew_triggered_today = curfew_triggered_today_;
    data.curfew_pending = curfew_pending_;
    data.elapsed_seconds = elapsed_seconds_;
    data.scheduled_events = scheduler_.snapshot();
    data.pending_events = pending_events_;
    return data;
}

namespace {
bool valid_event(const Event& event) {
    return std::isfinite(event.time) && event.time >= 0.0 &&
        (event.kind == EventKind::Dawn || event.kind == EventKind::CustomerArrives ||
         event.kind == EventKind::NightFalls);
}
}

bool GameState::import_state(const SaveData& data) {
    if (data.version != 1 || data.pesos < 0 || data.day < 1 || data.day > kMaxSavedDay ||
        data.patintero_wins_today < 0 ||
        !std::isfinite(data.time_of_day) || data.time_of_day < 0.0f || data.time_of_day >= 1.0f ||
        !std::isfinite(data.elapsed_seconds) || data.elapsed_seconds < 0.0 ||
        (data.curfew_pending && !data.curfew_triggered_today)) return false;

    // Build a candidate first: malformed data must never partly overwrite the live game.
    GameState candidate;
    candidate.bag_.clear();
    candidate.album_.clear();
    for (int i = 0; i < data.album.size(); ++i) {
        const int id = data.album[i];
        if (!is_valid_pog_id(id) || candidate.album_.has(id)) return false;
        candidate.album_.stamp(id);
    }
    for (int i = 0; i < data.bag.size(); ++i) {
        if (!is_valid_pog_id(data.bag[i]) || !candidate.album_.has(data.bag[i])) return false;
        candidate.bag_.push_back(data.bag[i]);
    }
    for (int i = 0; i < data.items.size(); ++i) {
        const SavedItem& item = data.items[i];
        if (item.id.empty() || item.qty <= 0 || candidate.items_.contains(item.id)) return false;
        candidate.items_.put(item.id, item.qty);
    }
    if (data.bunot_board_number < 0 || (data.bunot_board_number == 0 &&
            (data.bunot_numbers.size() > 0 || data.bunot_removed.size() > 0))) return false;
    if (data.bunot_board_number > 0) {
        BunotBoard& board = candidate.bunot_board_;
        // The papers must be exactly 1..30, and at least one stays unopened (a full board is renewed at once).
        if (data.bunot_numbers.size() != board.numbers.size() || data.bunot_removed.size() >= board.numbers.size()) return false;
        board.removed.fill(false);
        bool seen[31]{};
        for (int i = 0; i < data.bunot_numbers.size(); ++i) {
            const int n = data.bunot_numbers[i];
            if (n < 1 || n > 30 || seen[n]) return false;
            seen[n] = true;
            board.numbers[i] = n;
        }
        for (int i = 0; i < data.bunot_removed.size(); ++i) {
            const int slot = data.bunot_removed[i];
            if (!board.removed.in_range(slot) || board.removed[slot]) return false;
            board.removed[slot] = true;
        }
        board.board_number = data.bunot_board_number;
        board.removed_count = data.bunot_removed.size();
    }
    for (int i = 0; i < data.store_sold.size(); ++i) {
        const SavedItem& sold = data.store_sold[i];
        if (sold.id.empty() || sold.qty <= 0 || candidate.store_sold_.contains(sold.id)) return false;
        candidate.store_sold_.put(sold.id, sold.qty);
    }
    for (int i = 0; i < kOpponentCount; ++i) {
        candidate.opponent_bags_[i].clear();
        for (int j = 0; j < data.opponent_bags[i].size(); ++j) {
            const int id = data.opponent_bags[i][j];
            if (!is_valid_pog_id(id)) return false;
            candidate.opponent_bags_[i].push_back(id);
        }
    }
    for (int i = 0; i < data.betting_history.size(); ++i) {
        if (data.betting_history[i] < 1 || data.betting_history[i] > 5) return false;
    }
    Event previous;
    for (int i = 0; i < data.scheduled_events.size(); ++i) {
        const Event& event = data.scheduled_events[i];
        if (!valid_event(event) || event.time < data.elapsed_seconds || (i > 0 && event.time < previous.time)) {
            return false;
        }
        candidate.scheduler_.schedule(event.kind, event.time, event.number);
        previous = event;
    }
    for (int i = 0; i < data.pending_events.size(); ++i) {
        const Event& event = data.pending_events[i];
        if (!valid_event(event) || event.time > data.elapsed_seconds) return false;
    }
    candidate.pending_events_ = data.pending_events;
    candidate.elapsed_seconds_ = data.elapsed_seconds;
    candidate.pesos_ = data.pesos;
    candidate.day_ = data.day;
    candidate.minute_of_day_ = data.time_of_day * kMinutesPerDay;
    candidate.patintero_wins_today_ = data.patintero_wins_today;
    candidate.betting_history_ = data.betting_history;
    candidate.curfew_triggered_today_ = data.curfew_triggered_today;
    candidate.curfew_pending_ = data.curfew_pending;
    for (int i = 0; i < 2; ++i) candidate.buffs_[i] = data.buffs[i];
    *this = candidate;
    return true;
}

}  // namespace kanto
