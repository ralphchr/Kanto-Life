# SFX makeover

Replaces the synthesized sound effects (`game/scripts/audio/sfx_*.gd`) with recordings from Kenney's CC0 audio packs, shaped for Kanto Life. Music (`music_*.gd`, `assets/audio/music/`) is out of scope.

Status: **step 1 (inventory) and step 2 (hiss list) done. Steps 3 to 7 wait for the Kenney packs** (see "Packs to download").

## How the audio code is laid out today

| File | Role |
|---|---|
| `scripts/audio/sound_bank.gd` | The entry point every scene calls: `SoundBank.play_sfx(id, parent)`. Also holds the **music** API (`play_music`, `crossfade_music`, `duck_music`), so this file stays; only its SFX half changes. |
| `scripts/audio/sfx_synth.gd` | `SfxSynth.make(id)`, `ids()`, `variants_of(id)`, `play_varied`: builds and caches a synthesized `AudioStreamWAV` per id. |
| `scripts/audio/sfx_bank.gd` | The big id list (`IDS`), loudness categories (`category`, `target_db`), variant counts and the synthesis helpers. |
| `scripts/audio/sfx_voices.gd`, `sfx_world.gd` | Synthesis of the street / store / ambience ids. |
| `scripts/audio/audio_buses.gd` | Music / SFX / Ambient / UI buses (kept). |

Other code that builds its own sound inline (not through the bank): `pogs/pog_reveal.gd:377,397` (tension rise, reveal notes), `pogs/pogs_match.gd:1179` (flip tick), `pogs/pogs_match.gd:1735` (champion fanfare), `hub/ambient/passing_vehicle.gd:128,148` (horn, engine), `hub/ambient/street_sounds.gd:79,108`, `hub/weather.gd:358,381` (rain, thunder), `hub/mom_scene.gd:217`, `pogs/pog_stage.gd:613`.

Category loudness targets (from `polish-baseline-sfx.md`): UI -18, gameplay -16, stingers -14, ambience -26 dB RMS; peaks at or below -1 dBFS.

## Which sounds are noise sweeps (the hiss family)

Measured on the current sounds (spectral flatness over 100 Hz up, 1 = pure noise; a tone is near 0):

| id | flatness | centroid | verdict |
|---|---|---|---|
| `ui_page` | 0.41 | 3.3 kHz | **delete** (page-turn sweep) |
| `flip`, `pogs_flip` | 0.34 | 5.0 kHz | **delete** (the high hiss on the pogs flip) |
| `transition_flash` | 0.29 | 2.4 kHz | **delete** (noise swell on screen transitions) |
| `transition_whoosh` | 0.24 | 1.9 kHz | **delete** |
| `pat_dash` | 0.06 | 1.5 kHz | **delete** (dash sweep, by design) |
| `xmas_sparkler` | 0.24 | 5.6 kHz | **delete** (noise sparkle; ambient only) |
| `pila_singit` | 0.23 | 3.1 kHz | replace with a recorded foley or tonal cue |
| `store_bag` | 0.22 | 4.7 kHz | replace with a recorded paper-bag foley |
| `bunot_drumroll` | 0.20 (peak8 0.33) | 1.6 kHz | replace (mostly a tonal roll; keep the idea, use a recorded roll) |
| `bunot_unfold`, `bunot_shuffle`, `pogs_shuffle`, `pila_shuffle`, `cloth_rustle`, `chalk_scratch` | 0.07 to 0.13 | 1.5 to 3.8 kHz | replace with recorded paper / card / cloth foley |
| `amb_day`, `amb_night` | 0.18, 0.04 | 1.1 to 2.3 kHz | replace with recorded or tonal beds (loops) |

Everything not listed has a low flatness (tonal or struck) and is simply re-voiced.

## Inventory

Decision: **replace** = same id, new Kenney-based sound. **delete** = id and its call sites go. Nothing is kept as synthesized. "(n)" is the variant count the bank has today.

### UI (bus UI, -18 dB)

| id | where it fires | event | decision |
|---|---|---|---|
| `ui_click` (4) | `ui/kit/kit_menu_button.gd:52`, `kit_icon_button.gd:23`, `kit_list_row.gd:60`, `kit_tab_bar.gd:29`, `hud_buttons.gd:86`, `pause_menu.gd:85`, `settings_view.gd`, `adt_lab_view.gd`, `story_scene.gd:270` | a button is pressed | replace; move to press release |
| `ui_hover` (3) | `kit_menu_button.gd:64`, `kit_icon_button.gd:22`, `kit_list_row.gd:59`, `kit_slider.gd:26`, `hud_buttons.gd:76`, `pause_menu.gd:89` | focus / pointer moves onto a control | replace; fire on focus change |
| `ui_confirm` | `hub.gd:179,213`, `kit_dialog.gd:82`, `kit_toggle.gd:35`, `pogs_match.gd:1353,1360`, `patintero_screen.gd:119,130`, `title_flow.gd:50` | a choice is confirmed | replace |
| `ui_cancel` | `kit_dialog.gd:82`, `kit_toggle.gd:35`, `pause_menu.gd:226`, `patintero_screen.gd:137`, `story_scene.gd:174`, `title_flow.gd:47` | back / cancel / toggle off | replace |
| `ui_back`, `ui_move` (3) | legacy ids, no call site found | none | **delete** (unused) after a final grep |
| `ui_error` | `hub.gd:175`, `kit_toast.gd:63` | refused action, bad toast | replace |
| `ui_open` | `bag_overlay.gd:89`, `map_overlay.gd:73`, `pause_menu.gd:277`, `tutorial_overlay.gd:74`, `kit_dialog.gd:68`, `title.gd:151`, `hub.gd:671` | a panel opens | replace |
| `ui_close` | `bag_overlay.gd:178`, `map_overlay.gd:169`, `pause_menu.gd:299`, `pogs_album.gd:392`, `tutorial_overlay.gd:164`, `kit_dialog.gd:83`, `title.gd`, `settings_view.gd:367` | a panel closes | replace |
| `ui_page` | `pause_menu.gd:224`, `pogs_album.gd:202`, `tutorial_overlay.gd:156` | page / step changes | **delete** (hiss). Page changes get no sound, or a soft click where the player needs feedback. |
| `ui_toast` | `kit_toast.gd:63` | a notice appears | replace |
| `ui_coin` | no call site found | none | **delete** (unused) after a final grep |
| `transition_flash`, `transition_whoosh` | `ui/kit/transition_fx.gd:153,159,177`; warm-up at `transition_fx.gd:92` | screen fade / wipe | **delete** with the warm-up call; transitions are silent |

### Hub, time and street

| id | where it fires | event | decision |
|---|---|---|---|
| `sleep_chime` | `hub.gd:243`, `mom_scene.gd:50` | going to sleep / curfew | replace |
| `dawn_chime` | `hub.gd:252`, `mom_scene.gd:67` | the next morning starts | replace |
| `night_fall` | `hub.gd:639` | the day turns to night | replace |
| `step_road/sidewalk/grass` (1 to 3) | `hub/footsteps.gd:82` (fallback), `hub/npc.gd:276` | footfall frames of the walk cycle | replace. `footsteps.gd` already plays six user WAVs (`assets/audio/sfx/steps/`) for the player and only falls back to these. |
| `cloth_rustle` (3) | `hangout.gd:69` | the player sits on the bench | replace (recorded cloth) |
| `bottlecap_pop` | `hangout.gd:110` | bench snack effect | replace |
| `pickup` (2) | `hangout.gd:126` | bench snack effect | replace |
| `door_creak`, `ball_bounce`, `coin_pile`, `chalk_scratch`, `tricycle_pass`, `jeepney_horn`, `pog_tink_*` | defined, no call site found by grep (some may be reached by id strings built at run time) | none | decided after a run-time check: unused ones are deleted |
| `amb_day`, `amb_night` (loops) | `ambient_audio.gd:28,40`, `hub.gd:308` | street ambience by time of day | replace (loop with a clean seam) |
| `amb_videoke` (loop) | `ambient_audio.gd:46` | videoke from a house | replace |
| `xmas_chime` | `xmas_carolers.gd:64` | street lights come on | replace |
| `xmas_far_carol`, `xmas_radio`, `xmas_firecracker` | `xmas_carolers.gd:97 to 102` | random far-off street sounds | replace |
| `xmas_caroling`, `xmas_tambourine` | `xmas_carolers.gd:140` | carolers sing | replace |
| `xmas_sparkler` | defined, no call site | none | **delete** (noise) |
| horn and engine (inline) | `hub/ambient/passing_vehicle.gd:128,148` | a vehicle passes | replace |
| rain and thunder (inline) | `hub/weather.gd:358,381` | weather | replace |

### Store

The store screens (`store/store_screen.gd`, `store/store_view.gd`) call **no** sounds today.

| id | where it should fire | event | decision |
|---|---|---|---|
| `store_door_bell` | store opens | the player enters the store | replace, **wire in** |
| `store_pick` (3) | item added to the basket | add item | replace, **wire in** |
| `store_undo` | item removed | undo | replace, **wire in** |
| `store_coin` (3), `store_register` | purchase confirm | pay | replace, **wire in** |
| `store_bag` | purchase finished | items bagged | replace (paper-bag foley) |
| `store_out_of_stock` | refused buy | sold out | replace |
| `pila_shuffle`, `pila_singit` | the queue | queue jostle / cutting the line | replace; delete if the queue has no matching event |

### Bunot-Bunot

Played through `bunot_view.gd:490` (`_sound`, via the `sound_cue` callable).

| id | where it fires | event | decision |
|---|---|---|---|
| `bunot_shuffle` | `bunot_view.gd:155` | the slips are shuffled | replace |
| `bunot_pick` (3) | `bunot_view.gd:117` | a slip is picked (start of its flight) | replace |
| `bunot_unfold` | `bunot_view.gd:122` | the slip lands and unfolds | replace; sync to the unfold frames |
| `bunot_drumroll` | `bunot_view.gd:131` | before the reveal | replace |
| `bunot_win_small/big/legendary`, `bunot_sayang` | `bunot_view.gd:439 to 456` | the prize is shown | replace; fire on the reveal frame |

### Patintero

All in `patintero/patintero_screen.gd`.

| id | where it fires | event | decision |
|---|---|---|---|
| `pat_whistle_start` | `:149` | round start | replace |
| `pat_tick` | `:212` | countdown tick | replace |
| `pat_tag` | `:227` | the player is caught | replace; check it fires on the catch |
| `pat_cross_line` | `:230,235` | the runner crosses a line | replace |
| `pat_dash` | `:233` | a dash | **delete** (sweep) |
| `pat_step` (3) | `:237` | a step | replace; sync to the walk cycle |
| `pat_whistle_end` | `:243` | round end | replace |
| `pat_win`, `pat_lose` | `:244` | result | replace |
| `pat_countdown` | defined, no call site | none | decide at run time |

### Pogs

| id | where it fires | event | decision |
|---|---|---|---|
| `pogs_shuffle` | `pogs_match.gd:1365` | the stack is shuffled | replace |
| `pogs_rps_pick` | `pogs_match.gd:1442` | a hand is picked | replace |
| `pogs_rps_reveal` | no call site found | rock-paper-scissors reveal | check at run time |
| `pogs_aim_lock`, `pogs_power_lock` | `pogs_match.gd:1558,1564` | aim / power locked | replace |
| `slam` / `pogs_slam` (3), `slam_bigat`, `slam_gilid` | `pog_stage.gd:598` via a tween callback at `DROP_TIME` (`:247`) | the slammer hits the stack | replace; must land on the contact frame |
| `flip` / `pogs_flip` (3) | `pog_stage.gd:253` (`DROP_TIME + STAGGER_TIME * 0.5`) | pogs flip | **delete** the hiss. Replace with one short struck "tok" per pog, fired where each pog lands. |
| `win_pog` / `pogs_win_pog` | `pog_stage.gd:278` | a pog is won | replace |
| flip tick (inline) | `pogs_match.gd:1179,1196` | flip counter step | replace with the recorded tok |
| tension, reveal (inline) | `pog_reveal.gd:377,397` | the pog reveal card | replace |
| champion fanfare (inline) | `pogs_match.gd:1735` | a match is won | replace with a Kenney jingle, played after the result is shown |
| `pogs_match_win`, `pogs_match_lose`, `pogs_match_tie` | `pogs_match.gd:1721` (lose, tie only; win uses the fanfare) | match result | replace |
| `pog_tink_common/uncommon/rare/legendary` | defined, no call site | none | decide at run time |

### Album and story

| id | where it fires | event | decision |
|---|---|---|---|
| `album_stamp` | defined, no call site | a pog is stamped in the album | check at run time |
| `album_complete` | defined, no call site | all 30 pogs | check at run time |
| `story_text_blip` | `story_scene.gd:253` | each typed letter | replace (tiny, throttled) |
| `story_sting_intro`, `story_sting_ending` | `story_scene.gd:77` | story scene opens | replace |

## Packs to download

Kenney's `robots.txt` disallows automated agents and the download link refuses non-browser requests, so the packs must be downloaded by hand from https://kenney.nl/assets/category:Audio (each page has a Download button). Packs needed:

1. Interface Sounds
2. UI Audio
3. Impact Sounds
4. Casino Audio
5. Foley Sounds (if the page exists under that name)
6. RPG Audio
7. Digital Audio
8. Music Jingles

Credit: Kenney (kenney.nl), CC0 1.0. A table of pack, original file and new file goes here when the set is built.
