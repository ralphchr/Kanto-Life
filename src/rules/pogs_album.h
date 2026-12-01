#ifndef KANTO_RULES_POGS_ALBUM_H
#define KANTO_RULES_POGS_ALBUM_H

#include "../adt/avl.h"
#include "pogs_catalogue.h"

namespace kanto {

// Pog album backed by an AVL tree keyed by design id (1..30).
// Losing a physical pog never un-stamps its design from the album.
class PogAlbum {
public:
    void stamp(int design_id) {
        if (!is_valid_pog_id(design_id)) {
            return;
        }
        unlocked_.insert(design_id);
    }

    bool has(int design_id) const {
        return unlocked_.contains(design_id);
    }

    int count() const {
        return unlocked_.count();
    }

    bool is_complete() const {
        return unlocked_.count() >= kTotalPogDesigns;
    }

    int height() const {
        return unlocked_.height();
    }

    void clear() {
        unlocked_.clear();
    }

    template <typename F>
    void in_order(F fn) const {
        unlocked_.in_order(fn);
    }

    template <typename F>
    void range(int lo_id, int hi_id, F fn) const {
        unlocked_.range(lo_id, hi_id, fn);
    }

    // Fills out_ids with unlocked design ids in [lo_id, hi_id] and returns the count.
    int collect_range(int lo_id, int hi_id, int* out_ids, int max_out) const {
        int n = 0;
        unlocked_.range(lo_id, hi_id, [&](int id) {
            if (n < max_out) {
                out_ids[n++] = id;
            }
        });
        return n;
    }

private:
    AVL<int> unlocked_;
};

}  // namespace kanto

#endif  // KANTO_RULES_POGS_ALBUM_H
