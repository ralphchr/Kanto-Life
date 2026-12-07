#ifndef KANTO_ADT_HEAP_H
#define KANTO_ADT_HEAP_H

#include <cassert>

namespace kanto {

// Binary min-heap: a parent is never greater than either of its children.
template <typename T>
class Heap {
    T* data_;
    int size_;
    int capacity_;

    void grow() {
        const int next_capacity = capacity_ * 2;
        T* next = new T[next_capacity];
        for (int i = 0; i < size_; ++i) next[i] = data_[i];
        delete[] data_;
        data_ = next;
        capacity_ = next_capacity;
    }

public:
    // O(1): creates an empty heap with eight array slots.
    Heap() : data_(new T[8]), size_(0), capacity_(8) {}

    // O(capacity): releases the underlying array.
    ~Heap() { delete[] data_; }

    // O(capacity): copies values into an independent array.
    Heap(const Heap& other)
        : data_(new T[other.capacity_]), size_(other.size_), capacity_(other.capacity_) {
        for (int i = 0; i < size_; ++i) data_[i] = other.data_[i];
    }

    // O(capacity): replaces the array with an independent copy.
    Heap& operator=(const Heap& other) {
        if (this == &other) return *this;
        T* next = new T[other.capacity_];
        for (int i = 0; i < other.size_; ++i) next[i] = other.data_[i];
        delete[] data_;
        data_ = next;
        size_ = other.size_;
        capacity_ = other.capacity_;
        return *this;
    }

    // O(log n) amortized, O(n) on growth: inserts and moves up past larger parents.
    void push(const T& value) {
        T inserted = value;  // Also supports push(peek_min()) when growth reallocates.
        if (size_ == capacity_) grow();
        int child = size_++;
        while (child > 0) {
            const int parent = (child - 1) / 2;
            if (!(inserted < data_[parent])) break;
            data_[child] = data_[parent];
            child = parent;
        }
        data_[child] = inserted;
    }

    // O(log n): removes the root, moving the last value down; requires !empty().
    T pop_min() {
        assert(!empty());
        T result = data_[0];
        T last = data_[--size_];
        if (size_ == 0) return result;
        int parent = 0;
        while (parent * 2 + 1 < size_) {
            int child = parent * 2 + 1;
            if (child + 1 < size_ && data_[child + 1] < data_[child]) ++child;
            if (!(data_[child] < last)) break;
            data_[parent] = data_[child];
            parent = child;
        }
        data_[parent] = last;
        return result;
    }

    // O(1): reads the smallest value; requires !empty().
    const T& peek_min() const {
        assert(!empty());
        return data_[0];
    }

    // O(1): returns the number of stored values.
    int size() const { return size_; }

    // O(1): reports whether no values remain.
    bool empty() const { return size_ == 0; }

    // O(1): resets logical size while retaining storage.
    void clear() { size_ = 0; }
};

}  // namespace kanto
#endif  // KANTO_ADT_HEAP_H
