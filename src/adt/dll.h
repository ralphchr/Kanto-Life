
#ifndef KANTO_ADT_DLL_H
#define KANTO_ADT_DLL_H

#include <cassert>

namespace kanto {

template <typename T>
class CircularDll {
private:
    struct Node {
        T value;
        Node* next;
        Node* prev;

        explicit Node(const T& v)
            : value(v), next(this), prev(this) {}
    };

    Node* head_ = nullptr;
    Node* current_ = nullptr;
    int size_ = 0;

public:
    // O(1): constructs an empty list.
    CircularDll() = default;

    // O(n): frees all nodes.
    ~CircularDll() {
        clear();
    }

    // O(n): makes an independent copy.
    CircularDll(const CircularDll& other) {
        copy_from(other);
    }

    // O(n): replaces contents with an independent copy.
    CircularDll& operator=(const CircularDll& other) {
        if (this != &other) {
            CircularDll copy(other);
            swap(copy);
        }
        return *this;
    }

    // O(1): inserts after the last item.
    void insert_back(const T& value) {
        Node* node = new Node(value);

        if (empty()) {
            head_ = node;
            current_ = node;
        } else {
            Node* last = head_->prev;

            node->next = head_;
            node->prev = last;

            last->next = node;
            head_->prev = node;
        }

        ++size_;
    }

    // O(1): removes current, selecting the next node.
    bool remove_current() {
        if (empty()) {
            return false;
        }

        Node* old = current_;

        if (size_ == 1) {
            head_ = nullptr;
            current_ = nullptr;
        } else {
            old->prev->next = old->next;
            old->next->prev = old->prev;

            if (old == head_) {
                head_ = old->next;
            }

            current_ = old->next;
        }

        delete old;
        --size_;
        return true;
    }

    // O(1): reads the selected item.
    const T& current() const {
        assert(!empty());
        return current_->value;
    }

    // O(1): moves to the next item, wrapping around.
    void next() {
        assert(!empty());
        current_ = current_->next;
    }

    // O(1): moves to the previous item, wrapping around.
    void prev() {
        assert(!empty());
        current_ = current_->prev;
    }

    // O(|k| mod n): reads an item relative to current.
    const T& at_offset(int k) const {
        assert(!empty());

        int steps = k % size_;
        Node* node = current_;

        while (steps > 0) {
            node = node->next;
            --steps;
        }

        while (steps < 0) {
            node = node->prev;
            ++steps;
        }

        return node->value;
    }

    // O(1): returns the number of items.
    int size() const {
        return size_;
    }

    // O(1): reports whether the list is empty.
    bool empty() const {
        return size_ == 0;
    }

    // O(n): deletes every node.
    void clear() {
        while (!empty()) {
            remove_current();
        }
    }

private:
    // O(1): exchanges the contents of two lists.
    void swap(CircularDll& other) {
        Node* temp_head = head_;
        head_ = other.head_;
        other.head_ = temp_head;

        Node* temp_current = current_;
        current_ = other.current_;
        other.current_ = temp_current;

        int temp_size = size_;
        size_ = other.size_;
        other.size_ = temp_size;
    }

    // O(n): copies nodes and preserves current position.
    void copy_from(const CircularDll& other) {
        if (other.empty()) {
            return;
        }

        const Node* node = other.head_;

        do {
            insert_back(node->value);

            if (node == other.current_) {
                current_ = head_->prev;
            }

            node = node->next;
        } while (node != other.head_);
    }
};

} // namespace kanto

#endif // KANTO_ADT_DLL_H
