#ifndef KANTO_ADT_STACK_H
#define KANTO_ADT_STACK_H

#include <cassert>

namespace kanto {

// Dynamic-array stack used for the Pogs pile (pop-roll-restack) and cart undo.
template <typename T>
class Stack {
public:
    // O(1): creates an empty stack with small initial capacity.
    Stack() : data_(new T[8]), size_(0), capacity_(8) {}

    // O(n): releases the underlying array.
    ~Stack() {
        delete[] data_;
    }

    // O(n): deep-copies another stack.
    Stack(const Stack& other)
        : data_(new T[other.capacity_]), size_(other.size_), capacity_(other.capacity_) {
        for (int i = 0; i < size_; ++i) {
            data_[i] = other.data_[i];
        }
    }

    // O(n): copy-assigns from another stack.
    Stack& operator=(const Stack& other) {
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

    // O(1) amortized: pushes value onto the top of the stack.
    void push(const T& value) {
        T copy = value;  // value may refer to an element that grow() is about to delete
        if (size_ == capacity_) {
            grow();
        }
        data_[size_++] = copy;
    }

    // O(1): removes and returns the top element (precondition: !empty()).
    T pop() {
        assert(!empty());
        return data_[--size_];
    }

    // O(1): returns a const reference to the top element (precondition: !empty()).
    const T& top() const {
        assert(!empty());
        return data_[size_ - 1];
    }

    // O(1): returns true if the stack has no elements.
    bool empty() const {
        return size_ == 0;
    }

    // O(1): returns the number of elements currently in the stack.
    int size() const {
        return size_;
    }

    // O(1): removes all elements without freeing the buffer.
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

#endif  // KANTO_ADT_STACK_H
