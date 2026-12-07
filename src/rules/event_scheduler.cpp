#include "event_scheduler.h"
#include <cmath>

namespace kanto {

void EventScheduler::schedule(EventKind kind, double time, int number) {
    if (!std::isfinite(time) || time < 0.0) return;
    events_.push(Event{time, kind, number, next_order_++});
}

bool EventScheduler::pop_due(double now, Event& out) {
    if (events_.empty() || events_.peek_min().time > now) return false;
    out = events_.pop_min();
    return true;
}

void EventScheduler::clear() {
    events_.clear();
    next_order_ = 0;
}

Vector<Event> EventScheduler::snapshot() const {
    Heap<Event> copy(events_);
    Vector<Event> result;
    while (!copy.empty()) result.push_back(copy.pop_min());
    return result;
}

}  // namespace kanto
