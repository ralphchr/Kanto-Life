#ifndef KANTO_ADT_AVL_H
#define KANTO_ADT_AVL_H

namespace kanto {

// Self-balancing AVL tree used for the Pog album, keeping O(log n) height on sorted inserts.
template <typename K>
class AVL {
public:
    // O(1): creates an empty AVL tree.
    AVL() : root_(nullptr), count_(0) {}

    // O(n): frees every node in the tree.
    ~AVL() {
        destroy(root_);
    }

    // O(n): deep-copies another AVL tree.
    AVL(const AVL& other) : root_(clone(other.root_)), count_(other.count_) {}

    // O(n): copy-assigns from another AVL tree.
    AVL& operator=(const AVL& other) {
        if (this == &other) {
            return *this;
        }
        Node* next = clone(other.root_);
        destroy(root_);
        root_ = next;
        count_ = other.count_;
        return *this;
    }

    // O(log n): inserts key if not already present and rebalances via rotations.
    void insert(const K& key) {
        bool inserted = false;
        root_ = insert_node(root_, key, inserted);
        if (inserted) {
            ++count_;
        }
    }

    // O(log n): returns true if key is in the tree.
    bool contains(const K& key) const {
        Node* cur = root_;
        while (cur) {
            if (key < cur->key) {
                cur = cur->left;
            } else if (cur->key < key) {
                cur = cur->right;
            } else {
                return true;
            }
        }
        return false;
    }

    // O(1): returns the cached height of the tree (0 for empty, 1 for a single node).
    int height() const {
        return node_height(root_);
    }

    // O(1): returns the number of distinct keys stored.
    int count() const {
        return count_;
    }

    // O(1): returns true if the tree has no keys.
    bool empty() const {
        return count_ == 0;
    }

    // O(n): removes all nodes from the tree.
    void clear() {
        destroy(root_);
        root_ = nullptr;
        count_ = 0;
    }

    // O(n): visits every key in ascending order and calls fn(key).
    template <typename F>
    void in_order(F fn) const {
        traverse_in_order(root_, fn);
    }

    // O(log n + k): visits keys in [lo, hi] in ascending order and calls fn(key).
    template <typename F>
    void range(const K& lo, const K& hi, F fn) const {
        traverse_range(root_, lo, hi, fn);
    }

    // O(n): visits every key with its slot in a complete-tree numbering
    // (root = 1, left child = 2 * slot, right child = 2 * slot + 1). Used to draw the tree.
    template <typename F>
    void for_each_node(F fn) const {
        traverse_nodes(root_, 1, fn);
    }

private:
    struct Node {
        K key;
        Node* left;
        Node* right;
        int height;
        explicit Node(const K& k) : key(k), left(nullptr), right(nullptr), height(1) {}
    };

    Node* root_;
    int count_;

    static int max_int(int a, int b) {
        return a > b ? a : b;
    }

    static int node_height(const Node* n) {
        return n ? n->height : 0;
    }

    static void update_height(Node* n) {
        n->height = 1 + max_int(node_height(n->left), node_height(n->right));
    }

    static int balance_factor(const Node* n) {
        return n ? node_height(n->left) - node_height(n->right) : 0;
    }

    // Right rotation (fixes LL imbalance).
    static Node* rotate_right(Node* y) {
        Node* x = y->left;
        Node* t2 = x->right;
        x->right = y;
        y->left = t2;
        update_height(y);
        update_height(x);
        return x;
    }

    // Left rotation (fixes RR imbalance).
    static Node* rotate_left(Node* x) {
        Node* y = x->right;
        Node* t2 = y->left;
        y->left = x;
        x->right = t2;
        update_height(x);
        update_height(y);
        return y;
    }

    static Node* rebalance(Node* n) {
        update_height(n);
        int bf = balance_factor(n);
        if (bf > 1) {
            if (balance_factor(n->left) < 0) {
                n->left = rotate_left(n->left);  // LR case
            }
            return rotate_right(n);              // LL case
        }
        if (bf < -1) {
            if (balance_factor(n->right) > 0) {
                n->right = rotate_right(n->right);  // RL case
            }
            return rotate_left(n);                  // RR case
        }
        return n;
    }

    static Node* insert_node(Node* n, const K& key, bool& inserted) {
        if (!n) {
            inserted = true;
            return new Node(key);
        }
        if (key < n->key) {
            n->left = insert_node(n->left, key, inserted);
        } else if (n->key < key) {
            n->right = insert_node(n->right, key, inserted);
        } else {
            return n;  // Duplicate key: ignore.
        }
        return rebalance(n);
    }

    static void destroy(Node* n) {
        if (!n) {
            return;
        }
        destroy(n->left);
        destroy(n->right);
        delete n;
    }

    static Node* clone(const Node* n) {
        if (!n) {
            return nullptr;
        }
        Node* copy = new Node(n->key);
        copy->height = n->height;
        copy->left = clone(n->left);
        copy->right = clone(n->right);
        return copy;
    }

    template <typename F>
    static void traverse_nodes(const Node* n, long long slot, F& fn) {
        if (!n) {
            return;
        }
        fn(n->key, slot);
        traverse_nodes(n->left, slot * 2, fn);
        traverse_nodes(n->right, slot * 2 + 1, fn);
    }

    template <typename F>
    static void traverse_in_order(const Node* n, F& fn) {
        if (!n) {
            return;
        }
        traverse_in_order(n->left, fn);
        fn(n->key);
        traverse_in_order(n->right, fn);
    }

    template <typename F>
    static void traverse_range(const Node* n, const K& lo, const K& hi, F& fn) {
        if (!n) {
            return;
        }
        if (lo < n->key) {
            traverse_range(n->left, lo, hi, fn);
        }
        if (!(n->key < lo) && !(hi < n->key)) {
            fn(n->key);
        }
        if (n->key < hi) {
            traverse_range(n->right, lo, hi, fn);
        }
    }
};

}  // namespace kanto

#endif  // KANTO_ADT_AVL_H
