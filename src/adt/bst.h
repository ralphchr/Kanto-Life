#ifndef KANTO_ADT_BST_H
#define KANTO_ADT_BST_H

namespace kanto {

// Unbalanced Binary Search Tree; demonstrates why sorted inserts degrade to O(n) height.
template <typename K>
class BST {
public:
    // O(1): creates an empty BST.
    BST() : root_(nullptr), count_(0) {}

    // O(n): frees every node in the tree.
    ~BST() {
        destroy(root_);
    }

    // O(n): deep-copies another BST.
    BST(const BST& other) : root_(clone(other.root_)), count_(other.count_) {}

    // O(n): copy-assigns from another BST.
    BST& operator=(const BST& other) {
        if (this == &other) {
            return *this;
        }
        Node* next = clone(other.root_);
        destroy(root_);
        root_ = next;
        count_ = other.count_;
        return *this;
    }

    // O(h): inserts key if not already present (h = tree height, O(n) worst case).
    void insert(const K& key) {
        if (!root_) {
            root_ = new Node(key);
            ++count_;
            return;
        }
        Node* cur = root_;
        while (true) {
            if (key < cur->key) {
                if (!cur->left) {
                    cur->left = new Node(key);
                    ++count_;
                    return;
                }
                cur = cur->left;
            } else if (cur->key < key) {
                if (!cur->right) {
                    cur->right = new Node(key);
                    ++count_;
                    return;
                }
                cur = cur->right;
            } else {
                return;  // Duplicate key: ignore.
            }
        }
    }

    // O(h): returns true if key is in the tree (O(n) worst case).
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

    // O(n): returns the height of the tree (0 for empty, 1 for a single node).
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
        explicit Node(const K& k) : key(k), left(nullptr), right(nullptr) {}
    };

    Node* root_;
    int count_;

    static int max_int(int a, int b) {
        return a > b ? a : b;
    }

    static int node_height(const Node* n) {
        if (!n) {
            return 0;
        }
        return 1 + max_int(node_height(n->left), node_height(n->right));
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
};

}  // namespace kanto

#endif  // KANTO_ADT_BST_H
