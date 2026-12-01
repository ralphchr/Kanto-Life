#ifndef KANTO_RULES_POGS_OPPONENTS_H
#define KANTO_RULES_POGS_OPPONENTS_H

namespace kanto {

struct SlammerStats {
    int bigat = 0;  // 1 if bigat slammer equipped
    int gilid = 0;  // 1 if gilid slammer equipped
};

enum class OpponentId {
    Buboy = 0,
    Tisoy = 1,
    Ineng = 2,
};

constexpr int kOpponentCount = 3;
constexpr int kMaxOpponentCollection = 32;

struct OpponentProfile {
    OpponentId id;
    const char* key;
    const char* display_name;
    const char* template_name;
    double accuracy_mean;
    double accuracy_spread;
    int min_stake;
    int max_stake;
    SlammerStats slammer;
    const char* refusal_too_small;
    const char* refusal_too_big;
    const char* refusal_broke;
    const char* challenge_splash;
};

inline const OpponentProfile kOpponentProfiles[kOpponentCount] = {
    {
        OpponentId::Buboy,
        "buboy",
        "Buboy",
        "newbie",
        0.35,
        0.20,
        1,
        3,
        {0, 0},
        "Kulang 'yan! Dagdagan mo pa.",
        "Grabe, ang dami! Baka maubos ako.",
        "Wala na akong pogs!",
        "Hinamon ka ni Buboy!",
    },
    {
        OpponentId::Tisoy,
        "tisoy",
        "Tisoy",
        "steady",
        0.55,
        0.15,
        2,
        5,
        {0, 0},
        "Dagdagan mo pa, talo-talo tayo!",
        "Sobrang laki niyan, pass muna.",
        "Wala na akong pogs!",
        "Hinamon ka ni Tisoy!",
    },
    {
        OpponentId::Ineng,
        "ineng",
        "Ineng",
        "sharp",
        0.75,
        0.10,
        3,
        5,
        {0, 1},  // gilid slammer
        "Maliit masyado! Taasan mo.",
        "Sobra na 'yan, hanggang lima lang.",
        "Wala na akong pogs!",
        "Hinamon ka ni Ineng!",
    },
};

inline const OpponentProfile& get_opponent_profile(OpponentId id) {
    int idx = static_cast<int>(id);
    if (idx < 0 || idx >= kOpponentCount) {
        return kOpponentProfiles[0];
    }
    return kOpponentProfiles[idx];
}

// Populates an opponent's starting collection (returns count written to out_ids).
// Buboy: commons; Tisoy: commons, uncommons, 1 rare; Ineng: uncommons, 2 rares.
inline int fill_starting_opponent_collection(OpponentId id, int* out_ids, int max_out) {
    static const int kBuboyStart[] = {1, 2, 3, 4, 5, 6};
    static const int kTisoyStart[] = {7, 8, 9, 16, 17, 18, 24};
    static const int kInengStart[] = {19, 20, 21, 22, 23, 25, 26};

    const int* src = kBuboyStart;
    int len = 6;
    if (id == OpponentId::Tisoy) {
        src = kTisoyStart;
        len = 7;
    } else if (id == OpponentId::Ineng) {
        src = kInengStart;
        len = 7;
    }
    int count = len < max_out ? len : max_out;
    for (int i = 0; i < count; ++i) {
        out_ids[i] = src[i];
    }
    return count;
}

}  // namespace kanto

#endif  // KANTO_RULES_POGS_OPPONENTS_H
