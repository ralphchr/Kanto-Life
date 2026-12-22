#ifndef KANTO_ADT_DEQUE_H
#define KANTO_ADT_DEQUE_H

#include <cassert>

namespace kanto {

// Growing circular-array deque. Logical index i is (start_ + i) % capacity_.
template <typename T>
class Deque {
public:
    // O(1): constructs an empty deque.
    Deque() : data_(new T[8]), start_(0), size_(0), capacity_(8) {}

    // O(n): releases the allocated storage.
    ~Deque() { delete[] data_; }

    // O(n): independently copies all elements in logical order.
    Deque(const Deque& other)
        : data_(new T[other.capacity_]), start_(0), size_(other.size_),
          capacity_(other.capacity_) {
        for (int i = 0; i < size_; ++i) data_[i] = other.at(i);
    }

    // O(n): replaces the deque with an independent copy.
    Deque& operator=(const Deque& other) {
        if (this == &other) return *this;
        T* next = new T[other.capacity_];
        for (int i = 0; i < other.size_; ++i) next[i] = other.at(i);
        delete[] data_;
        data_ = next;
        start_ = 0;
        size_ = other.size_;
        capacity_ = other.capacity_;
        return *this;
    }

    // O(1) amortized: inserts at the back.
    void push_back(const T& value) {
        T copy = value;  // value may refer to an element that grow() is about to delete
        if (size_ == capacity_) grow();
        data_[(start_ + size_) % capacity_] = copy;
        ++size_;
    }

    // O(1) amortized: inserts at the front.
    void push_front(const T& value) {
        T copy = value;  // value may refer to an element that grow() is about to delete
        if (size_ == capacity_) grow();
        start_ = (start_ + capacity_ - 1) % capacity_;
        data_[start_] = copy;
        ++size_;
    }

    // O(1): removes and returns the first element; requires !empty().
    T pop_front() {
        assert(!empty());
        T value = data_[start_];
        start_ = (start_ + 1) % capacity_;
        --size_;
        if (empty()) start_ = 0;
        return value;
    }

    // O(1): removes and returns the last element; requires !empty().
    T pop_back() {
        assert(!empty());
        T value = data_[(start_ + size_ - 1) % capacity_];
        --size_;
        if (empty()) start_ = 0;
        return value;
    }

    // O(1): reads the first element; requires !empty().
    const T& front() const { return at(0); }

    // O(1): reads the last element; requires !empty().
    const T& back() const { return at(size_ - 1); }

    // O(1): reads element at logical index i; requires 0 <= i < size().
    const T& at(int i) const {
        assert(i >= 0 && i < size_);
        return data_[(start_ + i) % capacity_];
    }

    // O(1): reads or updates element at logical index i.
    T& at(int i) {
        assert(i >= 0 && i < size_);
        return data_[(start_ + i) % capacity_];
    }

    // O(1): tests whether the deque is empty.
    bool empty() const { return size_ == 0; }

    // O(1): returns the number of stored elements.
    int size() const { return size_; }

    // O(1): logically removes all elements, retaining the buffer.
    void clear() { size_ = 0; start_ = 0; }

private:
    T* data_;
    int start_;
    int size_;
    int capacity_;

    void grow() {
        int new_capacity = capacity_ * 2;
        T* next = new T[new_capacity];
        for (int i = 0; i < size_; ++i) next[i] = at(i);
        delete[] data_;
        data_ = next;
        start_ = 0;
        capacity_ = new_capacity;
    }
};

} // namespace kanto
#endif // KANTO_ADT_DEQUE_H
