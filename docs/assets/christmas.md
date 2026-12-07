# Christmas break: art direction

Kanto Life is set during **Christmas break** (Pasko) in a Filipino neighborhood. Warm, breezy, nostalgic, "being a kid again".
**No snow, no snowmen, no reindeer sleighs.** Light clothes, Santa hats, red shirts, parols, carolers, Noche Buena, simbang gabi, belen, bibingka, puto bumbong.
Everything is drawn in code (pixel art) and synthesized (audio). No outside files, no copyrighted songs or characters.

## Palette (use these hex values, do not invent new "Christmas" colors)

| Name | Hex | Use |
|---|---|---|
| Midnight | `#0B1233` | night sky, deepest UI shadow |
| Night blue | `#16224F` | night ground, dusk sky, loading backdrop |
| Warm gold | `#FFC857` | trim, stars, bells, bulbs, glow |
| Deep gold | `#C98A1B` | gold shadow, ribbon edge |
| Parol red | `#D62839` | parols, ribbons, shirts, bulbs |
| Deep red | `#8E1B2B` | red shadow, button pressed |
| Evergreen | `#1F6B45` | garland, holly, tree, bulbs |
| Dark green | `#134A30` | green shadow |
| Cream | `#FFF1D6` | paper, capiz, text panels |
| Bulb white | `#FFE2A0` | warm white bulbs |
| Violet | `#6B63D6` | blue-violet parol accent |

Ink for text stays `#2B1D14` (existing). Never put text on a busy decoration: text sits on cream or on a dark panel.

## Motifs

- **Parol:** 5-point star lantern in capiz style (pearly panels, alternating light and dark faces), a tail of tassels. Sizes small, medium, big. Colors: red, gold, green, white, blue-violet accent. One **big spinning parol** at the street center is the landmark.
- **String lights:** bulb garlands that sag between poles, rooftops and the store.
- **Garland and holly:** wreaths on doors, holly corners on UI frames, tinsel on the tree and railings.
- **Christmas tree:** a simple evergreen tree (and one made of recycled bottle caps and tin cans), gold star on top.
- **Belen:** small nativity scene (stable, hay, star) near the store.
- **Noche Buena:** queso de bola, ham, spaghetti tray, bibingka, puto bumbong on the store counter.
- **Ribbon and gift boxes:** red, gold and green wrapped boxes.
- **Fireflies and tiny stars** at night. No snow.

## Light colors and twinkle patterns

Bulb colors: warm white `#FFE2A0`, red `#D62839`, green `#3FBF6E` (a brighter green so it glows), gold `#FFC857`.

| Pattern | Behavior |
|---|---|
| **steady** | all bulbs on, a very slow breathing (+-6%) |
| **alternate** | even and odd bulbs swap every 0.7 s |
| **chase** | a bright pulse runs along the string, about 5 bulbs per second |

Parols pulse softly (0.6 Hz, +-15% glow). Each string has its own pattern and phase so the street never blinks in sync.

## Time of day

| Hour | Strings and parols |
|---|---|
| day (before 16:30) | strings visible but dim (10%), parols shiny in daylight color, no glow |
| 17:30 | lights start to switch on, a few at a time |
| 19:00 | full brightness (dusk) |
| night | full brightness, glow halos, colored ground light, fireflies, stars |
| 05:00 to 06:00 | fade back to daytime look |

## Which scene gets what

| Scene | Christmas treatment |
|---|---|
| Street (hub) | everything above, plus a "Merry Christmas" banner, a tree by the court, a belen by the store, wreaths, gifts, a lit tree window in the houses |
| Characters | Santa hats, reindeer headbands, red and green shirts, a lola scarf, sampaguita and tinsel, mom's festive apron. Silhouettes stay distinct. |
| HUD | holly corners, string lights on the top edge, a small parol next to the clock that glows at night |
| Pause, settings, bag, album, credits | gold and red trim, garland corners, same layouts |
| Map | hand-drawn paper map with ribbon, parol pins, string-light border, a "You are here" star |
| Title | huge glowing parol, string lights, twinkling stars, drifting lantern lights, "KANTO LIFE" with subtitle "Christmas Break" |
| Loading and story | same night street theme and a short warm line |
| Store, Bunot-Bunot, Patintero, Pogs | a few string lights and a parol on the frame, Noche Buena on the store counter; each activity keeps its own colors |

## Sound

Bells and glockenspiel, soft pad, sleigh-bell shakers, music-box feel at night. Only public-domain carols (Jingle Bells, Silent Night, Deck the Halls, We Wish You a Merry Christmas, O Come All Ye Faithful) or original tunes. Details in [audio.md](audio.md).

## Street: how it is built (part 1)

| File | Job |
|---|---|
| `game/scripts/art/xmas_art.gd` | palette constants, the 3D parol star, glow halos, wreath, window tree, garland and banner pictures |
| `game/scripts/hub/xmas_street.gd` | places everything on the street, animates parols, switches lights with the clock (`set_hour`) |
| `game/scripts/hub/xmas_lights.gd` + `xmas_lights.gdshader`, `xmas_halo.gdshader`, `xmas_sway.gdshaderinc` | string lights: three meshes (wire, bulbs, halos), sway and the three twinkle patterns in the shader |
| `game/scripts/hub/xmas_sprite.gdshader` | wreaths, garland, banner, tree in the window |

- **Real lights: 3 OmniLights** added (landmark parol, tree, belen), on top of the 6 that already existed. Everything else glows with emissive materials, shaders and additive glow sprites.
- DayLighting calls `set_hour(hour)` every frame: dull and off by day, on a few bulbs at a time from 17:30, full at 19:00, fading out 5:00 to 6:00.
- Rain: `set_raining()` shows red, gold and green streaks on the wet road under the lights.
- The banderitas span between the poles at 5.9 and 11.9 was replaced by the Merry Christmas banner. The other banderitas now use red, gold, green and cream.
- Screenshot tool: `-- <scene> <out.png> 60 hour=19 player=-6 rain` sets the clock, the player's x and rain.

## UI: how it is built (part 3)

| File | Job |
|---|---|
| `game/scripts/art/xmas_ui_art.gd` | holly corner, parol icon, gold star, ribbon, the paper map page and board, card sash, glowing button pictures (`glow_texture`) |
| `game/scripts/ui/xmas_frame.gd` | trim drawn over a page: gold and red lines, holly corners, twinkling bulbs on the top edge. `attach_hud` is the HUD version with the parol next to the clock (glows at night) |
| `game/scripts/ui/kanto_theme.gd` | buttons get a gold rim on hover and a deep-gold rim when pressed |

- Pause, settings, bag, album and credits call `XmasFrame.attach(self, page_rect)` right after their title. Layouts did not move.
- Map (M): `map_overlay.gd` now draws a parchment page with a red ribbon, string-light border, a ribbon title, a hand-drawn street board and parol pins. Spot positions and ids are unchanged. The "You are here" star follows the player.
- Pog album: each card has a red ribbon sash in its top-left corner. Pog data is untouched.
- Screenshot tool: `-- <scene> <out.png> 40 call=open` calls a method on the scene (the pause menu needs `call=open`).

## Title, loading and story (part 4)

- `TitleArt.night_sky()` replaces the morning sky. `title.gd` multiplies the street layers with a deep blue ramp (`_add_night_tint`), so the daytime houses read as night, then adds `XmasTitle` on top.
- `game/scripts/title/xmas_title.gd` (`XmasTitle`): twinkling stars, two strings of bulbs, one huge swaying parol with an additive glow, and fireflies / lantern lights drifting up. No snow. `with_stars = false, with_parol = false` gives the light version the story scenes use.
- The tagline is now "Christmas Break". The logo art is unchanged.
- Loading screen: night-blue backdrop, bulb string and four swaying parols, the line "Christmas break has begun. The whole street is lit up. What will you do today?".
- Credits: same text and group info, framed by `XmasFrame` (part 3).
- Screenshot tool: a `.gd` path works as the first argument for screens that build their own UI (`res://scripts/ui/loading_screen.gd`), and `call=show_credits` calls a method after the scene loads.

## Sound and music (part 5)

- **Music:** `MusicScore._festive()` adds Christmas layers on top of the finished scores (after their dynamics), then `tools/bake_music.gd` baked new WAVs for hub day, hub night, title, store, minigame (Patintero) and Pogs. All original, no tune is quoted. Lengths and keys are unchanged, so the hub day and night still crossfade bar for bar.
  - hub day and title: glockenspiel sparkles on chord tones plus sleigh-bell jingles on beats 2 and 4 (new instrument `MusicVoices.SLEIGH`)
  - hub night: a quiet music-box arpeggio (a bar of rest after every three) and one soft jingle every eight bars
  - store: a bell ding on beats 2 and 4, jingles on the offbeats in the B section
  - Patintero: a high bell ping on the offbeat
  - Pogs: minor-key bell ticks, rising bells in the bridge
  - measured with the baked WAVs: the bell layer sits about 15 dB under the mix, RMS stays at -20 dBFS, peaks stay at or under -2.5 dBFS (nothing clips)
- **Sound effects** (`SfxWorld`, quiet): `xmas_far_carol`, `xmas_radio` (a made-up jingle on a tiny radio), `xmas_firecracker`, `xmas_chime` (plays once when the lights come on, about 17:30), plus the street ones from part 2. `XmasCarolers` plays one far-away sound every 22 to 42 s between 17:30 and 22:30.
- **UI:** `ui_open` and `ui_confirm` now have a soft bell timbre; `ui_error` is unchanged.
- Peak of the new effects (headless render): -12 to -4 dBFS.

## Street render pass

- **Look:** `DayLighting._grade()` sets the film tone curve, neutral contrast and slightly muted color, and stronger ambient occlusion in the corners. The sun is a bit lower at noon and wider (`light_angular_distance`), so shadows are longer and softer.
- **Wear:** `game/scripts/hub/street_grime.gd` paints dirt over the plain tiles with flat quads: grime at the foot of the walls, dark gutters, tire tracks, oil stains, tar patches, two manholes. No collision, no depth writes.
- **Motion:** `game/scripts/hub/street_motion.gd` has steam rising from the karinderya pots and a few leaves drifting past the player (CPU particles, about 30 quads). The player also breathes a little when standing still (`HubPlayer._breathe`).
- No new lights. Measured on the hub with real input: 7.9 to 8.4 ms per frame, p99 about 12 ms.
