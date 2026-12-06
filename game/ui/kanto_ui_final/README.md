# Kanto Life: sticker-style menus (final package)

Six screens in one style: Settings, How to Play, Pause, Pog Album, Bag, Kanto Street Map. Everything is laid out for a **1280x720** viewport. Positions are screen pixels from the top-left corner. Each PNG is trimmed to its content, so put a TextureRect's top-left exactly at the listed x, y and it lines up.

- `_reference_*.png` in each folder show the finished screen. Match it.
- Import: Texture Filter **Nearest**, Mipmaps **off**, Compress **Lossless**.
- Fonts: **Pixelify Kanto** (in `fonts/`, replaces Pixelify Sans; same font with a readable 5), plus Atkinson Hyperlegible and Jersey 10, which are already in the project. Keep `OFL.txt` next to the font files.
- No rotation anywhere. The tape strips are baked into the page images.
- Button state sets (`_normal`, `_hover`, `_pressed`, `_disabled`) are all the same size, so they swap in place on a TextureButton. Hover is also the focus texture.
- Every menu sits over the game, dimmed and blurred, exactly like the current screens do. Keep the existing backdrop.

## Shared  (`shared/`)

| File | w | h | Use |
|---|---|---|---|
| `btn_back_normal.png` | 224 | 73 | Back button, normal state. Same button on every screen (TextureButton). |
| `btn_back_hover.png` | 224 | 73 | Back button, hover AND focus state. |
| `btn_back_pressed.png` | 224 | 73 | Back button, pressed state. |
| `part_slider_track.png` | 40 | 16 | StyleBoxTexture track (Settings sliders, Album progress bar). Texture margins 3/3/3/3. |
| `part_slider_fill.png` | 40 | 16 | StyleBoxTexture fill (Settings sliders, Album progress bar). Texture margins 3/3/3/3. |
| `coin_inline.png` | 18 | 18 | Inline coin for the Bunot-Bunot description: RichTextLabel `[img]res://.../coin_inline.png[/img]5 per draw...` |
| `hud_icon_coin.png` | 44 | 48 | Same file as the HUD icon. Used on the Bag screen. |
| `hud_icon_pogs.png` | 44 | 48 | Same file as the HUD icon. Used on the Bag screen. |

**Back button placement:** every screen lists a "Back button" rect under Controls. Put the Back TextureButton at **rect x -7, rect y -7** (the texture includes its white sticker edge). Esc also triggers Back on every screen.

## Settings  (`settings/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `settings_page.png` | 196 | 59 | 888 | 609 | Page background, tape included. Place it first, behind everything. |
| `settings_title.png` | 515 | 51 | 250 | 83 |  |
| `label_audio.png` | 315 | 187 | 97 | 51 |  |
| `focus_highlight.png` | 304 | 309 | 412 | 46 | Highlighter stroke behind the focused row. Move it to whichever row has focus. Hidden when nothing is focused. |
| `slider_grabber_pog.png` | 486 | 315 | 32 | 36 | HSlider grabber icon (theme: grabber, grabber_highlight). Shown here on the Music slider. |
| `label_display.png` | 727 | 187 | 117 | 51 |  |
| `checkbox_off.png` | 963 | 332 | 34 | 34 | CheckBox unchecked icon. |
| `checkbox_on.png` | 960 | 370 | 40 | 42 | CheckBox checked icon (gold star). |
| `icon_eraser.png` | 318 | 590 | 34 | 22 | Icon for the Reset to defaults button. |
| `../shared/btn_back_normal.png` | 783 | 567 | 224 | 73 | Back button, normal state. Same button on every screen (TextureButton). |
| `../shared/part_slider_track.png` | - | - | 40 | 16 | StyleBoxTexture track (Settings sliders, Album progress bar). Texture margins 3/3/3/3. |
| `../shared/part_slider_fill.png` | - | - | 40 | 16 | StyleBoxTexture fill (Settings sliders, Album progress bar). Texture margins 3/3/3/3. |
| `part_quality_normal.png` | - | - | 54 | 50 | StyleBoxTexture for the Quality buttons: normal, hover, focus. Texture margins L7 T7 R7 B12. Content margins L14 R14 T7 B11. |
| `part_quality_selected.png` | - | - | 54 | 50 | Same as normal, for the pressed/selected state. |
| `../shared/btn_back_hover.png` | 783 | 567 | 224 | 73 | Back button, hover AND focus state. |
| `../shared/btn_back_pressed.png` | 783 | 567 | 224 | 73 | Back button, pressed state. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Master label | Master | 318 | 263 | 100 | 25 | Pixelify Kanto SemiBold | 21px | `#2b3a67` |
| Master value | 100% | 642 | 262 | 60 | 26 | Pixelify Kanto Bold | 22px | `#2b3a67` |
| Music label | Music | 318 | 319 | 100 | 25 | Pixelify Kanto SemiBold | 21px | `#2b3a67` |
| Music value | 35% | 642 | 318 | 60 | 26 | Pixelify Kanto Bold | 22px | `#2b3a67` |
| SFX label | SFX | 318 | 375 | 100 | 25 | Pixelify Kanto SemiBold | 21px | `#2b3a67` |
| SFX value | 100% | 642 | 374 | 60 | 26 | Pixelify Kanto Bold | 22px | `#2b3a67` |
| Ambient label | Ambient | 318 | 431 | 100 | 25 | Pixelify Kanto SemiBold | 21px | `#2b3a67` |
| Ambient value | 80% | 642 | 430 | 60 | 26 | Pixelify Kanto Bold | 22px | `#2b3a67` |
| Quality label | Quality | 730 | 241 | 272 | 22 | Pixelify Kanto SemiBold | 18px | `#5a6a90` |
| Quality: Low | Low | 730 | 271 | 69 | 42 | Pixelify Kanto Bold | 18px | `#2b1d14` |
| Quality: Medium | Medium | 811 | 271 | 99 | 42 | Pixelify Kanto Bold | 18px | `#2b1d14` |
| Quality: High (selected) | High | 922 | 271 | 70 | 42 | Pixelify Kanto Bold | 18px | `#ffffff` |
| Fullscreen label | Fullscreen | 730 | 337 | 103 | 24 | Pixelify Kanto SemiBold | 20px | `#2b3a67` |
| OFF text | OFF | 918 | 337 | 30 | 24 | Jersey 10 Regular | 22px | `#a0957c` |
| VSync label | VSync | 730 | 380 | 59 | 24 | Pixelify Kanto SemiBold | 20px | `#2b3a67` |
| ON text | ON | 918 | 380 | 30 | 24 | Jersey 10 Regular | 22px | `#2b3a67` |
| Shadows label | Shadows | 730 | 423 | 87 | 24 | Pixelify Kanto SemiBold | 20px | `#2b3a67` |
| Screen shake label | Screen shake | 730 | 466 | 134 | 24 | Pixelify Kanto SemiBold | 20px | `#2b3a67` |
| Show controls label | Show controls | 730 | 509 | 143 | 24 | Pixelify Kanto SemiBold | 20px | `#2b3a67` |
| Reset to defaults text | Reset to defaults | 358 | 591 | 156 | 21 | Pixelify Kanto Bold | 17px | `#7b6c58` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Master slider | 432 | 267 | 196 | 16 |
| Music slider | 432 | 323 | 196 | 16 |
| SFX slider | 432 | 379 | 196 | 16 |
| Ambient slider | 432 | 435 | 196 | 16 |
| Quality button group (3 buttons, 12px gap) | 730 | 271 | 272 | 42 |
| Fullscreen checkbox | 958 | 327 | 44 | 44 |
| VSync checkbox | 958 | 370 | 44 | 44 |
| Shadows checkbox | 958 | 413 | 44 | 44 |
| Screen shake checkbox | 958 | 456 | 44 | 44 |
| Show controls checkbox | 958 | 499 | 44 | 44 |
| Reset to defaults button (icon + text) | 320 | 591 | 194 | 21 |

## How to Play  (`how_to_play/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `howto_page.png` | 80 | 39 | 1120 | 644 | Page background, tape included. Place it first, behind everything. |
| `howto_title.png` | 493 | 31 | 294 | 83 |  |
| `label_controls.png` | 197 | 159 | 138 | 51 |  |
| `keys_wasd.png` | 197 | 220 | 132 | 95 |  |
| `key_e.png` | 197 | 317 | 40 | 47 |  |
| `keys_jim.png` | 197 | 361 | 121 | 47 |  |
| `key_space.png` | 197 | 405 | 79 | 47 |  |
| `keys_123.png` | 197 | 449 | 120 | 47 |  |
| `key_esc.png` | 197 | 493 | 58 | 47 |  |
| `label_around_the_kanto.png` | 581 | 159 | 235 | 51 |  |
| `badge_pogs.png` | 581 | 223 | 64 | 68 |  |
| `tag_waiting_shed.png` | 719 | 218 | 105 | 36 |  |
| `chip_win_pogs.png` | 1022 | 234 | 105 | 47 |  |
| `badge_patintero.png` | 581 | 307 | 64 | 68 |  |
| `tag_chalk_court.png` | 776 | 302 | 101 | 36 |  |
| `chip_20_per_win.png` | 1001 | 317 | 126 | 48 | Coin icon replaces the peso sign (Pixelify has no ₱ glyph). |
| `badge_sari_sari.png` | 581 | 391 | 64 | 68 |  |
| `chip_shop.png` | 1052 | 402 | 75 | 47 |  |
| `badge_bunot_bunot.png` | 581 | 475 | 64 | 68 |  |
| `../shared/coin_inline.png` | 662 | 502 | 18 | 18 | Inline coin for the Bunot-Bunot description: RichTextLabel `[img]res://.../coin_inline.png[/img]5 per draw...` |
| `chip_legendary.png` | 980 | 486 | 147 | 47 |  |
| `label_goal.png` | 197 | 586 | 87 | 51 |  |
| `pog_slot_empty.png` | - | - | 15 | 15 | One empty album slot. Repeat 30x in an HBoxContainer, separation 5. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Walk | Walk | 344 | 242 | 133 | 26 | Pixelify Kanto Bold | 22px | `#2b3a67` |
| around the kanto | around the kanto | 344 | 268 | 133 | 18 | Pixelify Kanto SemiBold | 15px | `#5a6a90` |
| Talk / enter | Talk / enter | 340 | 326 | 112 | 22 | Pixelify Kanto SemiBold | 19px | `#2b3a67` |
| Album · Bag · Map | Album · Bag · Map | 340 | 370 | 151 | 22 | Pixelify Kanto SemiBold | 19px | `#2b3a67` |
| Confirm / press | Confirm / press | 340 | 414 | 145 | 22 | Pixelify Kanto SemiBold | 19px | `#2b3a67` |
| Pick a pog or option | Pick a pog or option | 340 | 458 | 185 | 22 | Pixelify Kanto SemiBold | 19px | `#2b3a67` |
| Pause / back | Pause / back | 340 | 502 | 120 | 22 | Pixelify Kanto SemiBold | 19px | `#2b3a67` |
| Place name: Pogs | Pogs | 662 | 222 | 50 | 25 | Pixelify Kanto Bold | 21px | `#2b1d14` |
| Pogs description | Place a bet, play rock-paper-scissors, and slam. Face-up pogs are yours. | 662 | 249 | 347 | 40 | Atkinson Hyperlegible Regular | 16px | `#2b3a67` |
| Place name: Patintero | Patintero | 662 | 306 | 107 | 25 | Pixelify Kanto Bold | 21px | `#2b1d14` |
| Patintero description | Cross the court and get back without getting tagged. | 662 | 333 | 326 | 40 | Atkinson Hyperlegible Regular | 16px | `#2b3a67` |
| Place name: Sari-Sari Store | Sari-Sari Store | 662 | 400 | 164 | 25 | Pixelify Kanto Bold | 21px | `#2b1d14` |
| Sari-Sari description | Wait in line to buy snacks, blind packs, and slammers. | 662 | 427 | 377 | 20 | Atkinson Hyperlegible Regular | 16px | `#2b3a67` |
| Place name: Bunot-Bunot | Bunot-Bunot | 662 | 474 | 137 | 25 | Pixelify Kanto Bold | 21px | `#2b1d14` |
| Bunot-Bunot description (RichTextLabel, inline coin_inline.png before 5) | 5 per draw. The only place to find the 2 legendary pogs. | 662 | 501 | 305 | 40 | Atkinson Hyperlegible Regular | 16px | `#2b3a67` |
| Goal text | Collect all 30 pogs for your album! | 297 | 587 | 595 | 24 | Pixelify Kanto Bold | 20px | `#2b1d14` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| 30 pog slots (HBox, 5px gap) using pog_slot_empty.png | 297 | 617 | 595 | 15 |
| Back button (shared btn_back_*) | 908 | 582 | 210 | 54 |

## Pause  (`pause/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `pause_page.png` | 413 | 106 | 454 | 508 | Page background, tape included. Place it first. |
| `pause_title.png` | 532 | 93 | 216 | 83 |  |
| `btn_resume_normal.png` | 487 | 213 | 314 | 77 | Resume button, normal state. |
| `btn_resume_hover.png` | 487 | 213 | 314 | 77 | Resume button, hover AND focus state. |
| `btn_resume_pressed.png` | 487 | 213 | 314 | 77 | Resume button, pressed state. |
| `btn_settings_normal.png` | 487 | 293 | 314 | 77 | Settings button, normal state. |
| `btn_settings_hover.png` | 487 | 293 | 314 | 77 | Settings button, hover AND focus state. |
| `btn_settings_pressed.png` | 487 | 293 | 314 | 77 | Settings button, pressed state. |
| `btn_controls_normal.png` | 487 | 373 | 314 | 77 | Controls button, normal state. |
| `btn_controls_hover.png` | 487 | 373 | 314 | 77 | Controls button, hover AND focus state. |
| `btn_controls_pressed.png` | 487 | 373 | 314 | 77 | Controls button, pressed state. |
| `btn_quit_normal.png` | 487 | 453 | 314 | 77 | Quit button, normal state. |
| `btn_quit_hover.png` | 487 | 453 | 314 | 77 | Quit button, hover AND focus state. |
| `btn_quit_pressed.png` | 487 | 453 | 314 | 77 | Quit button, pressed state. |
| `focus_cursor_pog.png` | 453 | 233 | 32 | 36 | Pog cursor on the left edge of the focused Pause button. x stays 453; y = focused button texture y +20. A small 2 px bob is fine, no rotation. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Hint | press Esc to resume | 444 | 559 | 392 | 19 | Pixelify Kanto SemiBold | 16px | `#5a6a90` |

## Pog Album, page 1 (collected pogs)  (`pog_album/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `album_page.png` | 50 | 32 | 1180 | 650 | Page background, tape included. Place it first. |
| `album_title.png` | 509 | 23 | 262 | 83 |  |
| `album_count_icon.png` | 835 | 100 | 38 | 42 | Album icon next to the 6/30 counter. |
| `slot_frame.png` | 170 | 162 | 300 | 196 | Dashed pencil frame for ONE slot (slot 1 shown). Grid of 3 x 2: next column +330 px, next row +218 px. Same frame for collected and locked slots. |
| `pog_sticker_backing.png` | 192 | 205 | 110 | 115 | White sticker disc behind a collected pog (slot 1 shown). Put the pog texture on top, 96x96, centered (pog top-left = backing x + 7, y + 7). |
| `chip_common.png` | 319 | 274 | 89 | 38 | Rarity chip under the pog name (slot 1). Make one per rarity if you have more than Common (same shape, swap color). |
| `btn_prev_disabled.png` | 163 | 581 | 134 | 69 | Prev button, disabled state (page 1). |
| `btn_next_normal.png` | 520 | 581 | 134 | 69 | Next button, normal state. |
| `btn_next_hover.png` | 520 | 581 | 134 | 69 | Next button, hover AND focus state. |
| `btn_next_pressed.png` | 520 | 581 | 134 | 69 | Next button, pressed state. |
| `page_dot_off.png` | - | - | 14 | 14 | Page dot, other pages. HBox of 5, separation 8. |
| `page_dot_on.png` | - | - | 14 | 14 | Page dot, current page. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Collected count | 6/30 | 883 | 106 | 47 | 31 | Pixelify Kanto Bold | 26px | `#2b1d14` |
| Pog number | #01 | 322 | 215 | 88 | 26 | Pixelify Kanto Bold | 22px | `#7a5634` |
| Pog name | Tsinelas | 322 | 243 | 88 | 26 | Pixelify Kanto Bold | 22px | `#2b1d14` |
| Page text | Page 1 / 5 | 428 | 602 | 81 | 22 | Pixelify Kanto SemiBold | 18px | `#2b3a67` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Collection progress bar (TextureProgressBar or HSlider style: part_slider_track / part_slider_fill) | 940 | 112 | 200 | 18 |
| Pog art (your pog texture, 3x native = 96x96) | 199 | 212 | 96 | 96 |
| Page dots (5) | 308 | 606 | 102 | 14 |
| Back button (shared btn_back_*) | 930 | 586 | 210 | 54 |

## Pog Album, page 2 (locked pogs)  (`pog_album/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `pog_locked.png` | 197 | 210 | 100 | 100 | Locked slot art (slot 1 position on page 2). Replaces the backing + pog when a pog is not collected. |
| `icon_lock.png` | 322 | 280 | 16 | 18 | Lock sticker under the ??? name on locked slots. |
| `btn_prev_normal.png` | 163 | 581 | 134 | 69 | Prev button, normal state. |
| `btn_prev_hover.png` | 163 | 581 | 134 | 69 | Prev button, hover AND focus state. |
| `btn_prev_pressed.png` | 163 | 581 | 134 | 69 | Prev button, pressed state. |
| `btn_next_disabled.png` | 520 | 581 | 134 | 69 | Next button, disabled state (page 5). |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Collected count | 6/30 | 883 | 106 | 47 | 31 | Pixelify Kanto Bold | 26px | `#2b1d14` |
| Locked number | #07 | 322 | 218 | 42 | 26 | Pixelify Kanto Bold | 22px | `#7d8fb3` |
| Locked name | ??? | 322 | 246 | 42 | 26 | Pixelify Kanto Bold | 22px | `#7d8fb3` |
| Page text | Page 2 / 5 | 428 | 602 | 85 | 22 | Pixelify Kanto SemiBold | 18px | `#2b3a67` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Collection progress bar (TextureProgressBar or HSlider style: part_slider_track / part_slider_fill) | 940 | 112 | 200 | 18 |
| Page dots (5) | 308 | 606 | 102 | 14 |
| Back button (shared btn_back_*) | 930 | 586 | 210 | 54 |

## Bag  (`bag/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `bag_page.png` | 353 | 84 | 574 | 556 | Page background, tape included. Place it first. |
| `bag_title.png` | 566 | 71 | 148 | 83 |  |
| `label_items.png` | 471 | 347 | 107 | 51 | Section label above the item grid. |
| `item_slot_empty.png` | 474 | 414 | 62 | 62 | One empty item slot (first of 5 shown). GridContainer, 5 columns, separation 14. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Pesos label | Pesos | 532 | 209 | 65 | 26 | Pixelify Kanto SemiBold | 22px | `#2b3a67` |
| Pesos value | 50 | 805 | 202 | 41 | 41 | Pixelify Kanto Bold | 34px | `#2b1d14` |
| Pogs label | Pogs in bag | 532 | 275 | 118 | 26 | Pixelify Kanto SemiBold | 22px | `#2b3a67` |
| Pogs value | 10 | 811 | 268 | 35 | 41 | Pixelify Kanto Bold | 34px | `#2b1d14` |
| Empty hint | Items from the tindahan will show up here | 474 | 498 | 382 | 19 | Pixelify Kanto SemiBold | 16px | `#5a6a90` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Pesos icon (HUD hud_icon_coin.png) | 474 | 198 | 44 | 48 |
| Pogs icon (HUD hud_icon_pogs.png) | 474 | 264 | 44 | 48 |
| Item grid (GridContainer 5 columns, h/v separation 14) using item_slot_empty.png | 474 | 414 | 366 | 62 |
| Back button (shared btn_back_*) | 539 | 544 | 210 | 54 |

## Kanto Street Map  (`map/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `map_page.png` | 224 | 90 | 832 | 540 | Page background, tape included. Place it first. |
| `map_title.png` | 425 | 81 | 430 | 83 |  |
| `map_board.png` | 331 | 195 | 654 | 289 | The street drawing: grass, sidewalk, road. Pins go on top of it. |
| `pin_home.png` | 406 | 251 | 49 | 52 | Place pin. |
| `tag_home.png` | 401 | 299 | 59 | 33 | Label under the pin. Keep the tag centered under its pin. |
| `pin_sari_sari.png` | 537 | 251 | 49 | 52 | Place pin. |
| `tag_sari_sari.png` | 518 | 299 | 87 | 33 | Label under the pin. Keep the tag centered under its pin. |
| `pin_waiting_shed.png` | 675 | 251 | 49 | 52 | Place pin. |
| `tag_waiting_shed.png` | 644 | 299 | 112 | 33 |  |
| `pin_hangout.png` | 804 | 251 | 49 | 52 | Place pin. |
| `tag_hangout.png` | 787 | 299 | 83 | 33 | Label under the pin. Keep the tag centered under its pin. |
| `pin_patintero.png` | 874 | 379 | 49 | 52 | Place pin. |
| `tag_patintero.png` | 851 | 427 | 94 | 33 | Label under the pin. Keep the tag centered under its pin. |
| `pin_you.png` | 642 | 327 | 52 | 56 | Player marker. Move it with the player position. |
| `tag_you.png` | 644 | 377 | 48 | 33 | Label under the player marker. Keep it 50 px below pin_you. |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Map area (place pins inside, positions from game world) | 338 | 202 | 648 | 278 |
| Back button (shared btn_back_*) | 539 | 534 | 210 | 54 |

## Behaviour notes

- **Back** uses the three shared textures on every screen. Esc also triggers Back. The Pog Album's old "Close" button is now "Back" so every screen matches.
- **Focus**: buttons use their hover texture as the focus texture. Don't use Godot's default focus rectangle anywhere (empty StyleBox for "focus"). Settings also moves `focus_highlight.png` behind the focused row. Pause also moves `focus_cursor_pog.png` to the focused button.
- **Pause**: four buttons in a VBox, separation 22 (Resume, Settings, Controls, Quit). Resume has focus when the menu opens. "Controls" opens How to Play. The reference shows Resume in its hover/focus state on purpose.
- **Settings**: ON/OFF text next to each checkbox follows the checkbox (ON `#2b3a67`, OFF `#a0957c`). Slider values update live.
- **Pog Album**: 3 x 2 slots per page, 5 pages, 30 pogs. Collected slot = `slot_frame` + `pog_sticker_backing` + the pog's own texture at 96x96 (3x its 32 px art, Nearest) + number, name, rarity chip. Locked slot = `slot_frame` + `pog_locked` + number + "???" + `icon_lock`. Prev is disabled on page 1, Next is disabled on page 5. The counter and the progress bar use the real collected count. In the counter, the collected number is 26px `#2b1d14` and "/30" is 18px `#7a5634` (two Labels in an HBox, bottom-aligned, or one RichTextLabel). Left/Right arrows (or Q/E) also flip pages.
- **Bag**: the peso amount uses the coin icon, never the ₱ character (Pixelify has no ₱ glyph). When the player has items, show each item icon centered in a slot and hide the hint text.
- **Map**: pins are placed from game-world positions mapped into the "Map area" rect. The pin positions in the table are the reference layout. `pin_you` follows the player; keep `tag_you` 50 px under it. Tags are centered under their pins.
- The How to Play place icons and the Pause icons were rebuilt from screenshots. If the original icon files exist in the project, you can swap them in later.
