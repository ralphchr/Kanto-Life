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

## Music (`game/assets/audio/music/`, 22.05 kHz mono)

| id | length | loops | mood |
|---|---|---|---|
| bgm_hub_day | 20.0 s | yes | relaxed afternoon, plucked strings |
| bgm_hub_night | 20.0 s | yes | soft, a little melancholy |
| bgm_minigame | 16.0 s | yes | upbeat (Patintero, Bunot-Bunot) |
| bgm_store | 17.1 s | yes | jaunty |
| bgm_pogs | 16.6 s | yes | tense but fun |
| bgm_story_intro | 7.5 s | no | hopeful, bakasyon begins |
| bgm_story_ending | 7.8 s | no | fiesta finale |

After editing `music_synth.gd`, re-bake:

```sh
godot --headless --path game --script res://scripts/tools/bake_music.gd
godot --headless --path game --import
```

Keep the `.wav.import` files committed: they turn off compression and set the loop mode.
