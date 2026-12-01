#ifndef KANTO_RULES_POGS_CATALOGUE_H
#define KANTO_RULES_POGS_CATALOGUE_H

namespace kanto {

constexpr int kTotalPogDesigns = 30;

enum class PogRarity {
    Common = 0,
    Uncommon = 1,
    Rare = 2,
    Legendary = 3,
};

struct PogDesign {
    int id;  // 1..30
    const char* name;
    PogRarity rarity;
};

// 30 designs: 15 common (1..15), 8 uncommon (16..23), 5 rare (24..28), 2 legendary (29..30).
inline const PogDesign kPogCatalogue[kTotalPogDesigns] = {
    {1,  "Tsinelas",        PogRarity::Common},
    {2,  "Jolen",           PogRarity::Common},
    {3,  "Sipa",            PogRarity::Common},
    {4,  "Teks",            PogRarity::Common},
    {5,  "Turumpo",         PogRarity::Common},
    {6,  "Saranggola",      PogRarity::Common},
    {7,  "Fishball",        PogRarity::Common},
    {8,  "Kwek-Kwek",       PogRarity::Common},
    {9,  "Taho",            PogRarity::Common},
    {10, "Halo-Halo",       PogRarity::Common},
    {11, "Sorbetes",        PogRarity::Common},
    {12, "Pandesal",        PogRarity::Common},
    {13, "Jeepney",         PogRarity::Common},
    {14, "Tricycle",        PogRarity::Common},
    {15, "Banderitas",      PogRarity::Common},
    {16, "Poso",            PogRarity::Uncommon},
    {17, "Sari-Sari",       PogRarity::Uncommon},
    {18, "Karinderya",      PogRarity::Uncommon},
    {19, "Capiz",           PogRarity::Uncommon},
    {20, "Yero",            PogRarity::Uncommon},
    {21, "Sampayan",        PogRarity::Uncommon},
    {22, "Patintero",       PogRarity::Uncommon},
    {23, "Luksong Baka",    PogRarity::Uncommon},
    {24, "Aso sa Kanto",    PogRarity::Rare},
    {25, "Pusa sa Bubong",  PogRarity::Rare},
    {26, "Videoke King",    PogRarity::Rare},
    {27, "Gintong Pamato",  PogRarity::Rare},
    {28, "Poste sa Takipsilim", PogRarity::Rare},
    {29, "Alamat ng Kanto", PogRarity::Legendary},
    {30, "Hari ng Pogs",    PogRarity::Legendary},
};

inline bool is_valid_pog_id(int design_id) {
    return design_id >= 1 && design_id <= kTotalPogDesigns;
}

inline const PogDesign& get_pog_design(int design_id) {
    if (!is_valid_pog_id(design_id)) {
        return kPogCatalogue[0];
    }
    return kPogCatalogue[design_id - 1];
}

inline const char* pog_rarity_label(PogRarity r) {
    switch (r) {
        case PogRarity::Common:    return "Common";
        case PogRarity::Uncommon:  return "Uncommon";
        case PogRarity::Rare:      return "Rare";
        case PogRarity::Legendary: return "Legendary";
    }
    return "Common";
}

}  // namespace kanto

#endif  // KANTO_RULES_POGS_CATALOGUE_H
