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
