# Music baseline and result (polish pass, workstream 5)

Measured by a SceneTree script that loads each baked WAV and reads its samples. Seam = |last sample - first sample| compared with
the average sample-to-sample step of the file (about 1 or less is seamless; a musical onset at the loop point reads higher).
Centroid = average spectral centroid of 48 windows of 1024 samples. Nothing here says how it SOUNDS; nobody could listen.

## Before (22.05 kHz, 16 to 20 s loops)

| id | length s | bpm | key | bars | peak dBFS | RMS dBFS | seam | centroid Hz | KiB |
|---|---|---|---|---|---|---|---|---|---|
| bgm_hub_day | 20.0 | 96 | C major | 8 | -3.1 | -18.9 | 0.40 | 539 | 861 |
| bgm_hub_night | 20.0 | 72 | A minor | 6 | -3.1 | -16.1 | 0.28 | 948 | 861 |
| bgm_store | 17.1 | 112 | F major | 8 | -3.1 | -18.7 | 0.03 | 2803 | 738 |
| bgm_minigame | 16.0 | 120 | G major | 8 | -3.1 | -17.3 | 0.01 | 2433 | 689 |
| bgm_pogs | 16.6 | 116 | A minor | 8 | -3.1 | -17.1 | 0.10 | 2376 | 712 |
| bgm_story_intro | 7.5 | 120 | C major | 3 | -3.1 | -17.5 | stinger | 693 | 323 |
| bgm_story_ending | 7.8 | 112 | F, G, C | 3 | -3.1 | -18.1 | stinger | 1905 | 337 |
| total | | | | | | | | | 4.42 MiB |

Weak points found: very short loops (16 to 20 s) that repeat every few bars, one fixed arpeggio and a handful of chords,
square-wave lead, loudness spread of 3 dB between tracks, hub day and night have different tempo and length so they cannot crossfade, no title theme.

## After (16 kHz, 60 to 74 s loops)

| id | length s | bpm | key | bars | peak dBFS | RMS dBFS | seam (x avg step / x local step) | centroid Hz | KiB |
|---|---|---|---|---|---|---|---|---|---|
| bgm_hub_day | 73.8 | 104 | C major | 32 | -2.9 | -20.0 | 9.6 / 2.8 | 1685 | 2307 |
| bgm_hub_night | 73.8 | 104 | C major (Am centered) | 32 | -4.4 | -20.0 | 0.8 / 1.6 | 814 | 2307 |
| bgm_store | 60.0 | 128 | F major | 32 | -5.3 | -20.0 | 0.5 / 0.4 | 1460 | 1875 |
| bgm_minigame | 60.0 | 128 | G major | 32 | -2.5 | -20.0 | 3.3 / 1.6 | 1522 | 1875 |
| bgm_pogs | 60.0 | 128 | A minor | 32 | -3.6 | -20.0 | 1.4 / 0.8 | 1346 | 1875 |
| bgm_title | 32.0 | 120 | C major | 16 | -3.6 | -20.0 | 3.1 / 1.1 | 1522 | 1000 |
| bgm_story_intro | 12.3 | 112 | C major | 5 | -3.4 | -20.0 | stinger | 840 | 384 |
| bgm_story_ending | 14.4 | 120 | C major | 6 | -2.4 | -20.0 | stinger | 1475 | 450 |
| total | | | | | | | | | 11.79 MiB (12.37 MB) |

Day and night share tempo (104), key signature, length (32 bars = 73.8 s) and bar grid. Their pitch-class profiles correlate at 0.73
(day vs title 0.90, the title is the hub melody). The seam of the day loop is the highest because a bandurria and bass onset sit right on bar 1;
the loop is circular (a tail that rings past the end is added onto the start), so this is an onset, not a cut.

## Things the measurements caught and that were fixed

1. Karplus-Strong plucks were out of tune: +14 cents at C3 growing to +340 cents at C7 (the loop delay was one sample too short: the two-point
   average delays by n-0.5, not n+0.5). After the fix: 0 to +2 cents from C3 to C5, within 20 cents up to C7 for the bandurria, which is the lead.
2. Reverb was 21 dB under the dry signal (inaudible). Raised to about 13 dB under.
3. Dynamics were flat (every 4 bars within 1 dB). Added per-section gain ramps: the B section is about 3 dB louder, the pogs bridge rises about 6 dB.
4. A new `bgm_title.wav.import` was created by the importer with IMA-ADPCM compression and no loop; set to PCM and loop forward like the others.
5. A first cut at 22 kHz would have been about 17 MB; the 12 MB limit is why everything is 16 kHz.

## Verification scripts

Kept outside the repo (in the session scratchpad): measure (this table, centroid, spectrograms), analyze (tuning in cents, estimated key and tempo,
loudness every 4 bars), harmony (how many on-beat lead notes are chord tones: day 89%, night 84%, store 94%, minigame 97%, pogs 79%, the rest are passing tones
and the intended chromatic notes), a SoundBank smoke test (crossfade, duck, leaks: 0 failures).
