#ifndef KANTO_RULES_POGS_LOOT_H
#define KANTO_RULES_POGS_LOOT_H

#include "pogs_catalogue.h"

#include <random>

namespace kanto {

// Returns a random pog design id (1..30) matching the requested rarity.
inline int roll_design(PogRarity rarity, std::mt19937& rng) {
    int ids[kTotalPogDesigns]{};
    int count = 0;
    for (int i = 0; i < kTotalPogDesigns; ++i) {
        if (kPogCatalogue[i].rarity == rarity) {
            ids[count++] = kPogCatalogue[i].id;
        }
    }
    if (count == 0) {
        return 1;
    }
    std::uniform_int_distribution<int> dist(0, count - 1);
    return ids[dist(rng)];
}

// Fills out[3] with 3 random pog design ids: 70% common, 20% uncommon, 10% rare.
// Never legendary: Bunot-Bunot is the only source of the 2 legendaries (BRIEF section 5).
inline void roll_blind_pack(std::mt19937& rng, int out[3]) {
    std::uniform_int_distribution<int> pct(0, 99);
    for (int i = 0; i < 3; ++i) {
        const int roll = pct(rng);
        PogRarity rarity = PogRarity::Common;
        if (roll >= 90) {
            rarity = PogRarity::Rare;
        } else if (roll >= 70) {
            rarity = PogRarity::Uncommon;
        }
        out[i] = roll_design(rarity, rng);
    }
}

}  // namespace kanto

#endif  // KANTO_RULES_POGS_LOOT_H
