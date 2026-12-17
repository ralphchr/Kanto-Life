#ifndef KANTO_RULES_SAVE_STATE_H
#define KANTO_RULES_SAVE_STATE_H

#include "../adt/vector.h"
#include "event_scheduler.h"
#include "pogs_opponents.h"
#include <string>

namespace kanto {

struct SavedItem {
    std::string id;
    int qty = 0;
};

// Versioned, engine-independent values; the binding layer handles JSON types.
struct SaveData {
    int version = 1;
    int pesos = 50;
    int day = 1;
    float time_of_day = 0.375f;
    int patintero_wins_today = 0;
    Vector<int> bag;
    Vector<int> album;
    Vector<SavedItem> items;
    Vector<SavedItem> store_sold;  // units sold today per store item id (older saves have none)
    // Bunot-Bunot board: number 0 means "no board yet" (older saves, or the screen was never opened).
    int bunot_board_number = 0;
    Vector<int> bunot_numbers;  // the 30 papers, in slot order
    Vector<int> bunot_removed;  // slot indexes already drawn
    Vector<int> opponent_bags[kOpponentCount];
    Vector<int> betting_history;
    bool buffs[2]{false, false};
    bool curfew_triggered_today = false;
    bool curfew_pending = false;
    double elapsed_seconds = 0.0;
    Vector<Event> scheduled_events;
    Vector<Event> pending_events;
};

}  // namespace kanto
#endif  // KANTO_RULES_SAVE_STATE_H
