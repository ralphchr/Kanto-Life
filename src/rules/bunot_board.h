#ifndef KANTO_RULES_BUNOT_BOARD_H
#define KANTO_RULES_BUNOT_BOARD_H

#include "../adt/fixed_array.h"
#include <random>

namespace kanto {

// Shared session state: leaving the screen must not replace unopened papers.
// Saved games restore rewards; a loaded game starts a fresh board.
struct BunotBoard {
    FixedArray<int> numbers{30};
    FixedArray<bool> removed{30};
    std::mt19937 rng;
    int board_number = 0;
    int removed_count = 0;
};

}  // namespace kanto
#endif  // KANTO_RULES_BUNOT_BOARD_H
