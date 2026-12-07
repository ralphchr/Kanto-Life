#ifndef KANTO_RULES_EVENT_SCHEDULER_H
#define KANTO_RULES_EVENT_SCHEDULER_H

#include "../adt/heap.h"
#include "../adt/vector.h"

namespace kanto {

enum class EventKind { Dawn, CustomerArrives, NightFalls };

struct Event {
    double time = 0.0;  // Absolute scheduler time in real seconds.
    EventKind kind = EventKind::Dawn;
    int number = 0;
    unsigned long long order = 0;

    // O(1): compares time first, then insertion order for stable ties.
    bool operator<(const Event& other) const {
        return time < other.time || (time == other.time && order < other.order);
    }
};

class EventScheduler {
    Heap<Event> events_;
    unsigned long long next_order_ = 0;
public:
    // O(log n) amortized: schedules at an absolute nonnegative time.
    void schedule(EventKind kind, double time, int number = 0);
    // O(log n): removes the next event only if it is due by now.
    bool pop_due(double now, Event& out);
    // O(1): removes all pending events and resets the tie counter.
    void clear();
    // O(n log n): returns pending events in the order they will fire.
    Vector<Event> snapshot() const;
};

}  // namespace kanto
#endif  // KANTO_RULES_EVENT_SCHEDULER_H
