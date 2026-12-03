# Sound effects: baseline and result (polish pass, workstream 4)

Measured headless by a SceneTree script (`audio_check_sfx.gd`, kept outside the repo in the session scratchpad): every id is built with
`SfxSynth.make`, decoded from its 16-bit data and analysed.
RMS is the active RMS (10 ms windows within 40 dB of the loudest window). Centroid comes from a 1024-point FFT averaged over up to 48 frames.
Generation ms is the time of the first `make(id)` call (slow ones are timed twice and the faster run is kept, because other processes share the machine).
"LOUD" means more than 3 dB from the category target (UI -18, gameplay -16, stingers -14, ambience -26). Category means are below.

## Summary

| | before | after |
|---|---|---|
| ids (unique sounds measured, aliases skipped) | 65 | 116 |
| RMS more than 3 dB off the category target | 41 | 0 |
| generation slower than 300 ms | 0 in this run (slowest 290 ms; the polish spec recorded amb_videoke 332 and story_sting_ending 362 on a busier run) | 0 (slowest: bunot_win_legendary about 200 to 275 ms, pog_tink_legendary about 215 ms) |
| peak above -1 dBFS | 1 (slam, -0.4) | 0 (the soft limiter ceiling is -1.2 dBFS) |
| non-looping sounds with a click at the start or end | 0 | 0 |
| loop seams (step at the seam over the mean sample step) | below 1 | 1.2, 0.0, 3.3 (day, night, videoke; threshold 6) |
| pairs of different families too similar (distance below 0.55) | 1 (ui_page and pat_dash, 0.51) plus 3 aliases | 0, and none below 0.8 either |
| category mean RMS (ui / game / stinger / amb) | -14.3 / -15.6 / -15.0 / -22.1 | -18.0 / -16.1 / -14.0 / -26.0 |

The distinctness distance mixes a coarse 16-band log spectrum (80 Hz to 10 kHz, in dB relative to the total), a 12-segment envelope in dB and the log duration ratio.
It cannot judge timbre by ear: a pair that scores far apart can still sound alike, and a pair that scores close can sound different.

## Before (original bank, 68 ids)

| id | cat | dur s | peak dBFS | RMS dBFS | target | centroid Hz | gen ms | flags |
|---|---|---|---|---|---|---|---|---|
| slam | game | 0.32 | -0.4 | -10.3 | -16 | 245 | 17 | LOUD+5.7 PEAK |
| flip | game | 0.22 | -9.1 | -26.7 | -16 | 4895 | 8 | LOUD-10.7 |
| win_pog | stinger | 0.12 | -6.0 | -20.5 | -14 | 2198 | 6 | LOUD-6.5 |
| ui_move | ui | 0.03 | -12.0 | -24.5 | -18 | 660 | 1 | LOUD-6.5 |
| ui_confirm | ui | 0.06 | -12.0 | -24.6 | -18 | 880 | 2 | LOUD-6.6 |
| ui_back | ui | 0.07 | -12.0 | -24.3 | -18 | 440 | 3 | LOUD-6.3 |
| pickup | game | 0.30 | -8.0 | -19.4 | -16 | 1552 | 13 | LOUD-3.4 |
| buy | stinger | 0.45 | -6.9 | -17.8 | -14 | 1321 | 23 | LOUD-3.8 |
| pogs_slam | game | 0.32 | -0.4 | -10.3 | -16 | 245 | 0 | LOUD+5.7 PEAK |
| pogs_flip | game | 0.22 | -9.1 | -26.7 | -16 | 4895 | 0 | LOUD-10.7 |
| pogs_win_pog | game | 0.12 | -6.0 | -20.5 | -16 | 2198 | 0 | LOUD-4.5 |
| ui_click | ui | 0.06 | -4.6 | -13.1 | -18 | 2328 | 1 | LOUD+4.9 |
| ui_hover | ui | 0.06 | -3.8 | -12.4 | -18 | 1246 | 1 | LOUD+5.6 |
| ui_cancel | ui | 0.26 | -3.0 | -13.0 | -18 | 560 | 6 | LOUD+5.0 |
| ui_error | ui | 0.50 | -3.0 | -6.3 | -18 | 395 | 9 | LOUD+11.7 |
| ui_open | ui | 0.26 | -3.0 | -11.5 | -18 | 818 | 5 | LOUD+6.5 |
| ui_close | ui | 0.26 | -3.0 | -11.3 | -18 | 877 | 5 | LOUD+6.7 |
| ui_page | ui | 0.26 | -3.0 | -16.1 | -18 | 2944 | 5 |  |
| ui_toast | ui | 0.26 | -3.0 | -13.4 | -18 | 1208 | 4 | LOUD+4.6 |
| ui_coin | ui | 0.50 | -3.0 | -9.4 | -18 | 2130 | 12 | LOUD+8.6 |
| transition_flash | ui | 0.60 | -3.0 | -15.0 | -18 | 2255 | 15 |  |
| transition_whoosh | ui | 1.00 | -3.0 | -16.0 | -18 | 1999 | 18 |  |
| sleep_chime | stinger | 2.00 | -3.0 | -16.4 | -14 | 546 | 108 |  |
| dawn_chime | stinger | 1.50 | -3.0 | -15.9 | -14 | 828 | 88 |  |
| night_fall | stinger | 2.00 | -3.0 | -13.3 | -14 | 186 | 64 |  |
| store_door_bell | game | 2.00 | -3.0 | -18.0 | -16 | 1929 | 49 |  |
| store_pick | game | 0.16 | -3.4 | -12.5 | -16 | 1044 | 2 | LOUD+3.5 |
| store_coin | game | 0.50 | -3.0 | -18.2 | -16 | 3259 | 16 |  |
| store_register | game | 1.00 | -3.0 | -18.3 | -16 | 2692 | 38 |  |
| store_bag | game | 0.60 | -3.0 | -18.8 | -16 | 7136 | 9 |  |
| store_undo | game | 0.26 | -3.0 | -10.8 | -16 | 492 | 4 | LOUD+5.2 |
| store_out_of_stock | game | 0.50 | -3.0 | -11.0 | -16 | 320 | 13 | LOUD+5.0 |
| pila_shuffle | game | 1.00 | -3.0 | -19.5 | -16 | 2194 | 15 | LOUD-3.5 |
| pila_singit | game | 0.50 | -3.0 | -8.1 | -16 | 2946 | 13 | LOUD+7.9 |
| bunot_shuffle | game | 1.00 | -3.0 | -17.4 | -16 | 6268 | 20 |  |
| bunot_pick | game | 0.16 | -4.0 | -15.1 | -16 | 1873 | 2 |  |
| bunot_unfold | game | 0.60 | -3.0 | -21.0 | -16 | 6592 | 9 | LOUD-5.0 |
| bunot_drumroll | game | 1.50 | -3.0 | -16.6 | -16 | 1332 | 32 |  |
| bunot_win_small | stinger | 0.60 | -3.0 | -14.7 | -14 | 761 | 22 |  |
| bunot_win_big | stinger | 1.50 | -3.0 | -16.3 | -14 | 1280 | 91 |  |
| bunot_win_legendary | stinger | 3.00 | -3.0 | -15.9 | -14 | 1473 | 241 |  |
| bunot_sayang | stinger | 2.00 | -3.0 | -9.9 | -14 | 311 | 84 | LOUD+4.1 |
| pat_step | game | 0.06 | -3.6 | -17.3 | -16 | 1191 | 1 |  |
| pat_dash | game | 0.26 | -3.0 | -14.5 | -16 | 2393 | 5 |  |
| pat_cross_line | game | 0.16 | -3.4 | -9.0 | -16 | 1534 | 4 | LOUD+7.0 |
| pat_tag | game | 0.26 | -3.0 | -16.4 | -16 | 402 | 4 |  |
| pat_whistle_start | game | 0.60 | -3.0 | -9.0 | -16 | 2902 | 18 | LOUD+7.0 |
| pat_whistle_end | game | 0.60 | -3.0 | -8.9 | -16 | 2867 | 11 | LOUD+7.1 |
| pat_tick | game | 0.06 | -4.6 | -11.0 | -16 | 1635 | 1 | LOUD+5.0 |
| pat_countdown | stinger | 2.00 | -3.0 | -6.9 | -14 | 2085 | 30 | LOUD+7.1 |
| pat_win | stinger | 1.50 | -3.0 | -14.8 | -14 | 872 | 55 |  |
| pat_lose | stinger | 1.50 | -3.0 | -14.3 | -14 | 320 | 46 |  |
| pogs_shuffle | game | 1.00 | -3.0 | -17.7 | -16 | 2254 | 20 |  |
| pogs_rps_pick | ui | 0.16 | -3.0 | -11.2 | -18 | 671 | 3 | LOUD+6.8 |
| pogs_rps_reveal | game | 0.50 | -3.0 | -14.4 | -16 | 931 | 18 |  |
| pogs_aim_lock | ui | 0.16 | -3.0 | -9.9 | -18 | 3127 | 4 | LOUD+8.1 |
| pogs_power_lock | game | 0.26 | -3.4 | -14.8 | -16 | 161 | 5 |  |
| pogs_match_win | stinger | 2.00 | -3.0 | -17.6 | -14 | 747 | 130 | LOUD-3.6 |
| pogs_match_lose | stinger | 1.50 | -3.0 | -14.2 | -14 | 258 | 48 |  |
| pogs_match_tie | stinger | 1.00 | -3.0 | -6.8 | -14 | 1023 | 20 | LOUD+7.2 |
| album_stamp | game | 0.50 | -3.8 | -16.2 | -16 | 157 | 5 |  |
| album_complete | stinger | 3.00 | -3.0 | -18.0 | -14 | 938 | 290 | LOUD-4.0 |
| story_text_blip | ui | 0.06 | -4.1 | -10.6 | -18 | 1630 | 2 | LOUD+7.4 |
| story_sting_intro | stinger | 3.00 | -3.0 | -18.2 | -14 | 657 | 268 | LOUD-4.2 |
| story_sting_ending | stinger | 3.00 | -3.0 | -18.6 | -14 | 630 | 265 | LOUD-4.6 |
| amb_day | amb | 6.00 | -6.0 | -23.1 | -26 | 1611 | 217 |  |
| amb_night | amb | 6.00 | -6.0 | -22.5 | -26 | 3858 | 226 | LOUD+3.5 |
| amb_videoke | amb | 6.00 | -6.0 | -20.6 | -26 | 197 | 281 | LOUD+5.4 |

## After (122 ids; aliases and duplicates are listed as "alias of" in the script output)

| id | cat | dur s | peak dBFS | RMS dBFS | target | centroid Hz | gen ms | flags |
|---|---|---|---|---|---|---|---|---|
| slam | game | 0.32 | -6.1 | -16.0 | -16 | 245 | 23 |  |
| flip | game | 0.22 | -1.2 | -16.0 | -16 | 4992 | 17 |  |
| win_pog | stinger | 0.12 | -1.5 | -14.0 | -14 | 2200 | 11 |  |
| ui_move | ui | 0.03 | -6.2 | -18.0 | -18 | 660 | 1 |  |
| ui_confirm | ui | 0.06 | -5.7 | -18.0 | -18 | 880 | 4 |  |
| ui_back | ui | 0.07 | -5.7 | -18.0 | -18 | 440 | 5 |  |
| pickup | game | 0.30 | -4.5 | -16.0 | -16 | 1552 | 21 |  |
| buy | stinger | 0.45 | -3.3 | -14.0 | -14 | 1321 | 39 |  |
| flip_v2 | game | 0.21 | -1.2 | -16.0 | -16 | 4060 | 18 |  |
| flip_v3 | game | 0.23 | -1.2 | -16.0 | -16 | 3700 | 17 |  |
| slam_v2 | game | 0.30 | -6.2 | -16.0 | -16 | 167 | 24 |  |
| slam_v3 | game | 0.34 | -6.2 | -16.0 | -16 | 163 | 23 |  |
| ui_move_v2 | ui | 0.03 | -7.7 | -18.0 | -18 | 693 | 1 |  |
| ui_move_v3 | ui | 0.03 | -6.5 | -18.0 | -18 | 627 | 1 |  |
| pickup_v2 | game | 0.29 | -4.6 | -16.0 | -16 | 1632 | 24 |  |
| step_road | game | 0.18 | -1.8 | -16.0 | -16 | 1429 | 9 |  |
| step_sidewalk | game | 0.18 | -1.5 | -16.0 | -16 | 365 | 6 |  |
| step_grass | game | 0.18 | -3.3 | -16.0 | -16 | 2047 | 7 |  |
| ui_click | ui | 0.06 | -9.7 | -18.0 | -18 | 2328 | 1 |  |
| ui_hover | ui | 0.06 | -9.2 | -18.0 | -18 | 1246 | 1 |  |
| ui_cancel | ui | 0.26 | -8.1 | -18.0 | -18 | 560 | 4 |  |
| ui_error | ui | 0.50 | -5.1 | -18.0 | -18 | 253 | 22 |  |
| ui_open | ui | 0.26 | -9.5 | -18.0 | -18 | 818 | 5 |  |
| ui_close | ui | 0.26 | -9.7 | -18.0 | -18 | 877 | 7 |  |
| ui_page | ui | 0.26 | -4.9 | -18.0 | -18 | 2945 | 9 |  |
| ui_toast | ui | 0.26 | -7.6 | -18.0 | -18 | 1208 | 3 |  |
| ui_coin | ui | 0.50 | -6.0 | -18.0 | -18 | 2983 | 19 |  |
| transition_flash | ui | 0.60 | -6.0 | -18.0 | -18 | 2255 | 25 |  |
| transition_whoosh | ui | 1.00 | -5.0 | -18.0 | -18 | 1999 | 30 |  |
| sleep_chime | stinger | 2.00 | -1.9 | -14.0 | -14 | 545 | 94 |  |
| dawn_chime | stinger | 1.50 | -2.1 | -14.0 | -14 | 827 | 89 |  |
| night_fall | stinger | 2.00 | -3.8 | -14.0 | -14 | 186 | 118 |  |
| store_door_bell | game | 2.00 | -2.0 | -16.0 | -16 | 1928 | 70 |  |
| store_pick | game | 0.16 | -6.6 | -16.0 | -16 | 1044 | 3 |  |
| store_coin | game | 0.50 | -1.9 | -16.0 | -16 | 3254 | 19 |  |
| store_register | game | 1.00 | -1.9 | -16.0 | -16 | 2686 | 48 |  |
| store_bag | game | 0.70 | -1.4 | -16.0 | -16 | 4509 | 38 |  |
| store_undo | game | 0.26 | -8.2 | -16.0 | -16 | 492 | 6 |  |
| store_out_of_stock | game | 0.50 | -8.0 | -16.0 | -16 | 320 | 11 |  |
| pila_shuffle | game | 1.10 | -2.7 | -16.0 | -16 | 1476 | 42 |  |
| pila_singit | game | 0.50 | -8.0 | -16.0 | -16 | 3052 | 13 |  |
| bunot_shuffle | game | 0.90 | -1.4 | -16.0 | -16 | 2012 | 52 |  |
| bunot_pick | game | 0.16 | -5.2 | -16.0 | -16 | 1873 | 5 |  |
| bunot_unfold | game | 0.75 | -1.4 | -16.0 | -16 | 2588 | 30 |  |
| bunot_drumroll | game | 1.50 | -2.8 | -16.0 | -16 | 1332 | 65 |  |
| bunot_win_small | stinger | 0.60 | -2.7 | -14.0 | -14 | 761 | 22 |  |
| bunot_win_big | stinger | 1.50 | -1.6 | -14.0 | -14 | 1319 | 90 |  |
| bunot_win_legendary | stinger | 3.00 | -1.7 | -14.0 | -14 | 1425 | 201 |  |
| bunot_sayang | stinger | 2.60 | -2.4 | -14.0 | -14 | 482 | 132 |  |
| pat_step | game | 0.06 | -2.3 | -16.0 | -16 | 1194 | 3 |  |
| pat_dash | game | 0.26 | -2.9 | -16.0 | -16 | 1315 | 25 |  |
| pat_cross_line | game | 0.16 | -10.4 | -16.0 | -16 | 1534 | 6 |  |
| pat_tag | game | 0.26 | -2.9 | -16.0 | -16 | 402 | 11 |  |
| pat_whistle_start | game | 0.70 | -8.7 | -19.0 | -19 | 2454 | 55 |  |
| pat_whistle_end | game | 0.70 | -7.9 | -19.0 | -19 | 2372 | 39 |  |
| pat_tick | game | 0.06 | -9.5 | -16.0 | -16 | 1634 | 1 |  |
| pat_countdown | stinger | 2.00 | -10.1 | -14.0 | -14 | 2085 | 49 |  |
| pat_win | stinger | 1.50 | -2.6 | -14.0 | -14 | 871 | 58 |  |
| pat_lose | stinger | 1.50 | -3.0 | -14.0 | -14 | 320 | 56 |  |
| pogs_shuffle | game | 1.00 | -2.1 | -16.0 | -16 | 2253 | 34 |  |
| pogs_rps_pick | ui | 0.16 | -9.9 | -18.0 | -18 | 671 | 4 |  |
| pogs_rps_reveal | game | 0.50 | -4.7 | -16.0 | -16 | 931 | 30 |  |
| pogs_aim_lock | ui | 0.16 | -11.2 | -18.0 | -18 | 3127 | 6 |  |
| pogs_power_lock | game | 0.26 | -4.3 | -16.0 | -16 | 161 | 11 |  |
| pogs_match_win | stinger | 2.00 | -1.5 | -14.0 | -14 | 746 | 99 |  |
| pogs_match_lose | stinger | 1.50 | -3.1 | -14.0 | -14 | 257 | 58 |  |
| pogs_match_tie | stinger | 1.00 | -6.2 | -14.0 | -14 | 1089 | 28 |  |
| album_stamp | game | 0.50 | -3.1 | -16.0 | -16 | 157 | 12 |  |
| album_complete | stinger | 3.00 | -1.4 | -14.0 | -14 | 938 | 172 |  |
| story_text_blip | ui | 0.06 | -7.5 | -18.0 | -18 | 1674 | 2 |  |
| story_sting_intro | stinger | 3.00 | -1.4 | -14.0 | -14 | 656 | 224 |  |
| story_sting_ending | stinger | 3.00 | -1.3 | -14.0 | -14 | 629 | 210 |  |
| amb_day | amb | 6.00 | -9.7 | -26.0 | -26 | 780 | 166 |  |
| amb_night | amb | 6.00 | -7.1 | -26.0 | -26 | 2518 | 105 |  |
| amb_videoke | amb | 6.00 | -10.7 | -26.0 | -26 | 554 | 161 |  |
| step_road_2 | game | 0.18 | -1.7 | -16.0 | -16 | 1412 | 7 |  |
| step_road_3 | game | 0.18 | -1.3 | -16.0 | -16 | 1193 | 9 |  |
| step_sidewalk_2 | game | 0.18 | -1.2 | -16.1 | -16 | 342 | 8 |  |
| step_sidewalk_3 | game | 0.18 | -1.2 | -16.1 | -16 | 319 | 8 |  |
| step_grass_2 | game | 0.18 | -3.6 | -16.0 | -16 | 2169 | 9 |  |
| step_grass_3 | game | 0.18 | -4.0 | -16.0 | -16 | 2142 | 9 |  |
| door_creak | game | 1.40 | -1.6 | -16.0 | -16 | 971 | 60 |  |
| tricycle_pass | game | 3.20 | -1.8 | -16.0 | -16 | 335 | 187 |  |
| jeepney_horn | game | 1.30 | -2.5 | -16.0 | -16 | 1120 | 96 |  |
| ball_bounce | game | 0.70 | -1.2 | -16.1 | -16 | 310 | 31 |  |
| chalk_scratch | game | 0.55 | -1.4 | -16.0 | -16 | 3737 | 25 |  |
| coin_pile | game | 0.90 | -1.4 | -16.0 | -16 | 3872 | 85 |  |
| bottlecap_pop | game | 0.55 | -1.3 | -16.0 | -16 | 2077 | 39 |  |
| cloth_rustle | game | 0.30 | -3.4 | -16.0 | -16 | 1789 | 14 |  |
| pog_tink_common | game | 0.25 | -1.5 | -16.0 | -16 | 1249 | 7 |  |
| pog_tink_uncommon | game | 0.45 | -1.5 | -16.0 | -16 | 2224 | 15 |  |
| pog_tink_rare | game | 1.00 | -1.2 | -16.0 | -16 | 2851 | 64 |  |
| pog_tink_legendary | stinger | 2.00 | -1.2 | -14.1 | -14 | 1681 | 213 |  |
| slam_bigat | game | 0.55 | -1.2 | -16.2 | -16 | 120 | 29 |  |
| slam_gilid | game | 0.30 | -1.2 | -16.1 | -16 | 451 | 11 |  |
| ui_click_v2 | ui | 0.06 | -9.2 | -18.0 | -18 | 2095 | 2 |  |
| ui_click_v3 | ui | 0.06 | -7.9 | -18.0 | -18 | 1919 | 3 |  |
| ui_click_v4 | ui | 0.05 | -9.0 | -18.0 | -18 | 2152 | 2 |  |
| ui_hover_v2 | ui | 0.06 | -9.0 | -18.0 | -18 | 1311 | 2 |  |
| ui_hover_v3 | ui | 0.06 | -8.4 | -18.0 | -18 | 1182 | 2 |  |
| store_coin_v2 | game | 0.48 | -2.0 | -16.0 | -16 | 3299 | 20 |  |
| store_coin_v3 | game | 0.53 | -2.0 | -16.0 | -16 | 2981 | 24 |  |
| store_pick_v2 | game | 0.15 | -6.7 | -16.0 | -16 | 1099 | 4 |  |
| store_pick_v3 | game | 0.17 | -6.7 | -16.0 | -16 | 990 | 4 |  |
| pat_step_v2 | game | 0.06 | -3.2 | -16.0 | -16 | 954 | 3 |  |
| pat_step_v3 | game | 0.06 | -2.3 | -16.0 | -16 | 988 | 3 |  |
| bunot_pick_v2 | game | 0.15 | -4.1 | -16.0 | -16 | 1260 | 6 |  |
| bunot_pick_v3 | game | 0.17 | -4.8 | -16.0 | -16 | 1206 | 6 |  |
| ball_bounce_v2 | game | 0.67 | -1.2 | -16.2 | -16 | 310 | 39 |  |
| ball_bounce_v3 | game | 0.74 | -1.2 | -16.1 | -16 | 287 | 33 |  |
| cloth_rustle_v2 | game | 0.29 | -2.3 | -16.0 | -16 | 1830 | 16 |  |
| cloth_rustle_v3 | game | 0.32 | -3.8 | -16.0 | -16 | 1619 | 20 |  |
| pog_tink_common_v2 | game | 0.24 | -1.6 | -16.0 | -16 | 1304 | 9 |  |
| pog_tink_common_v3 | game | 0.26 | -1.3 | -16.0 | -16 | 1185 | 11 |  |
| pog_tink_uncommon_v2 | game | 0.43 | -1.4 | -16.0 | -16 | 2275 | 18 |  |
| pog_tink_uncommon_v3 | game | 0.47 | -1.6 | -16.0 | -16 | 2067 | 20 |  |
