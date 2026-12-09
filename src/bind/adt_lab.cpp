#include "adt_lab.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

namespace godot {

// godot-cpp finds String + "text" ambiguous (String or StringName), so say which one we mean.
inline String operator+(const String& p_left, const char* p_right) {
    return p_left + String(p_right);
}

namespace {

String num(int v) {
    return String::num_int64(v);
}

String full_message() {
    return "Full: the lab holds " + num(AdtLab::kMaxItems) + " values so the picture stays readable";
}

template <typename Tree>
Dictionary tree_snapshot(const Tree& p_tree) {
    PackedInt32Array slots;
    p_tree.for_each_node([&slots](int key, long long slot) {
        slots.push_back(static_cast<int>(slot));
        slots.push_back(key);
    });
    PackedInt32Array sorted;
    p_tree.in_order([&sorted](int key) { sorted.push_back(key); });
    Dictionary d;
    d["slots"] = slots;
    d["items"] = sorted;
    d["height"] = p_tree.height();
    d["size"] = p_tree.count();
    return d;
}

}  // namespace

void AdtLab::_bind_methods() {
    ClassDB::bind_method(D_METHOD("reset"), &AdtLab::reset);
    ClassDB::bind_method(D_METHOD("apply", "kind", "op", "a", "b"), &AdtLab::apply, DEFVAL(0), DEFVAL(0));
    ClassDB::bind_method(D_METHOD("snapshot", "kind"), &AdtLab::snapshot);
}

AdtLab::AdtLab() : array_(kArraySlots, kEmptySlot) {}

void AdtLab::reset() {
    vector_.clear();
    stack_.clear();
    deque_.clear();
    heap_.clear();
    hash_.clear();
    hash_buckets_ = 16;
    bst_.clear();
    avl_.clear();
    dll_.clear();
    array_.fill(kEmptySlot);
}

String AdtLab::apply(const String& p_kind, const String& p_op, int p_a, int p_b) {
    if (p_kind == "bst") {
        return apply_tree(false, p_op, p_a);
    }
    if (p_kind == "avl") {
        return apply_tree(true, p_op, p_a);
    }
    if (p_kind == "hash") {
        return apply_hash(p_op, p_a);
    }
    if (p_kind == "array") {
        return apply_array(p_op, p_a, p_b);
    }
    return apply_list(p_kind, p_op, p_a);
}

String AdtLab::apply_list(const String& p_kind, const String& p_op, int p_a) {
    if (p_kind == "vector") {
        if (p_op == "push_back") {
            if (vector_.size() >= kMaxItems) return full_message();
            vector_.push_back(p_a);
            return "push_back(" + num(p_a) + ")";
        }
        if (p_op == "pop_back") {
            if (vector_.empty()) return "Empty: nothing to pop";
            const int v = vector_[vector_.size() - 1];
            vector_.pop_back();
            return "pop_back() removed " + num(v);
        }
        if (p_op == "remove_at") {
            if (p_a < 0 || p_a >= vector_.size()) return "No element at index " + num(p_a);
            vector_.remove_at(p_a);
            return "remove_at(" + num(p_a) + ") shifted the rest left";
        }
        if (p_op == "clear") {
            vector_.clear();
            return "clear()";
        }
    } else if (p_kind == "stack") {
        if (p_op == "push") {
            if (stack_.size() >= kMaxItems) return full_message();
            stack_.push(p_a);
            return "push(" + num(p_a) + ")";
        }
        if (p_op == "pop") {
            if (stack_.empty()) return "Empty: nothing to pop";
            return "pop() returned " + num(stack_.pop());
        }
        if (p_op == "top") {
            if (stack_.empty()) return "Empty: no top";
            return "top() is " + num(stack_.top());
        }
        if (p_op == "clear") {
            stack_.clear();
            return "clear()";
        }
    } else if (p_kind == "deque") {
        if (p_op == "push_front" || p_op == "push_back") {
            if (deque_.size() >= kMaxItems) return full_message();
            if (p_op == "push_front") {
                deque_.push_front(p_a);
            } else {
                deque_.push_back(p_a);
            }
            return p_op + "(" + num(p_a) + ")";
        }
        if (p_op == "pop_front" || p_op == "pop_back") {
            if (deque_.empty()) return "Empty: nothing to pop";
            const int v = p_op == "pop_front" ? deque_.pop_front() : deque_.pop_back();
            return p_op + "() returned " + num(v);
        }
        if (p_op == "clear") {
            deque_.clear();
            return "clear()";
        }
    } else if (p_kind == "heap") {
        if (p_op == "push") {
            if (heap_.size() >= kMaxItems) return full_message();
            heap_.push(p_a);
            return "push(" + num(p_a) + ") sifted up to its place";
        }
        if (p_op == "pop_min") {
            if (heap_.empty()) return "Empty: nothing to pop";
            return "pop_min() returned " + num(heap_.pop_min());
        }
        if (p_op == "peek_min") {
            if (heap_.empty()) return "Empty: no minimum";
            return "peek_min() is " + num(heap_.peek_min());
        }
        if (p_op == "clear") {
            heap_.clear();
            return "clear()";
        }
    } else if (p_kind == "dll") {
        if (p_op == "insert_back") {
            if (dll_.size() >= kMaxItems) return full_message();
            dll_.insert_back(p_a);
            return "insert_back(" + num(p_a) + ")";
        }
        if (dll_.empty()) return "Empty: add a value first";
        if (p_op == "next") {
            dll_.next();
            return "next() moved to " + num(dll_.current());
        }
        if (p_op == "prev") {
            dll_.prev();
            return "prev() moved to " + num(dll_.current());
        }
        if (p_op == "remove_current") {
            const int v = dll_.current();
            dll_.remove_current();
            return "remove_current() removed " + num(v);
        }
    }
    return "Unknown operation";
}

String AdtLab::apply_tree(bool p_avl, const String& p_op, int p_a) {
    if (p_op == "insert") {
        const int size = p_avl ? avl_.count() : bst_.count();
        const bool present = p_avl ? avl_.contains(p_a) : bst_.contains(p_a);
        if (present) return num(p_a) + " is already in the tree";
        if (size >= kMaxTreeNodes) return "Full: the lab holds " + num(kMaxTreeNodes) + " keys";
        if (p_avl) {
            avl_.insert(p_a);
        } else {
            bst_.insert(p_a);
        }
        return "insert(" + num(p_a) + ")";
    }
    if (p_op == "contains") {
        const bool found = p_avl ? avl_.contains(p_a) : bst_.contains(p_a);
        return "contains(" + num(p_a) + ") is " + String(found ? "true" : "false");
    }
    if (p_op == "clear") {
        bst_.clear();
        avl_.clear();
        return "clear()";
    }
    return "Unknown operation";
}

String AdtLab::apply_hash(const String& p_op, int p_a) {
    if (p_op == "put") {
        if (!hash_.contains(p_a)) {
            if (hash_.size() >= kMaxItems) return full_message();
            if (hash_.size() + 1 > hash_buckets_ * 3 / 4) {
                hash_buckets_ *= 2;
            }
        }
        hash_.put(p_a, p_a * 10);
        return "put(" + num(p_a) + ", " + num(p_a * 10) + ")";
    }
    if (p_op == "get") {
        int value = 0;
        if (hash_.get(p_a, value)) return "get(" + num(p_a) + ") found " + num(value);
        return "get(" + num(p_a) + ") found nothing";
    }
    if (p_op == "remove") {
        return hash_.remove(p_a) ? "remove(" + num(p_a) + ") unlinked it" : "remove(" + num(p_a) + ") found nothing";
    }
    if (p_op == "clear") {
        hash_.clear();
        return "clear()";
    }
    return "Unknown operation";
}

String AdtLab::apply_array(const String& p_op, int p_a, int p_b) {
    if (p_op == "set") {
        if (!array_.set(p_a, p_b)) return "Index " + num(p_a) + " is out of range (0 to " + num(kArraySlots - 1) + ")";
        return "set(" + num(p_a) + ", " + num(p_b) + ")";
    }
    if (p_op == "get") {
        int value = 0;
        if (!array_.get(p_a, value)) return "Index " + num(p_a) + " is out of range (0 to " + num(kArraySlots - 1) + ")";
        return value == kEmptySlot ? "get(" + num(p_a) + ") is empty" : "get(" + num(p_a) + ") is " + num(value);
    }
    if (p_op == "clear") {
        array_.fill(kEmptySlot);
        return "fill() emptied every slot";
    }
    return "Unknown operation";
}

Dictionary AdtLab::snapshot(const String& p_kind) const {
    if (p_kind == "bst") return tree_snapshot(bst_);
    if (p_kind == "avl") return tree_snapshot(avl_);
    PackedInt32Array items;
    PackedInt32Array slots;
    Dictionary d;
    if (p_kind == "vector") {
        for (int i = 0; i < vector_.size(); ++i) items.push_back(vector_[i]);
    } else if (p_kind == "stack") {
        kanto::Stack<int> copy(stack_);
        PackedInt32Array top_first;
        while (!copy.empty()) top_first.push_back(copy.pop());
        for (int i = top_first.size() - 1; i >= 0; --i) items.push_back(top_first[i]);  // bottom first
    } else if (p_kind == "deque") {
        for (int i = 0; i < deque_.size(); ++i) items.push_back(deque_.at(i));
    } else if (p_kind == "heap") {
        kanto::Heap<int> copy(heap_);
        while (!copy.empty()) items.push_back(copy.pop_min());  // the order pop_min() would hand them out
    } else if (p_kind == "dll") {
        for (int i = 0; i < dll_.size(); ++i) items.push_back(dll_.at_offset(i));  // current first
    } else if (p_kind == "array") {
        for (int i = 0; i < array_.size(); ++i) items.push_back(array_.at(i));
    } else if (p_kind == "hash") {
        hash_.for_each([&](int key, int value) {
            slots.push_back(static_cast<int>(kanto::hash_of(key) % static_cast<unsigned>(hash_buckets_)));
            slots.push_back(key);
            slots.push_back(value);
        });
        d["buckets"] = hash_buckets_;
    }
    d["items"] = items;
    d["slots"] = slots;
    int size = items.size();
    if (p_kind == "hash") size = hash_.size();
    d["size"] = size;
    return d;
}

}  // namespace godot
