#ifndef KANTO_ADT_VECTOR_H
#define KANTO_ADT_VECTOR_H

#include <cassert>

namespace kanto {

// Dynamic array that doubles capacity when full (shared Vector ADT).
template <typename T>
class Vector {
public:
    // O(1): creates an empty vector with small initial capacity.
    Vector() : data_(new T[8]), size_(0), capacity_(8) {}

    // O(n): releases the underlying buffer.
    ~Vector() {
        delete[] data_;
    }

    // O(n): deep-copies another vector.
    Vector(const Vector& other)
        : data_(new T[other.capacity_]), size_(other.size_), capacity_(other.capacity_) {
        for (int i = 0; i < size_; ++i) {
            data_[i] = other.data_[i];
        }
    }

    // O(n): copy-assigns from another vector.
    Vector& operator=(const Vector& other) {
        if (this == &other) {
            return *this;
        }
        T* next = new T[other.capacity_];
        for (int i = 0; i < other.size_; ++i) {
            next[i] = other.data_[i];
        }
        delete[] data_;
        data_ = next;
        size_ = other.size_;
        capacity_ = other.capacity_;
        return *this;
    }

    // O(1) amortized: appends value to the end of the vector.
    void push_back(const T& value) {
        T copy = value;  // value may refer to an element that grow() is about to delete
        if (size_ == capacity_) {
            grow();
        }
        data_[size_++] = copy;
    }

    // O(1): removes the last element (precondition: !empty()).
    void pop_back() {
        assert(!empty());
        --size_;
    }

    // O(1): returns mutable reference to element at index i.
    T& operator[](int i) {
        assert(i >= 0 && i < size_);
        return data_[i];
    }

    // O(1): returns const reference to element at index i.
    const T& operator[](int i) const {
        assert(i >= 0 && i < size_);
        return data_[i];
    }

    // O(n): removes element at index i and shifts subsequent elements left.
    void remove_at(int i) {
        assert(i >= 0 && i < size_);
        for (int j = i; j < size_ - 1; ++j) {
            data_[j] = data_[j + 1];
        }
        --size_;
    }

    // O(1): returns the number of elements stored.
    int size() const {
        return size_;
    }

    // O(1): returns true if the vector is empty.
    bool empty() const {
        return size_ == 0;
    }

    // O(1): removes all elements without freeing capacity.
    void clear() {
        size_ = 0;
    }

private:
    T* data_;
    int size_;
    int capacity_;

    void grow() {
        int next_cap = capacity_ * 2;
        T* next = new T[next_cap];
        for (int i = 0; i < size_; ++i) {
            next[i] = data_[i];
        }
        delete[] data_;
        data_ = next;
        capacity_ = next_cap;
    }
};

}  // namespace kanto

#endif  // KANTO_ADT_VECTOR_H
