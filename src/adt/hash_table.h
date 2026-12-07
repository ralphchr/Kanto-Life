#ifndef KANTO_ADT_HASH_TABLE_H
#define KANTO_ADT_HASH_TABLE_H

#include <string>

namespace kanto {

// O(1): mixes all bits, including those of negative integer keys.
inline unsigned hash_of(int key) {
    unsigned hash = static_cast<unsigned>(key);
    hash ^= hash >> 16;
    hash *= 0x7feb352du;
    hash ^= hash >> 15;
    hash *= 0x846ca68bu;
    return hash ^ (hash >> 16);
}

// O(length): FNV-1a hashes each byte of the string.
inline unsigned hash_of(const std::string& key) {
    unsigned hash = 2166136261u;
    for (unsigned char byte : key) {
        hash ^= byte;
        hash *= 16777619u;
    }
    return hash;
}

// Each bucket owns a linked chain of pairs whose hashes share a bucket.
template <typename K, typename V>
class HashTable {
    struct Node {
        K key;
        V value;
        Node* next;
    };
    Node** buckets_;
    int bucket_count_;
    int size_;

    void grow() {
        const int next_count = bucket_count_ * 2;
        Node** next = new Node*[next_count]{};
        for (int i = 0; i < bucket_count_; ++i) {
            Node* node = buckets_[i];
            while (node) {
                Node* following = node->next;
                const unsigned bucket = hash_of(node->key) % next_count;
                node->next = next[bucket];
                next[bucket] = node;
                node = following;
            }
        }
        delete[] buckets_;
        buckets_ = next;
        bucket_count_ = next_count;
    }

public:
    // O(1): creates sixteen empty bucket chains.
    HashTable() : buckets_(new Node*[16]{}), bucket_count_(16), size_(0) {}

    // O(b + n): deletes every chain and the bucket array.
    ~HashTable() {
        clear();
        delete[] buckets_;
    }

    // O(b + n): deep-copies all chains without changing the source.
    HashTable(const HashTable& other)
        : buckets_(new Node*[other.bucket_count_]{}),
          bucket_count_(other.bucket_count_), size_(other.size_) {
        for (int i = 0; i < bucket_count_; ++i) {
            Node** tail = &buckets_[i];
            for (const Node* node = other.buckets_[i]; node; node = node->next) {
                *tail = new Node{node->key, node->value, nullptr};
                tail = &(*tail)->next;
            }
        }
    }

    // O(b + n): replaces this table with an independent copy.
    HashTable& operator=(const HashTable& other) {
        if (this == &other) return *this;
        HashTable copy(other);
        Node** old_buckets = buckets_;
        const int old_count = bucket_count_;
        const int old_size = size_;
        buckets_ = copy.buckets_;
        bucket_count_ = copy.bucket_count_;
        size_ = copy.size_;
        copy.buckets_ = old_buckets;
        copy.bucket_count_ = old_count;
        copy.size_ = old_size;
        return *this;
    }

    // O(1) average amortized, O(n) worst: inserts or overwrites a pair.
    void put(const K& key, const V& value) {
        unsigned bucket = hash_of(key) % bucket_count_;
        for (Node* node = buckets_[bucket]; node; node = node->next) {
            if (node->key == key) {
                node->value = value;
                return;
            }
        }
        if (size_ + 1 > bucket_count_ * 3 / 4) {
            grow();
            bucket = hash_of(key) % bucket_count_;
        }
        buckets_[bucket] = new Node{key, value, buckets_[bucket]};
        ++size_;
    }

    // O(1) average, O(n) worst: copies the value out, or returns false.
    bool get(const K& key, V& out) const {
        const unsigned bucket = hash_of(key) % bucket_count_;
        for (const Node* node = buckets_[bucket]; node; node = node->next) {
            if (node->key == key) {
                out = node->value;
                return true;
            }
        }
        return false;
    }

    // O(1) average, O(n) worst: checks whether a key exists.
    bool contains(const K& key) const {
        const unsigned bucket = hash_of(key) % bucket_count_;
        for (const Node* node = buckets_[bucket]; node; node = node->next) {
            if (node->key == key) return true;
        }
        return false;
    }

    // O(1) average, O(n) worst: unlinks and deletes a matching node.
    bool remove(const K& key) {
        const unsigned bucket = hash_of(key) % bucket_count_;
        Node** link = &buckets_[bucket];
        while (*link) {
            Node* node = *link;
            if (node->key == key) {
                *link = node->next;
                delete node;
                --size_;
                return true;
            }
            link = &node->next;
        }
        return false;
    }

    // O(1): returns the number of pairs.
    int size() const { return size_; }

    // O(1): reports whether there are no pairs.
    bool empty() const { return size_ == 0; }

    // O(b + n): deletes all pairs, retaining the b buckets for reuse.
    void clear() {
        for (int i = 0; i < bucket_count_; ++i) {
            Node* node = buckets_[i];
            while (node) {
                Node* following = node->next;
                delete node;
                node = following;
            }
            buckets_[i] = nullptr;
        }
        size_ = 0;
    }

    // O(b + n): visits each pair once; the callback must not modify this table.
    template <typename F>
    void for_each(F f) const {
        for (int i = 0; i < bucket_count_; ++i) {
            for (const Node* node = buckets_[i]; node; node = node->next) {
                f(node->key, node->value);
            }
        }
    }
};

}  // namespace kanto
#endif  // KANTO_ADT_HASH_TABLE_H
