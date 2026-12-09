#ifndef KANTO_BIND_ADT_LAB_H
#define KANTO_BIND_ADT_LAB_H

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

#include "../adt/avl.h"
#include "../adt/bst.h"
#include "../adt/deque.h"
#include "../adt/dll.h"
#include "../adt/fixed_array.h"
#include "../adt/hash_table.h"
#include "../adt/heap.h"
#include "../adt/stack.h"
#include "../adt/vector.h"

namespace godot {

// One live instance of each team data structure holding ints, for the ADT lab screen.
// The screen only sends operations and draws snapshots; every change happens in the C++ classes.
class AdtLab : public RefCounted {
    GDCLASS(AdtLab, RefCounted);

protected:
    static void _bind_methods();

public:
    static constexpr int kMaxItems = 12;
    static constexpr int kMaxTreeNodes = 15;
    static constexpr int kArraySlots = 8;
    static constexpr int kEmptySlot = -1;

    AdtLab();

    void reset();
    // kind: vector, stack, deque, heap, hash, bst, avl, dll, array. Returns one line about what happened.
    String apply(const String& p_kind, const String& p_op, int p_a, int p_b);
    // items: values to draw. slots: tree [slot, key, ...] or hash [bucket, key, value, ...].
    Dictionary snapshot(const String& p_kind) const;

private:
    kanto::Vector<int> vector_;
    kanto::Stack<int> stack_;
    kanto::Deque<int> deque_;
    kanto::Heap<int> heap_;
    kanto::HashTable<int, int> hash_;
    kanto::BST<int> bst_;
    kanto::AVL<int> avl_;
    kanto::CircularDll<int> dll_;
    kanto::FixedArray<int> array_;
    int hash_buckets_ = 16;  // mirrors the table's growth rule (doubles when 3/4 full) to name buckets

    String apply_list(const String& p_kind, const String& p_op, int p_a);
    String apply_tree(bool p_avl, const String& p_op, int p_a);
    String apply_hash(const String& p_op, int p_a);
    String apply_array(const String& p_op, int p_a, int p_b);
};

}  // namespace godot

#endif  // KANTO_BIND_ADT_LAB_H
