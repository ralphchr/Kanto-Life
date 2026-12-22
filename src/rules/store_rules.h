#ifndef KANTO_RULES_STORE_RULES_H
#define KANTO_RULES_STORE_RULES_H

#include "../adt/deque.h"
#include "../adt/dll.h"
#include "../adt/hash_table.h"
#include "../adt/stack.h"
#include "../adt/vector.h"
#include "game_state.h"
#include <random>
#include <string>

namespace kanto {

struct StoreItem {
    std::string id;
    std::string name;
    int price = 0;
    int stock = 0;
    int daily_stock = 0;
    bool one_time = false;
};

enum class StoreProduct {
    Candy = 0, Chichirya, IceCandy, Softdrinks,
    BlindPack, BigatSlammer, GilidSlammer
};
constexpr int kStoreProductCount = 7;

// O(1): creates a catalog record.
StoreItem make_store_item(StoreProduct product);
// O(1): replenishes daily items; permanent purchases cannot restock.
void restock_item(StoreItem& item, bool already_bought = false);

class StoreShelf {
    CircularDll<StoreProduct> products_;
public:
    // O(n): initializes the circular shelf.
    StoreShelf();
    // O(1): advances the shelf selection.
    void shelf_next();
    // O(1): reverses the shelf selection.
    void shelf_prev();
    // O(1): gets the default data for the selected item.
    StoreItem current_item() const;
    // O(min(n, |offset|)): gets default data at a circular offset.
    StoreItem item_at_offset(int offset) const;
    // O(1): gets the number of items.
    int size() const;
};

class StoreCart {
    Stack<StoreProduct> items_;
    int total_ = 0;
public:
    // O(1) amortized: adds a product.
    void add(StoreProduct product);
    // O(1): removes the most recently added product; false if empty.
    bool undo_last();
    // O(1): returns the cart total.
    int cart_total() const;
    // O(1): returns the number of cart entries.
    int size() const;
    // O(1): returns true when empty.
    bool empty() const;
    // O(1): empties the cart.
    void clear();
    // O(n): returns a copy of the ordered cart products.
    Vector<StoreProduct> products() const;
};

struct StoreCustomer {
    int variant = 0;  // store view supports sprite variants 0..3
    bool cutter = false;
    int id = 0;       // arrival number, so the screen can follow one kid through the line
};

struct StoreTransaction {
    std::string id;
    int quantity = 0;
    int unit_price = 0;
    bool npc = false;
};

// What changed in the pila during one step_pila call (the screen redraws and shows a bubble).
struct PilaEvents {
    bool changed = false;  // someone arrived or was served
    bool cut = false;      // the arriving kid singit to the front
};

// One opened blind pack, as the album and bag stood just before it.
struct BlindPack {
    int collected_before = 0;  // different designs in the album
    int ids[3]{};
    int owned_before[3]{};     // GameState::owned_copies of each id
};

// The catalog array keeps the shelf order; a HashTable maps each item id to its place in that array.
// This class is pure C++ and never includes Godot headers.
class StoreRules {
    GameState& state_;
    StoreItem catalog_[kStoreProductCount];
    HashTable<std::string, int> catalog_index_;  // item id -> index in catalog_
    bool sold_ever_[kStoreProductCount]{};
    StoreShelf shelf_;
    StoreCart cart_;
    Deque<StoreCustomer> line_;
    Vector<StoreTransaction> history_;
    Vector<int> last_pack_pogs_;
    Vector<BlindPack> last_packs_;
    std::mt19937 rng_;
    int last_restock_day_;
    int customers_seen_ = 0;
    double arrival_timer_ = 0.0;
    double next_arrival_s_ = 4.0;
    double serve_timer_ = 0.0;

    int find_index(const std::string& id) const;
    int reserved_count(int index) const;
    bool can_buy_one(int index, std::string& reason) const;
public:
    // O(n): initializes the catalog, its id index and local RNG with a reproducible seed.
    explicit StoreRules(GameState& state, unsigned seed = 12345u);
    // O(1) average: obtains an item's current record; false for unknown id.
    bool get_item(const std::string& id, StoreItem& out) const;
    // O(n): reads up to 4 shelf products, including current stock.
    Vector<StoreItem> visible_items() const;
    // O(1): selects the next shelf item.
    void shelf_next();
    // O(1): selects the previous shelf item.
    void shelf_prev();
    // O(c) for a cart of c entries: validates and adds one product; error in reason.
    bool add_to_cart(const std::string& id, std::string& reason);
    // O(1): undoes the most recent cart addition.
    bool undo_last();
    // O(1): returns the amount due.
    int cart_total() const;
    // O(1): returns the number of cart entries.
    int cart_size() const;
    // O(n): reads cart contents for display.
    Vector<StoreProduct> cart_items() const;
    // O(n): validates all purchases, then applies them atomically. Each blind pack adds 3 pogs to the bag.
    bool checkout(std::string& reason);
    // O(1): the pog design ids opened by the last successful checkout (empty if it had no blind pack).
    const Vector<int>& last_pack_pogs() const { return last_pack_pogs_; }
    // O(1): the same pogs grouped by pack, for the opening animation.
    const Vector<BlindPack>& last_packs() const { return last_packs_; }
    // O(n): resets daily stock, keeping purchased one-time slammers unavailable.
    void restock();
    // O(n): restocks if GameState day advanced; call when reentering store.
    void sync_day();
    // O(1) amortized: adds a customer, 20% of arrivals cut in line.
    bool customer_arrives(int variant);
    // O(1) amortized: deterministic injection for tests; true means cutter.
    void customer_arrives(int variant, bool cuts);
    // O(1) average amortized: serves first NPC, buying one specified in-stock item (shared stock).
    bool serve_next_customer(const std::string& item_id, std::string& reason);
    // O(1): returns NPCs waiting in line.
    int line_size() const;
    // O(1): reads a waiting customer by front-first index.
    StoreCustomer customer_at(int index) const;
    // O(1): returns chronological purchase records.
    const Vector<StoreTransaction>& history() const;
    // O(1) amortized: runs the pila clock. A kid arrives every 1.5-3.5 s while fewer than 3 wait (20% singit),
    // and the front kid is served every 2 s, buying one in-stock item from the shared stock.
    PilaEvents step_pila(double dt_seconds);
};

} // namespace kanto
#endif // KANTO_RULES_STORE_RULES_H
