#include "pogs_album_view.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>

#include "../rules/pogs_catalogue.h"

namespace godot {

void PogsAlbumView::_bind_methods() {
    ClassDB::bind_method(D_METHOD("bind_game_state", "game_state"),
                         &PogsAlbumView::bind_game_state);
    ClassDB::bind_method(D_METHOD("stamp", "design_id"), &PogsAlbumView::stamp);
    ClassDB::bind_method(D_METHOD("seed_demo_unlocked"), &PogsAlbumView::seed_demo_unlocked);
    ClassDB::bind_method(D_METHOD("has_design", "design_id"), &PogsAlbumView::has_design);
    ClassDB::bind_method(D_METHOD("get_count"), &PogsAlbumView::get_count);
    ClassDB::bind_method(D_METHOD("get_total"), &PogsAlbumView::get_total);
    ClassDB::bind_method(D_METHOD("get_tree_height"), &PogsAlbumView::get_tree_height);
    ClassDB::bind_method(D_METHOD("get_page", "page_index", "page_size"),
                         &PogsAlbumView::get_page);
}

void PogsAlbumView::bind_game_state(const Ref<KantoGameState>& p_game_state) {
    game_state_ = p_game_state;
}

const kanto::PogAlbum& PogsAlbumView::active_album() const {
    if (game_state_.is_valid()) {
        return game_state_->raw().album();
    }
    return standalone_album_;
}

void PogsAlbumView::stamp(int p_design_id) {
    if (game_state_.is_valid()) {
        game_state_->raw().add_pog(p_design_id);
        return;
    }
    standalone_album_.stamp(p_design_id);
}

void PogsAlbumView::seed_demo_unlocked() {
    if (game_state_.is_valid()) {
        return;
    }
    for (int id = 1; id <= 6; ++id) {
        standalone_album_.stamp(id);
    }
}

bool PogsAlbumView::has_design(int p_design_id) const {
    return active_album().has(p_design_id);
}

int PogsAlbumView::get_count() const {
    return active_album().count();
}

int PogsAlbumView::get_total() const {
    return kanto::kTotalPogDesigns;
}

int PogsAlbumView::get_tree_height() const {
    return active_album().height();
}

Array PogsAlbumView::get_page(int p_page_index, int p_page_size) const {
    Array entries;
    if (p_page_size <= 0) {
        p_page_size = 6;
    }
    if (p_page_index < 0) {
        p_page_index = 0;
    }
    int lo = p_page_index * p_page_size + 1;
    int hi = lo + p_page_size - 1;
    if (lo > kanto::kTotalPogDesigns) {
        return entries;
    }
    if (hi > kanto::kTotalPogDesigns) {
        hi = kanto::kTotalPogDesigns;
    }

    int unlocked_ids[30]{};
    int unlocked_n = active_album().collect_range(lo, hi, unlocked_ids, 30);
    int u_idx = 0;

    for (int id = lo; id <= hi; ++id) {
        bool unlocked = false;
        if (u_idx < unlocked_n && unlocked_ids[u_idx] == id) {
            unlocked = true;
            ++u_idx;
        }
        Dictionary entry;
        entry["id"] = id;
        entry["unlocked"] = unlocked;
        if (unlocked) {
            const auto& d = kanto::get_pog_design(id);
            entry["name"] = String(d.name);
            entry["rarity"] = String(kanto::pog_rarity_label(d.rarity));
        } else {
            entry["name"] = String("?");
            entry["rarity"] = String("Locked");
        }
        entries.append(entry);
    }
    return entries;
}

}  // namespace godot
