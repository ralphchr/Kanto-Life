#include "store_rules.h"
#include "pogs_loot.h"

namespace kanto {

StoreItem make_store_item(StoreProduct product) {
    switch (product) {
        case StoreProduct::Candy: return {"candy", "Candy", 1, 30, 30, false};
        case StoreProduct::Chichirya: return {"chichirya", "Chichirya", 7, 10, 10, false};
        case StoreProduct::IceCandy: return {"ice_candy", "Ice Candy", 5, 6, 6, false};
        case StoreProduct::Softdrinks: return {"softdrinks", "Softdrinks", 12, 6, 6, false};
        case StoreProduct::BlindPack: return {"blind_pack", "Blind Pack", 10, 5, 5, false};
        case StoreProduct::BigatSlammer: return {"slammer_bigat", "Bigat Slammer", 25, 1, 1, true};
        case StoreProduct::GilidSlammer: return {"slammer_gilid", "Gilid Slammer", 25, 1, 1, true};
    }
    return {};
}

void restock_item(StoreItem& item, bool already_bought) {
    if (item.one_time) {
        if (already_bought) item.stock = 0;
    } else {
        item.stock = item.daily_stock;
    }
}

StoreShelf::StoreShelf() {
    for (int i = 0; i < kStoreProductCount; ++i)
        products_.insert_back(static_cast<StoreProduct>(i));
}
void StoreShelf::shelf_next() { products_.next(); }
void StoreShelf::shelf_prev() { products_.prev(); }
StoreItem StoreShelf::current_item() const { return make_store_item(products_.current()); }
StoreItem StoreShelf::item_at_offset(int offset) const { return make_store_item(products_.at_offset(offset)); }
int StoreShelf::size() const { return products_.size(); }

void StoreCart::add(StoreProduct product) {
    items_.push(product);
    total_ += make_store_item(product).price;
}
bool StoreCart::undo_last() {
    if (items_.empty()) return false;
    total_ -= make_store_item(items_.pop()).price;
    return true;
}
int StoreCart::cart_total() const { return total_; }
int StoreCart::size() const { return items_.size(); }
bool StoreCart::empty() const { return items_.empty(); }
void StoreCart::clear() { items_.clear(); total_ = 0; }
Vector<StoreProduct> StoreCart::products() const {
    Stack<StoreProduct> temp(items_);
    Stack<StoreProduct> reversed;
    while (!temp.empty()) reversed.push(temp.pop());
    Vector<StoreProduct> result;
    while (!reversed.empty()) result.push_back(reversed.pop());
    return result;
}

StoreRules::StoreRules(GameState& state, unsigned seed)
    : state_(state), rng_(seed), last_restock_day_(state.day()) {
    for (int i = 0; i < kStoreProductCount; ++i) {
        catalog_[i] = make_store_item(static_cast<StoreProduct>(i));
        catalog_index_.put(catalog_[i].id, i);
        sold_ever_[i] = catalog_[i].one_time && state_.item_count(catalog_[i].id) > 0;
        if (sold_ever_[i]) catalog_[i].stock = 0;
        if (!catalog_[i].one_time) {  // a loaded game keeps today's sales, so the shelf is not refilled
            const int left = catalog_[i].daily_stock - state_.store_sold_today(catalog_[i].id);
            catalog_[i].stock = left > 0 ? left : 0;
        }
    }
}

int StoreRules::find_index(const std::string& id) const {
    int index = -1;  // stays -1 when the id is not in the table
    catalog_index_.get(id, index);
    return index;
}

int StoreRules::reserved_count(int index) const {
    int result = 0;
    const Vector<StoreProduct> selected = cart_.products();
    for (int i = 0; i < selected.size(); ++i)
        if (static_cast<int>(selected[i]) == index) ++result;
    return result;
}

bool StoreRules::can_buy_one(int index, std::string& reason) const {
    if (index < 0) { reason = "Unknown item."; return false; }
    const StoreItem& item = catalog_[index];
    if (item.one_time && (sold_ever_[index] || state_.item_count(item.id) > 0)) {
        reason = "Already bought.";
        return false;
    }
    if (item.stock <= reserved_count(index)) {
        reason = "Sold out.";
        return false;
    }
    if (item.one_time && reserved_count(index) > 0) {
        reason = "Already in cart.";
        return false;
    }
    reason.clear();
    return true;
}

bool StoreRules::get_item(const std::string& id, StoreItem& out) const {
    int idx = find_index(id);
    if (idx < 0) return false;
    out = catalog_[idx];
    return true;
}
Vector<StoreItem> StoreRules::visible_items() const {
    Vector<StoreItem> result;
    for (int i = 0; i < 4 && i < shelf_.size(); ++i) {
        const StoreItem def = shelf_.item_at_offset(i);
        result.push_back(catalog_[find_index(def.id)]);
    }
    return result;
}
void StoreRules::shelf_next() { shelf_.shelf_next(); }
void StoreRules::shelf_prev() { shelf_.shelf_prev(); }
bool StoreRules::add_to_cart(const std::string& id, std::string& reason) {
    const int idx = find_index(id);
    if (!can_buy_one(idx, reason)) return false;
    cart_.add(static_cast<StoreProduct>(idx));
    reason.clear();
    return true;
}
bool StoreRules::undo_last() { return cart_.undo_last(); }
int StoreRules::cart_total() const { return cart_.cart_total(); }
int StoreRules::cart_size() const { return cart_.size(); }
Vector<StoreProduct> StoreRules::cart_items() const { return cart_.products(); }

bool StoreRules::checkout(std::string& reason) {
    if (cart_.empty()) { reason = "Cart is empty."; return false; }
    const Vector<StoreProduct> products = cart_.products();
    int amounts[kStoreProductCount]{};
    for (int i = 0; i < products.size(); ++i)
        ++amounts[static_cast<int>(products[i])];
    for (int i = 0; i < kStoreProductCount; ++i) {
        if (amounts[i] == 0) continue;
        const StoreItem& item = catalog_[i];
        if (item.one_time && (sold_ever_[i] || state_.item_count(item.id) > 0)) {
            reason = "Already bought."; return false;
        }
        if (amounts[i] > item.stock) { reason = "Sold out."; return false; }
        if (item.one_time && amounts[i] > 1) { reason = "Already in cart."; return false; }
    }
    if (state_.pesos() < cart_.cart_total()) {
        reason = "Not enough pesos."; return false;
    }
    // All conditions checked; spend is guaranteed to succeed for a valid GameState.
    if (!state_.spend(cart_.cart_total())) {
        reason = "Not enough pesos."; return false;
    }
    last_pack_pogs_.clear();
    last_packs_.clear();
    for (int i = 0; i < kStoreProductCount; ++i) {
        if (amounts[i] == 0) continue;
        StoreItem& item = catalog_[i];
        item.stock -= amounts[i];
        state_.add_store_sold(item.id, amounts[i]);
        if (item.one_time) sold_ever_[i] = true;
        if (i == static_cast<int>(StoreProduct::BlindPack)) {
            // A blind pack is opened on purchase: 3 pogs each, stamped in the album by add_pog.
            for (int pack = 0; pack < amounts[i]; ++pack) {
                BlindPack opened;
                opened.collected_before = state_.album_count();
                roll_blind_pack(rng_, opened.ids);
                for (int k = 0; k < 3; ++k) opened.owned_before[k] = state_.owned_copies(opened.ids[k]);
                for (int k = 0; k < 3; ++k) {
                    state_.add_pog(opened.ids[k]);
                    last_pack_pogs_.push_back(opened.ids[k]);
                }
                last_packs_.push_back(opened);
            }
            continue;
        }
        state_.add_item(item.id, amounts[i]);
        if (i == static_cast<int>(StoreProduct::IceCandy))
            state_.set_buff(Buff::IceCandy, true);
        if (i == static_cast<int>(StoreProduct::Softdrinks))
            state_.set_buff(Buff::Softdrinks, true);
    }
    // Preserve the actual sequence in which the player selected the products.
    for (int i = 0; i < products.size(); ++i) {
        const StoreItem& item = catalog_[static_cast<int>(products[i])];
        history_.push_back(StoreTransaction{item.id, 1, item.price, false});
    }
    cart_.clear();
    reason.clear();
    return true;
}

void StoreRules::restock() {
    for (int i = 0; i < kStoreProductCount; ++i) {
        StoreItem& item = catalog_[i];
        restock_item(item, item.one_time && (sold_ever_[i] || state_.item_count(item.id) > 0));
    }
    last_restock_day_ = state_.day();
}
void StoreRules::sync_day() {
    if (last_restock_day_ != state_.day()) restock();
}
bool StoreRules::customer_arrives(int variant) {
    std::uniform_int_distribution<int> roll(0, 99);
    bool cuts = roll(rng_) < 20;
    customer_arrives(variant, cuts);
    return cuts;
}
void StoreRules::customer_arrives(int variant, bool cuts) {
    if (variant < 0) variant = 0;
    if (variant > 3) variant = 3;
    const StoreCustomer c{variant, cuts, ++customers_seen_};
    if (cuts) line_.push_front(c);
    else line_.push_back(c);
}
bool StoreRules::serve_next_customer(const std::string& item_id, std::string& reason) {
    if (line_.empty()) { reason = "No customers."; return false; }
    const int idx = find_index(item_id);
    if (idx < 0) { reason = "Unknown item."; return false; }
    if (catalog_[idx].one_time && (sold_ever_[idx] || state_.item_count(item_id) > 0)) {
        reason = "Already bought."; return false;
    }
    if (catalog_[idx].stock == 0) { reason = "Sold out."; return false; }
    // NPC can buy the last unit even if the player previously put it in a cart.
    line_.pop_front();
    --catalog_[idx].stock;
    state_.add_store_sold(item_id, 1);
    if (catalog_[idx].one_time) sold_ever_[idx] = true;
    history_.push_back(StoreTransaction{item_id, 1, catalog_[idx].price, true});
    reason.clear();
    return true;
}
int StoreRules::line_size() const { return line_.size(); }
StoreCustomer StoreRules::customer_at(int index) const { return line_.at(index); }
const Vector<StoreTransaction>& StoreRules::history() const { return history_; }

PilaEvents StoreRules::step_pila(double dt_seconds) {
    PilaEvents events;
    if (!(dt_seconds > 0.0)) return events;  // also rejects NaN
    // Serve the front kid every 2 seconds.
    if (line_.empty()) {
        serve_timer_ = 0.0;
    } else {
        serve_timer_ += dt_seconds;
        if (serve_timer_ >= 2.0) {
            serve_timer_ -= 2.0;
            int in_stock[5];  // Candy..BlindPack: the kids never buy the slammers
            int count = 0;
            for (int i = 0; i < 5; ++i)
                if (catalog_[i].stock > 0) in_stock[count++] = i;
            if (count > 0) {
                std::uniform_int_distribution<int> pick(0, count - 1);
                std::string reason;
                serve_next_customer(catalog_[in_stock[pick(rng_)]].id, reason);
            } else {
                line_.pop_front();  // nothing left to buy: the kid goes home
            }
            events.changed = true;
        }
    }
    // A new kid arrives every 1.5-3.5 seconds while fewer than 3 are waiting.
    arrival_timer_ += dt_seconds;
    if (arrival_timer_ >= next_arrival_s_) {
        arrival_timer_ = 0.0;
        next_arrival_s_ = std::uniform_real_distribution<double>(1.5, 3.5)(rng_);
        if (line_.size() < 3) {
            const bool someone_waiting = !line_.empty();
            const bool cut = customer_arrives(std::uniform_int_distribution<int>(0, 3)(rng_));
            events.cut = cut && someone_waiting;
            events.changed = true;
        }
    }
    return events;
}

} // namespace kanto
