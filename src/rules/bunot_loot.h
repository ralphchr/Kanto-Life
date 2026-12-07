#ifndef KANTO_RULES_BUNOT_LOOT_H
#define KANTO_RULES_BUNOT_LOOT_H

#include "pogs_catalogue.h"
#include <random>

// Use Ralph's shared helpers as soon as their header is present.
#if __has_include("pogs_loot.h")
#include "pogs_loot.h"
#endif

namespace kanto {

// O(30): temporary Bunot-only adapter while the shared loot header is unavailable.
inline int bunot_roll_design(PogRarity rarity, std::mt19937& rng) {
#if __has_include("pogs_loot.h")
    return roll_design(rarity, rng);
#else
    int ids[kTotalPogDesigns]{};
    int count = 0;
    for (const PogDesign& design : kPogCatalogue) {
        if (design.rarity == rarity) ids[count++] = design.id;
    }
    std::uniform_int_distribution<int> pick(0, count - 1);
    return ids[pick(rng)];
#endif
}

// O(1): rolls three pogs with the 70/20/9/1 weights in Ralph's task file.
inline void bunot_roll_blind_pack(std::mt19937& rng, int out[3]) {
#if __has_include("pogs_loot.h")
    roll_blind_pack(rng, out);
#else
    std::uniform_int_distribution<int> pick(0, 99);
    for (int i = 0; i < 3; ++i) {
        const int roll = pick(rng);
        const PogRarity rarity = roll < 70 ? PogRarity::Common :
            (roll < 90 ? PogRarity::Uncommon : (roll < 99 ? PogRarity::Rare : PogRarity::Legendary));
        out[i] = bunot_roll_design(rarity, rng);
    }
#endif
}

}  // namespace kanto
#endif  // KANTO_RULES_BUNOT_LOOT_H
