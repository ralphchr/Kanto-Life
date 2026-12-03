# Audio: sound effects and music

Everything is synthesized in GDScript. No downloaded or recorded audio.

## How to call it

```gdscript
SoundBank.play_sfx(&"store_coin", self)       # one-shot, the player frees itself
var amb: AudioStreamPlayer = SoundBank.play_sfx(&"amb_day", self)   # loops: keep it and queue_free() it
SoundBank.play_music(&"bgm_hub_day", self)    # replaces the current music
SoundBank.stop_music()                        # or stop_music(1.0) to fade out
SfxSynth.play(my_player, &"ui_confirm")       # with your own AudioStreamPlayer
```

`SfxSynth.ids()` lists every effect id, `SfxSynth.make(id)` returns the `AudioStreamWAV`,
`MusicSynth.ids()` lists the music. Effects are built on first use and cached.
The music player is a child of the node you pass, so music stops if that node is freed.

To listen: open `game/scenes/assets/audio_gallery.tscn` and press F6.

## Sound effects

### UI
| id | what it is |
|---|---|
| ui_click | short click |
| ui_hover | soft blip |
| ui_confirm | confirm ping (original) |
| ui_cancel | two falling notes |
| ui_error | soft double "bonk" (wood-like, not a buzzer) |
| ui_open | rising sweep |
| ui_close | falling sweep |
| ui_page | page flip |
| ui_toast | two-note notification |
| ui_coin | two-ding coin pickup |
| ui_move | menu move (original) |
| ui_back | back (original) |

### Transitions and time
| id | what it is |
|---|---|
| transition_flash | battle-flash pulses and whoosh |
| transition_whoosh | air whoosh |
| sleep_chime | falling lullaby bells |
| dawn_chime | rising bells |
| night_fall | low falling pad |

### Sari-sari store and pila
| id | what it is |
|---|---|
| store_door_bell | ding-dong |
| store_pick | take an item |
| store_coin | two coin clinks |
| store_register | drawer slide and ding |
| store_bag | plastic bag rustle |
| store_undo | falling blips |
| store_out_of_stock | low "bwomp" |
| pila_shuffle | feet shuffling |
| pila_singit | "psst" and cheeky blip |

### Bunot-bunot
| id | what it is |
|---|---|
| bunot_shuffle | paper lots riffled: fast regular flaps (mid, about 2 kHz) |
| bunot_pick | pinch a slip |
| bunot_unfold | paper opening: slow sparse crackle, then a soft flatten |
| bunot_drumroll | building roll |
| bunot_win_small | three-note win |
| bunot_win_big | arpeggio and chord |
| bunot_win_legendary | fanfare with sparkles |
| bunot_sayang | sad trombone: four falling "wah" notes, the last one gliding with vibrato |

### Patintero
| id | what it is |
|---|---|
| pat_step | footstep |
| pat_dash | three quick footfalls and a rush of air |
| pat_cross_line | line-crossing blip |
| pat_tag | slap |
| pat_whistle_start | soft pea whistle, one long blast (3 dB below the other effects) |
| pat_whistle_end | two soft pea-whistle blasts, the second falling |
| pat_tick | clock tick |
| pat_countdown | 3, 2, 1, go beeps (one sound, 0.5 s apart, "go" at 1.5 s) |
| pat_win | happy jingle |
| pat_lose | falling jingle |

### Pogs
| id | what it is |
|---|---|
| pogs_shuffle | plastic clacks |
| pogs_slam / slam | slam |
| pogs_flip / flip | flutter |
| pogs_win_pog / win_pog | won a pog |
| pogs_rps_pick | bato-bato-pik choice |
| pogs_rps_reveal | "pik!" hit |
| pogs_aim_lock | aim locked |
| pogs_power_lock | power locked |
| pogs_match_win | fanfare |
| pogs_match_lose | falling line |
| pogs_match_tie | neutral three notes |

### Album and story
| id | what it is |
|---|---|
| album_stamp | rubber stamp thud |
| album_complete | big fanfare |
| story_text_blip | typewriter tick |
| story_sting_intro | short hopeful run |
| story_sting_ending | warm chord and bells |

### Footsteps and street (new)
Three variants each; `step_road` / `step_sidewalk` / `step_grass` are the plain ids (same as `_1`). Use `SfxSynth.make_varied(id)` or `SfxSynth.play_varied(player, id)` to get a random variant.
| id | what it is |
|---|---|
| step_road_1..3 | sandal on asphalt: soft heel thud and gritty scuff |
| step_sidewalk_1..3 | hard flat concrete tap |
| step_grass_1..3 | soft swish with a few blades crackling |
| door_creak | Bahay door: stick-slip hinge creak and a latch knock |
| tricycle_pass | tricycle putting by, with Doppler |
| jeepney_horn | two-tone horn, short then long |
| ball_bounce | rubber ball, four bounces |
| chalk_scratch | chalk dragged on the road |
| coin_pile | a handful of coins clinking |
| bottlecap_pop | hiss, pop, cap rattling |
| cloth_rustle | small cloth rustle |
| pog_tink_common / uncommon / rare / legendary | dull plastic, brighter, shimmering, bell chord with reverb |
| slam_bigat / slam_gilid | slammer thuds: deep and heavy, snappy and thin |
| store_bag | plastic bag: dense bright crackle |
| pila_shuffle | feet and fabric shuffling in a line (low, soft) |

### Variants and mixing
- Repeating sounds have variants (`ui_click` x4, `ui_hover`, `store_coin`, `store_pick`, `pat_step`, `bunot_pick`, `ball_bounce`, `cloth_rustle`, the first two tinks, `flip`, `slam`, `ui_move`, `pickup`): ids `id_v2`, `id_v3`, ...
  `SfxSynth.variants_of(id)` lists them; `make_varied` never returns the same one twice in a row; `play_varied` also nudges pitch (+-3%) and volume (-1..0 dB).
- Every id is normalized when it is built: UI about -18 dBFS RMS, gameplay one-shots -16, big stingers and jingles -14, ambience -26, peak under -1 dBFS (a soft limiter), whistles -19.
  RMS is measured over the active part (10 ms windows within 40 dB of the loudest).
- Sounds are built from `sfx_voices.gd` (bells, Karplus-Strong plucks, modal bodies, band-passed noise, formant vowels, brass-with-wah, chirps, reverb), `sfx_world.gd` (the newer sounds) and `sfx_bank.gd` (the original bank).

### Ambient loops (6 s, seamless)
| id | what it is |
|---|---|
| amb_day | wind, far-off voiced chatter, a tricycle passing, bird chirps, a distant radio tune |
| amb_night | three crickets with real chirp rhythm, two barks and a far answer, videoke bleeding in |
| amb_videoke | sung vowel melody (formant voice), plucked chords, bass, crowd claps, low-passed as if through a wall |

### Original ids kept for the Pogs screens
`pickup`, `buy` (plus `slam`, `flip`, `win_pog`, `ui_move`, `ui_confirm`, `ui_back` above).

## Music (`game/assets/audio/music/`, 16 kHz mono, 16-bit WAV)

Hand-written scores (`game/scripts/audio/music_score.gd`: melodies and chord charts as text) played by
synthesized instruments (`music_voices.gd`: Karplus-Strong bandurria, guitar, ukulele and pizzicato; marimba, kalimba and
bells as modal synthesis; warm bass, airy pad, kulintang-style gong, shaker, woodblock, soft kick and rim) and mixed by
`music_synth.gd` (swing, seeded humanization of a few ms and a few percent, chorus, a small room reverb, loudness
about -20 dBFS RMS, soft limiter so peaks stay under -2 dBFS). Rendering is deterministic.
The loops are built circularly: whatever rings past the last bar (notes, reverb, chorus) is added onto the start, so the loop
point is an overlap rather than a cut.

| id | length | loops | key / bpm | bars | feel |
|---|---|---|---|---|---|
| bgm_hub_day | 73.8 s | yes | C major / 104, swing | 32 | sunny afternoon: bandurria + marimba call and response, strummed ukulele, walking bass, shaker |
| bgm_hub_night | 73.8 s | yes | C major (Am centered) / 104 | 32 | same melody, thinned, soft bell + pad + slow nylon arpeggios, half-note bass, minor-tinged chords (Am7, Dm7, Fm) |
| bgm_store | 60.0 s | yes | F major / 128, light swing | 32 | jaunty: kalimba lead, pizzicato chops, woodblock |
| bgm_minigame | 60.0 s | yes | G major / 128 | 32 | upbeat and cheeky (Bunot-Bunot, Patintero): staccato marimba and bandurria, kick and rim |
| bgm_pogs | 60.0 s | yes | A minor / 128 | 32 | tense but fun: riff, ticking woodblock that gets faster each section, sixteenth-note rising bridge |
| bgm_title | 32.0 s | yes | C major / 120 | 16 | main-menu theme: the hub melody with the full band |
| bgm_story_intro | 12.3 s | no | C major / 112 | 5 | hopeful: rising kalimba motif that resolves, bell, pad |
| bgm_story_ending | 14.4 s | no | C major / 120 | 6 | fiesta: band builds layer by layer, gong, then a bell and crackle fireworks tail |

Form of the 32-bar loops (bars from 1): **A** 1-8, **A'** 9-16 (ornamented, passing chords), **B** 17-24 (new tune, gong at bar 17,
loudest), **A** 25-28, **bridge** 29-32 (turns back to bar 1). The pogs bridge is a rising crescendo. Each score function in
`music_score.gd` has its own section map in a comment block.

`bgm_title` is not played by anything yet: the title flow still starts `bgm_hub_day`. `bgm_hub_day` and `bgm_hub_night` have the same
tempo, key, length and bar grid, so they crossfade in step:

```gdscript
SoundBank.crossfade_music(&"bgm_hub_night", self, 3.0)   # 2 to 4 s equal-power fade; the new track starts at the same point of the bar
SoundBank.duck_music()                                  # music down 6 dB for 0.4 s, then back (story captions, stingers)
SoundBank.duck_music(-9.0, 1.0)                         # custom depth and hold time
```

The size limit (12 MB for the whole folder) is why the rate is 16 kHz: 8 tracks of 60 to 74 s at 22 kHz would be about 17 MB.
Total now: 12.37 MB (11.79 MiB).

After editing the music scripts, re-bake (about 30 s per long track; the tracks can be baked in parallel by passing an id after `--`):

```sh
godot --headless --path game --script res://scripts/tools/bake_music.gd
godot --headless --path game --script res://scripts/tools/bake_music.gd -- bgm_pogs
godot --headless --path game --import
```

Keep the `.wav.import` files committed: they turn off compression and set the loop mode (loops: loop forward; the importer
default for a new file is IMA-ADPCM compression, so check `compress/mode=0` for any new track).
