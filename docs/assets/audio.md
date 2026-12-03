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
| ui_error | double low buzz |
| ui_open | rising sweep |
| ui_close | falling sweep |
| ui_page | page flip |
| ui_toast | two-note notification |
| ui_coin | coin pickup |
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
| bunot_shuffle | many paper slips |
| bunot_pick | pinch a slip |
| bunot_unfold | paper unfolding |
| bunot_drumroll | building roll |
| bunot_win_small | three-note win |
| bunot_win_big | arpeggio and chord |
| bunot_win_legendary | fanfare with sparkles |
| bunot_sayang | sad trombone |

### Patintero
| id | what it is |
|---|---|
| pat_step | footstep |
| pat_dash | swish |
| pat_cross_line | line-crossing blip |
| pat_tag | slap |
| pat_whistle_start | long trill |
| pat_whistle_end | two blasts |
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

### Ambient loops (6 s, seamless)
| id | what it is |
|---|---|
| amb_day | murmur, birds, tricycle hum |
| amb_night | crickets, distant dogs |
| amb_videoke | muffled karaoke from next door |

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
