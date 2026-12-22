#include "store_session.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/char_string.hpp>
#include <random>
#include <string>
#include "../rules/pogs_catalogue.h"

namespace godot {
namespace {
String as_godot(const std::string& s) { return String::utf8(s.c_str()); }
std::string as_std(const String& s) {
    CharString bytes = s.utf8();
    return std::string(bytes.get_data());
}
String item_hint(const std::string& id) {
    if (id == "candy") return "Sold by the piece.";
    if (id == "ice_candy") return "Patintero: no pause at lines.";
    if (id == "softdrinks") return "Pogs buff: wider sweet spot.";
    if (id == "blind_pack") return "3 random pogs inside!";
    if (id == "slammer_bigat") return "Heavyweight slammer; one-time purchase.";
    if (id == "slammer_gilid") return "Wide-edge slammer; one-time purchase.";
    return "A salty snack.";
}
}
void StoreSession::_bind_methods() {
    ClassDB::bind_method(D_METHOD("bind_game_state", "game_state"), &StoreSession::bind_game_state);
    ClassDB::bind_method(D_METHOD("get_pesos"), &StoreSession::get_pesos);
    ClassDB::bind_method(D_METHOD("get_visible_items"), &StoreSession::get_visible_items);
    ClassDB::bind_method(D_METHOD("get_cart_lines"), &StoreSession::get_cart_lines);
    ClassDB::bind_method(D_METHOD("get_cart_total"), &StoreSession::get_cart_total);
    ClassDB::bind_method(D_METHOD("get_pila"), &StoreSession::get_pila);
    ClassDB::bind_method(D_METHOD("shelf_next"), &StoreSession::shelf_next);
    ClassDB::bind_method(D_METHOD("shelf_prev"), &StoreSession::shelf_prev);
    ClassDB::bind_method(D_METHOD("add_to_cart", "item_id"), &StoreSession::add_to_cart);
    ClassDB::bind_method(D_METHOD("undo_last"), &StoreSession::undo_last);
    ClassDB::bind_method(D_METHOD("checkout"), &StoreSession::checkout);
    ClassDB::bind_method(D_METHOD("get_last_packs"), &StoreSession::get_last_packs);
    ClassDB::bind_method(D_METHOD("step_pila", "dt_seconds"), &StoreSession::step_pila);
    ClassDB::bind_method(D_METHOD("sync_day"), &StoreSession::sync_day);
}
void StoreSession::bind_game_state(const Ref<KantoGameState>& state) {
    game_state_ = state;
    if (game_state_.is_valid()) {
        rules_ = std::make_unique<kanto::StoreRules>(game_state_->raw(), std::random_device{}());  // fresh blind packs every game
    } else {
        rules_.reset();
    }
}
int StoreSession::get_pesos() const {
    return game_state_.is_valid() ? game_state_->get_pesos() : 0;
}
Array StoreSession::get_visible_items() const {
    Array items;
    if (!rules_) return items;
    const auto visible = rules_->visible_items();
    for (int i = 0; i < visible.size(); ++i) {
        const auto& item = visible[i];
        Dictionary d;
        d["id"] = as_godot(item.id);
        d["name"] = as_godot(item.name);
        d["price"] = item.price;
        d["stock"] = item.stock;
        d["tingi"] = item.id == "candy";
        d["buff_text"] = item_hint(item.id);
        items.append(d);
    }
    return items;
}
Array StoreSession::get_cart_lines() const {
    Array lines;
    if (!rules_) return lines;
    const auto products = rules_->cart_items();
    // Preserve cart order; coalesce repeated items for the receipt.
    for (int i = 0; i < products.size(); ++i) {
        const kanto::StoreItem item = kanto::make_store_item(products[i]);
        bool found = false;
        for (int j = 0; j < lines.size(); ++j) {
            Dictionary line = lines[j];
            if (line["id"] == as_godot(item.id)) {
                line["qty"] = int(line["qty"]) + 1;
                line["subtotal"] = int(line["qty"]) * item.price;
                lines[j] = line;
                found = true;
                break;
            }
        }
        if (!found) {
            Dictionary line;
            line["id"] = as_godot(item.id);
            line["name"] = as_godot(item.name);
            line["qty"] = 1;
            line["price"] = item.price;
            line["subtotal"] = item.price;
            lines.append(line);
        }
    }
    return lines;
}
int StoreSession::get_cart_total() const { return rules_ ? rules_->cart_total() : 0; }
Array StoreSession::get_pila() const {
    Array result;
    if (!rules_) return result;
    for (int i = 0; i < rules_->line_size(); ++i) {
        Dictionary d;
        d["variant"] = rules_->customer_at(i).variant;
        d["id"] = rules_->customer_at(i).id;
        result.append(d);
    }
    return result;
}
void StoreSession::shelf_next() { if (rules_) rules_->shelf_next(); }
void StoreSession::shelf_prev() { if (rules_) rules_->shelf_prev(); }
String StoreSession::add_to_cart(const String& id) {
    if (!rules_) return "Store is not initialized.";
    std::string reason;
    return rules_->add_to_cart(as_std(id), reason) ? String() : as_godot(reason);
}
bool StoreSession::undo_last() { return rules_ && rules_->undo_last(); }
String StoreSession::checkout() {
    if (!rules_) return "Store is not initialized.";
    std::string reason;
    return rules_->checkout(reason) ? String() : as_godot(reason);
}
Array StoreSession::get_last_packs() const {
    Array result;
    if (!rules_) return result;
    const auto& packs = rules_->last_packs();
    for (int i = 0; i < packs.size(); ++i) {
        Array cards;
        for (int k = 0; k < 3; ++k) {
            const auto& design = kanto::get_pog_design(packs[i].ids[k]);
            Dictionary card;
            card["number"] = packs[i].ids[k];
            card["name"] = as_godot(design.name);
            card["rarity"] = String(kanto::pog_rarity_label(design.rarity));
            card["rarity_index"] = static_cast<int>(design.rarity);
            card["owned_before"] = packs[i].owned_before[k];
            cards.append(card);
        }
        Dictionary pack;
        pack["collected_before"] = packs[i].collected_before;
        pack["cards"] = cards;
        result.append(pack);
    }
    return result;
}
Dictionary StoreSession::step_pila(double dt_seconds) {
    Dictionary result;
    kanto::PilaEvents events;
    if (rules_) events = rules_->step_pila(dt_seconds);
    result["changed"] = events.changed;
    result["cut"] = events.cut;
    return result;
}
void StoreSession::sync_day() { if (rules_) rules_->sync_day(); }
} // namespace godot
