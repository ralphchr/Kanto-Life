#include "../src/rules/store_rules.h"
#include <cassert>
#include <cstdio>

// Called from tests/tests.cpp. Build with -DSTORE_TEST_MAIN to run it on its own.
void test_store_rules() {
    using namespace kanto;
    GameState gs;
    StoreRules store(gs, 123u);
    std::string why;
    StoreItem item;
    assert(store.get_item("candy", item) && item.price == 1 && item.stock == 30);
    assert(!store.get_item("not-real", item));
    assert(!store.add_to_cart("nope", why) && why == "Unknown item.");
    assert(store.visible_items().size() == 4);
    assert(store.visible_items()[0].id == "candy");
    store.shelf_prev();
    assert(store.visible_items()[0].id == "slammer_gilid");
    store.shelf_next();
    assert(store.visible_items()[0].id == "candy");
    assert(store.add_to_cart("candy", why));
    assert(store.add_to_cart("chichirya", why));
    assert(store.cart_total() == 8 && store.cart_size() == 2);
    assert(store.undo_last() && store.cart_total() == 1);
    assert(store.checkout(why) && why.empty());
    assert(gs.pesos() == 49 && gs.item_count("candy") == 1);
    assert(store.history().size() == 1 && store.history()[0].id == "candy");

    // An unaffordable cart is rejected without touching wallet or stock.
    assert(store.add_to_cart("slammer_bigat", why));
    assert(store.add_to_cart("slammer_gilid", why));
    StoreItem before;
    assert(store.get_item("slammer_bigat", before));
    assert(!store.checkout(why) && why == "Not enough pesos.");
    assert(gs.pesos() == 49 && store.cart_total() == 50);
    StoreItem after;
    assert(store.get_item("slammer_bigat", after) && before.stock == after.stock);
    assert(store.undo_last());
    assert(store.checkout(why));
    assert(gs.item_count("slammer_bigat") == 1);
    assert(!store.add_to_cart("slammer_bigat", why) && why == "Already bought.");
    store.restock();
    assert(store.get_item("slammer_bigat", after) && after.stock == 0);
    assert(store.get_item("candy", after) && after.stock == 30);

    // Store owns shared stock, NPC purchases can invalidate player carts.
    for (int i = 0; i < 5; ++i) {
        store.customer_arrives(i % 4, false);
        assert(store.serve_next_customer("ice_candy", why));
    }
    assert(store.get_item("ice_candy", after) && after.stock == 1);
    assert(store.add_to_cart("ice_candy", why));
    store.customer_arrives(0, false);
    assert(store.serve_next_customer("ice_candy", why));
    assert(!store.checkout(why) && why == "Sold out.");
    assert(store.cart_size() == 1);
    assert(store.undo_last());
    assert(!store.add_to_cart("ice_candy", why) && why == "Sold out.");

    // Test cutting into the front of the queue.
    store.customer_arrives(1, false);
    store.customer_arrives(2, false);
    store.customer_arrives(3, true);
    assert(store.line_size() == 3);
    assert(store.customer_at(0).variant == 3 && store.customer_at(0).cutter);
    assert(store.customer_at(1).variant == 1);

    // Special item effects and checkout history.
    gs.earn(100);
    assert(store.add_to_cart("softdrinks", why));
    assert(store.add_to_cart("candy", why));
    assert(store.add_to_cart("chichirya", why));
    assert(store.checkout(why));
    assert(gs.buff_active(Buff::Softdrinks));
    int n = store.history().size();
    assert(store.history()[n-3].id == "softdrinks");
    assert(store.history()[n-2].id == "candy");
    assert(store.history()[n-1].id == "chichirya");
    assert(store.add_to_cart("blind_pack", why));
    int pesos = gs.pesos();
    const int bag_before = gs.bag().size();
    assert(store.checkout(why));
    assert(gs.pesos() == pesos - 10);
    assert(gs.bag().size() == bag_before + 3 && store.last_pack_pogs().size() == 3);
    for (int i = 0; i < 3; ++i) assert(get_pog_design(store.last_pack_pogs()[i]).rarity != PogRarity::Legendary);
    assert(gs.item_count("blind_pack") == 0);  // opened on purchase, not kept as an item
    gs.sleep_to_dawn();
    store.sync_day();
    assert(store.get_item("ice_candy", after) && after.stock == 6);
    assert(store.get_item("slammer_bigat", after) && after.stock == 0);

    // Verify 20% cutter mechanism is repeatable with the supplied seed.
    GameState gs2;
    StoreRules x(gs2, 77u), y(gs2, 77u);
    int cut_count = 0;
    for (int i = 0; i < 100; ++i) {
        bool a = x.customer_arrives(i % 4);
        bool b = y.customer_arrives(i % 4);
        assert(a == b);
        if (a) ++cut_count;
    }
    assert(cut_count > 0 && cut_count < 100);
    // Pila clock: kids arrive and wait (never more than 3), get served, and buy from the shared stock.
    GameState gs3;
    StoreRules pila(gs3, 5u);
    int stock_before = 0, cuts = 0, longest = 0;
    for (int i = 0; i < kStoreProductCount; ++i) {
        StoreItem it;
        assert(pila.get_item(make_store_item(static_cast<StoreProduct>(i)).id, it));
        stock_before += it.stock;
    }
    for (int i = 0; i < 6000; ++i) {  // 600 simulated seconds, so a singit past a waiting kid happens
        const PilaEvents e = pila.step_pila(0.1);
        if (e.cut) ++cuts;
        if (pila.line_size() > longest) longest = pila.line_size();
        assert(pila.line_size() <= 3);
    }
    int npc_sales = 0, stock_after = 0;
    for (int i = 0; i < pila.history().size(); ++i)
        if (pila.history()[i].npc) ++npc_sales;
    for (int i = 0; i < kStoreProductCount; ++i) {
        StoreItem it;
        assert(pila.get_item(make_store_item(static_cast<StoreProduct>(i)).id, it));
        stock_after += it.stock;
    }
    assert(npc_sales >= 10 && stock_before - stock_after == npc_sales);
    assert(cuts > 0 && longest >= 2);
    assert(!pila.step_pila(-1.0).changed);

    // Today's sales survive a save, so a loaded game cannot refill the shelf; dawn restocks.
    GameState gs4;
    gs4.earn(100);
    {
        StoreRules before_save(gs4, 9u);
        std::string r;
        assert(before_save.add_to_cart("candy", r) && before_save.add_to_cart("candy", r));
        assert(before_save.checkout(r));
    }
    GameState loaded;
    assert(loaded.import_state(gs4.export_state()));
    StoreRules after_load(loaded, 9u);
    StoreItem candy;
    assert(after_load.get_item("candy", candy) && candy.stock == 28);
    loaded.sleep_to_dawn();
    after_load.sync_day();
    assert(after_load.get_item("candy", candy) && candy.stock == 30);
    // Blind pack records: two packs in one checkout, replayed against an identical starting state.
    GameState gs5, model;
    StoreRules packs(gs5, 11u);
    assert(packs.add_to_cart("blind_pack", why) && packs.add_to_cart("blind_pack", why));
    assert(packs.checkout(why) && packs.last_packs().size() == 2);
    for (int p = 0; p < 2; ++p) {
        const BlindPack& pack = packs.last_packs()[p];
        assert(pack.collected_before == model.album_count());
        for (int k = 0; k < 3; ++k) {
            assert(pack.ids[k] == packs.last_pack_pogs()[p * 3 + k]);
            assert(pack.owned_before[k] == model.owned_copies(pack.ids[k]));
        }
        for (int k = 0; k < 3; ++k) model.add_pog(pack.ids[k]);
    }

    // In the album but not in the bag still counts as one copy.
    GameState gs6;
    assert(gs6.owned_copies(1) == 2 && gs6.owned_copies(30) == 0);
    for (int id = 1; id <= 30; ++id) gs6.add_pog(id);
    gs6.bag().clear();
    StoreRules full_album(gs6, 11u);
    assert(full_album.add_to_cart("blind_pack", why) && full_album.checkout(why));
    for (int k = 0; k < 3; ++k) assert(full_album.last_packs()[0].owned_before[k] == 1);
    assert(full_album.last_packs()[0].collected_before == 30);
    std::puts("STORE RULES TESTS PASSED");
}

#ifdef STORE_TEST_MAIN
int main() {
    test_store_rules();
    return 0;
}
#endif
