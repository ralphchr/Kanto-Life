# Kanto Life: sticker-style UI at 1920x1080

Everything here is laid out for a **1920x1080** base resolution. It replaces the earlier 1280x720 package: same designs, re-exported at 1.5x so nothing gets stretched. Positions are screen pixels from the top-left of a 1920x1080 viewport. Each PNG is trimmed to its content, so a TextureRect's top-left goes exactly at the listed x, y with no scaling.

- `_reference_*_1080p.png` in each folder show the finished screen. Match them.
- Fonts: **Pixelify Kanto** (in `fonts/`, replaces Pixelify Sans: readable 5, open C and c, and the broken fi/fl ligatures removed), plus Atkinson Hyperlegible and Jersey 10, which are already in the project. Keep `OFL.txt` next to the font files.
- No rotation anywhere. The tape strips are baked into the page images.
- Button state sets (`_normal`, `_hover`, `_pressed`, `_disabled`) are the same size, so they swap in place on a TextureButton. Hover is also the focus texture.
- Every menu sits over the game (or the main menu), dimmed and blurred, like the current screens.

## Project setup for 1080p

- Project Settings > Display > Window: **Viewport Width 1920, Viewport Height 1080**. Stretch **Mode = canvas_items**, **Aspect = keep**.
- UI PNGs: import with Mipmaps **on**, Compress **Lossless**. On the root Control of each UI scene (and the HUD), set **Texture Filter = Linear Mipmap**; children inherit it. At 1920x1080 the UI is drawn 1:1, so the filter makes no difference and it stays crisp. At 1280x720 it shrinks smoothly instead of dropping pixel rows.
- Exception: pog textures you scale up at runtime (album slots, won-pog slots) set **Texture Filter = Nearest** on that TextureRect.
- Fonts: canvas_items mode re-renders fonts at the real window size, so text stays sharp at every resolution.

## Resolution setting

Settings has a new **Resolution** selector under Quality (left/right arrows, value in the middle).

- Options: 1280 x 720, 1600 x 900, 1920 x 1080, 2560 x 1440, 3840 x 2160. Only list the ones that fit the monitor (`DisplayServer.screen_get_size()`).
- **Windowed:** resize the window (`DisplayServer.window_set_size`) and center it on the screen.
- **Fullscreen:** the window always uses the monitor's native size. The selector then sets the 3D render resolution instead: `get_viewport().scaling_3d_scale = clamp(chosen_height / screen_height, 0.25, 1.0)`. The UI stays sharp while the 3D world renders at the lower resolution (good for slow PCs).
- Save it in `user://settings.cfg` and apply it on startup, before the first frame. First launch: 1920 x 1080 if it fits, otherwise the largest option that does.
- Left/Right arrows (and the arrow buttons) cycle through the options. Reset to defaults resets it too.

## HUD  (`hud/`)

Same sticker HUD, redrawn at 1080p (pixel art at 3x instead of 2x). Everything upright.

| File | w | h | Use |
|---|---|---|---|
| `clock_center.png` | 18 | 18 | Cap over the hands, centered on the dial center |
| `clock_face.png` | 156 | 162 | Clock dial. Dial center is at (78, 78), not the image center, because of the shadow at the bottom |
| `clock_hand_hour.png` | 9 | 72 | Hour hand, pivot = image center, placed on the dial center. rotation = (h % 12 + m / 60) * 30 |
| `clock_hand_minute.png` | 6 | 102 | Minute hand, pivot = image center, placed on the dial center. rotation = m * 6 |
| `hotbar_album.png` | 77 | 93 | Hotbar button (icon + keycap in one sticker) |
| `hotbar_album_icon_only.png` | 68 | 78 | Same icon without the keycap, for rebinding or controller prompts |
| `hotbar_badge_new.png` | 30 | 30 | Red "!" badge on the album button, offset (-9, -12) |
| `hotbar_bag.png` | 85 | 93 | Hotbar button (icon + keycap in one sticker) |
| `hotbar_bag_icon_only.png` | 76 | 78 | Same icon without the keycap, for rebinding or controller prompts |
| `hotbar_map.png` | 91 | 85 | Hotbar button (icon + keycap in one sticker) |
| `hotbar_map_icon_only.png` | 76 | 70 | Same icon without the keycap, for rebinding or controller prompts |
| `hotbar_settings.png` | 109 | 97 | Hotbar button (icon + keycap in one sticker) |
| `hotbar_settings_icon_only.png` | 76 | 82 | Same icon without the keycap, for rebinding or controller prompts |
| `hud_icon_album.png` | 57 | 63 | Album progress icon |
| `hud_icon_coin.png` | 66 | 72 | Money counter icon |
| `hud_icon_pogs.png` | 66 | 72 | Pog counter icon |
| `prompt_key_e.png` | 45 | 60 | "E" keycap for the interact prompt |
| `speech_bubble_9slice.png` | 60 | 66 | NPC speech bubble, NinePatchRect / StyleBoxTexture. Texture margins L12 T12 R12 B18. Content margins L22 T14 R22 B20 |
| `speech_bubble_tail.png` | 27 | 25 | Tail under the bubble. Its top row sits 6 px above the bubble's bottom edge so it joins the ink border. x = where the speaker is |

**Labels** use one shared `LabelSettings`: Pixelify Kanto Bold, color `#2b1d14`, **outline size 12, outline color white**, shadow color `#2b1d14` at 45% alpha, **shadow size 12, shadow offset (0, 6)**.

| Label | Size | Color |
|---|---|---|
| Counter numbers (50, 10, 6) | 54 | `#2b1d14` |
| "/30" | 33 | `#7a5634` |
| Time "3:19 PM" | 51 | `#2b1d14` |
| "DAY 1 · Afternoon" | 26 | `#c25e2a` |
| "Talk" | 30 | `#2b1d14` |
| Speech bubble text (no outline) | 26, SemiBold | `#2b1d14` |

| Element | Position |
|---|---|
| Coin counter (icon + Label, HBox separation 9) | x 30, y 27 |
| Pog counter | x 225, y 27 |
| Album counter | x 417, y 30 |
| Time + day (right-aligned VBox) | right edge 213 px from the screen's right, y 45 |
| Clock face | right edge 33 px from the screen's right, y 21 |
| Hotbar (HBox, separation 21, bottom-aligned) | x 30, bottom edge 30 px from the screen's bottom |
| Interact prompt (`prompt_key_e` + "Talk", HBox separation 9) | above the NPC / player |

## Shared  (`shared/`)

| File | w | h | Use |
|---|---|---|---|
| `btn_back_normal.png` | 337 | 112 | Back button, normal state. Same button on every screen (TextureButton). |
| `btn_back_hover.png` | 337 | 112 | Back button, hover AND focus state. |
| `btn_back_pressed.png` | 337 | 112 | Back button, pressed state. |
| `part_slider_track.png` | 60 | 24 | StyleBoxTexture track (Settings sliders, Album progress bar). Texture margins 6 on all sides. |
| `part_slider_fill.png` | 60 | 24 | StyleBoxTexture fill (Settings sliders, Album progress bar). Texture margins 6 on all sides. |
| `coin_inline.png` | 27 | 27 | Inline coin for the Bunot-Bunot description: RichTextLabel `[img]res://.../coin_inline.png[/img]5 per draw...` |
| `hud_icon_coin.png` | 66 | 72 | Same file as the HUD icon. Used on the Bag screen. |
| `hud_icon_pogs.png` | 66 | 72 | Same file as the HUD icon. Used on the Bag screen. |

**Back button placement:** every screen lists a "Back button" rect under Controls. Put the Back TextureButton at **(rect x -11, rect y -12)**, because the texture includes its white sticker edge. Esc also triggers Back on every screen.

## Settings  (`settings/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `settings_page.png` | 294 | 28 | 1332 | 1007 | Page background, tape included. Place it first, behind everything. |
| `settings_title.png` | 773 | 16 | 375 | 126 |  |
| `label_audio.png` | 472 | 220 | 147 | 78 |  |
| `focus_highlight.png` | 456 | 403 | 618 | 70 | Highlighter stroke behind the focused row. Move it to whichever row has focus. Hidden when nothing is focused. |
| `slider_grabber_pog.png` | 728 | 412 | 50 | 55 | HSlider grabber icon (theme: grabber, grabber_highlight). Shown here on the Music slider. |
| `label_display.png` | 1090 | 220 | 177 | 78 |  |
| `res_arrow_left.png` | 1090 | 470 | 61 | 68 | Resolution: previous option (TextureButton normal). |
| `res_arrow_right.png` | 1417 | 470 | 61 | 68 | Resolution: next option (TextureButton normal). |
| `checkbox_off.png` | 1444 | 552 | 52 | 51 | CheckBox unchecked icon. |
| `checkbox_on.png` | 1440 | 604 | 60 | 65 | CheckBox checked icon (gold star). |
| `icon_eraser.png` | 478 | 918 | 49 | 33 | Icon for the Reset to defaults button. |
| `../shared/btn_back_normal.png` | 1174 | 882 | 337 | 112 | Back button, normal state. Same button on every screen (TextureButton). |
| `../shared/part_slider_track.png` | - | - | 60 | 24 | StyleBoxTexture track (Settings sliders, Album progress bar). Texture margins 6 on all sides. |
| `../shared/part_slider_fill.png` | - | - | 60 | 24 | StyleBoxTexture fill (Settings sliders, Album progress bar). Texture margins 6 on all sides. |
| `part_quality_normal.png` | - | - | 82 | 76 | StyleBoxTexture for the Quality buttons: normal, hover, focus. Texture margins L11 T11 R11 B18. Content margins L21 R21 T11 B17. |
| `part_quality_selected.png` | - | - | 82 | 76 | Same as normal, for the pressed/selected Quality button. |
| `../shared/btn_back_hover.png` | - | - | 337 | 112 | Back button, hover AND focus state. |
| `res_arrow_left_hover.png` | - | - | 61 | 67 | Resolution left arrow, hover AND focus state. |
| `res_arrow_right_hover.png` | - | - | 61 | 67 | Resolution right arrow, hover AND focus state. |
| `../shared/btn_back_pressed.png` | - | - | 337 | 112 | Back button, pressed state. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Master label | Master | 477 | 334 | 150 | 38 | Pixelify Kanto SemiBold | 32px | `#2b3a67` |
| Master value | 100% | 963 | 333 | 90 | 39 | Pixelify Kanto Bold | 33px | `#2b3a67` |
| Music label | Music | 477 | 418 | 150 | 38 | Pixelify Kanto SemiBold | 32px | `#2b3a67` |
| Music value | 35% | 963 | 417 | 90 | 39 | Pixelify Kanto Bold | 33px | `#2b3a67` |
| SFX label | SFX | 477 | 502 | 150 | 38 | Pixelify Kanto SemiBold | 32px | `#2b3a67` |
| SFX value | 100% | 963 | 501 | 90 | 39 | Pixelify Kanto Bold | 33px | `#2b3a67` |
| Ambient label | Ambient | 477 | 586 | 150 | 38 | Pixelify Kanto SemiBold | 32px | `#2b3a67` |
| Ambient value | 80% | 963 | 585 | 90 | 39 | Pixelify Kanto Bold | 33px | `#2b3a67` |
| Quality label | Quality | 1095 | 302 | 408 | 33 | Pixelify Kanto SemiBold | 27px | `#5a6a90` |
| Quality: Low | Low | 1095 | 346 | 104 | 63 | Pixelify Kanto Bold | 27px | `#2b1d14` |
| Quality: Medium | Medium | 1216 | 346 | 148 | 63 | Pixelify Kanto Bold | 27px | `#2b1d14` |
| Quality: High (selected) | High | 1383 | 346 | 105 | 63 | Pixelify Kanto Bold | 27px | `#ffffff` |
| Resolution label | Resolution | 1095 | 430 | 408 | 33 | Pixelify Kanto SemiBold | 27px | `#5a6a90` |
| Resolution value | 1920 x 1080 | 1158 | 476 | 252 | 51 | Pixelify Kanto Bold | 28px | `#2b3a67` |
| Fullscreen label | Fullscreen | 1095 | 560 | 154 | 36 | Pixelify Kanto SemiBold | 30px | `#2b3a67` |
| OFF text | OFF | 1377 | 560 | 45 | 36 | Jersey 10 Regular | 33px | `#a0957c` |
| VSync label | VSync | 1095 | 620 | 88 | 36 | Pixelify Kanto SemiBold | 30px | `#2b3a67` |
| ON text | ON | 1377 | 620 | 45 | 36 | Jersey 10 Regular | 33px | `#2b3a67` |
| Shadows label | Shadows | 1095 | 680 | 130 | 36 | Pixelify Kanto SemiBold | 30px | `#2b3a67` |
| Screen shake label | Screen shake | 1095 | 740 | 201 | 36 | Pixelify Kanto SemiBold | 30px | `#2b3a67` |
| Show controls label | Show controls | 1095 | 800 | 214 | 36 | Pixelify Kanto SemiBold | 30px | `#2b3a67` |
| Reset to defaults text | Reset to defaults | 537 | 920 | 234 | 32 | Pixelify Kanto Bold | 26px | `#7b6c58` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Master slider | 648 | 340 | 294 | 24 |
| Music slider | 648 | 424 | 294 | 24 |
| SFX slider | 648 | 508 | 294 | 24 |
| Ambient slider | 648 | 592 | 294 | 24 |
| Quality button group (3 buttons, 12px gap) | 1095 | 346 | 408 | 63 |
| Resolution selector (arrow button, value Label, arrow button; 8px gap) | 1095 | 476 | 408 | 51 |
| Fullscreen checkbox | 1437 | 544 | 66 | 66 |
| VSync checkbox | 1437 | 604 | 66 | 66 |
| Shadows checkbox | 1437 | 664 | 66 | 66 |
| Screen shake checkbox | 1437 | 724 | 66 | 66 |
| Show controls checkbox | 1437 | 784 | 66 | 66 |
| Reset to defaults button (icon + text) | 480 | 920 | 291 | 32 |

## How to Play  (`how_to_play/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `howto_page.png` | 120 | 58 | 1680 | 966 | Page background, tape included. Place it first, behind everything. |
| `howto_title.png` | 739 | 46 | 441 | 126 |  |
| `label_controls.png` | 295 | 238 | 208 | 78 |  |
| `keys_wasd.png` | 295 | 329 | 199 | 144 |  |
| `key_e.png` | 295 | 475 | 61 | 72 |  |
| `keys_jim.png` | 295 | 541 | 183 | 72 |  |
| `key_space.png` | 295 | 607 | 120 | 72 |  |
| `keys_123.png` | 295 | 673 | 181 | 72 |  |
| `key_esc.png` | 295 | 739 | 88 | 72 |  |
| `label_around_the_kanto.png` | 871 | 238 | 354 | 78 |  |
| `badge_pogs.png` | 871 | 334 | 97 | 103 |  |
| `tag_waiting_shed.png` | 1078 | 326 | 159 | 56 | Label under the pin, centered. |
| `chip_win_pogs.png` | 1532 | 350 | 159 | 72 |  |
| `badge_patintero.png` | 871 | 460 | 97 | 103 |  |
| `tag_chalk_court.png` | 1163 | 452 | 153 | 56 |  |
| `chip_20_per_win.png` | 1501 | 475 | 190 | 73 | Coin icon replaces the peso sign (Pixelify has no ₱ glyph). |
| `badge_sari_sari.png` | 871 | 586 | 97 | 103 |  |
| `chip_shop.png` | 1577 | 602 | 114 | 72 |  |
| `badge_bunot_bunot.png` | 871 | 712 | 97 | 103 |  |
| `../shared/coin_inline.png` | 993 | 753 | 27 | 27 | Inline coin for the Bunot-Bunot description: RichTextLabel `[img]res://.../coin_inline.png[/img]5 per draw...` |
| `chip_legendary.png` | 1469 | 728 | 222 | 72 |  |
| `label_goal.png` | 295 | 878 | 132 | 78 |  |
| `pog_slot_empty.png` | - | - | 23 | 23 | One empty album slot. Repeat 30x in an HBoxContainer, separation 7. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Walk | Walk | 516 | 363 | 200 | 39 | Pixelify Kanto Bold | 33px | `#2b3a67` |
| around the kanto | around the kanto | 516 | 402 | 200 | 27 | Pixelify Kanto SemiBold | 22px | `#5a6a90` |
| Talk / enter | Talk / enter | 510 | 489 | 168 | 33 | Pixelify Kanto SemiBold | 28px | `#2b3a67` |
| Album · Bag · Map | Album · Bag · Map | 510 | 555 | 226 | 33 | Pixelify Kanto SemiBold | 28px | `#2b3a67` |
| Confirm / press | Confirm / press | 510 | 621 | 224 | 33 | Pixelify Kanto SemiBold | 28px | `#2b3a67` |
| Pick a pog or option | Pick a pog or option | 510 | 687 | 278 | 33 | Pixelify Kanto SemiBold | 28px | `#2b3a67` |
| Pause / back | Pause / back | 510 | 753 | 180 | 33 | Pixelify Kanto SemiBold | 28px | `#2b3a67` |
| Place name: Pogs | Pogs | 993 | 333 | 75 | 38 | Pixelify Kanto Bold | 32px | `#2b1d14` |
| Pogs description | Place a bet, play rock-paper-scissors, and slam. Face-up pogs are yours. | 993 | 374 | 520 | 60 | Atkinson Hyperlegible Regular | 24px | `#2b3a67` |
| Place name: Patintero | Patintero | 993 | 459 | 160 | 38 | Pixelify Kanto Bold | 32px | `#2b1d14` |
| Patintero description | Cross the court and get back without getting tagged. | 993 | 500 | 489 | 60 | Atkinson Hyperlegible Regular | 24px | `#2b3a67` |
| Place name: Sari-Sari Store | Sari-Sari Store | 993 | 600 | 246 | 38 | Pixelify Kanto Bold | 32px | `#2b1d14` |
| Sari-Sari description | Wait in line to buy snacks, blind packs, and slammers. | 993 | 640 | 566 | 30 | Atkinson Hyperlegible Regular | 24px | `#2b3a67` |
| Place name: Bunot-Bunot | Bunot-Bunot | 993 | 711 | 206 | 38 | Pixelify Kanto Bold | 32px | `#2b1d14` |
| Bunot-Bunot description (RichTextLabel, inline coin_inline.png before 5) | 5 per draw. The only place to find the 2 legendary pogs. | 993 | 752 | 458 | 60 | Atkinson Hyperlegible Regular | 24px | `#2b3a67` |
| Goal text | Collect all 30 pogs for your album! | 446 | 880 | 892 | 36 | Pixelify Kanto Bold | 30px | `#2b1d14` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| 30 pog slots (HBox, 5px gap) using pog_slot_empty.png | 446 | 926 | 892 | 22 |
| Back button (shared btn_back_*) | 1362 | 873 | 315 | 81 |

## Pause  (`pause/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `pause_page.png` | 619 | 159 | 682 | 762 | Page background, tape included. Place it first, behind everything. |
| `pause_title.png` | 798 | 139 | 324 | 126 |  |
| `btn_resume_normal.png` | 730 | 319 | 472 | 117 | Resume button, normal state. |
| `btn_resume_hover.png` | 730 | 319 | 472 | 117 | Resume button, hover AND focus state. |
| `btn_resume_pressed.png` | 730 | 319 | 472 | 117 | Resume button, pressed state. |
| `btn_settings_normal.png` | 730 | 439 | 472 | 117 | Settings button, normal state. |
| `btn_settings_hover.png` | 730 | 439 | 472 | 117 | Settings button, hover AND focus state. |
| `btn_settings_pressed.png` | 730 | 439 | 472 | 117 | Settings button, pressed state. |
| `btn_controls_normal.png` | 730 | 559 | 472 | 117 | Controls button, normal state. |
| `btn_controls_hover.png` | 730 | 559 | 472 | 117 | Controls button, hover AND focus state. |
| `btn_controls_pressed.png` | 730 | 559 | 472 | 117 | Controls button, pressed state. |
| `btn_quit_normal.png` | 730 | 679 | 472 | 117 | Quit button, normal state. |
| `btn_quit_hover.png` | 730 | 679 | 472 | 117 | Quit button, hover AND focus state. |
| `btn_quit_pressed.png` | 730 | 679 | 472 | 117 | Quit button, pressed state. |
| `focus_cursor_pog.png` | 679 | 349 | 49 | 55 | Pog cursor on the left edge of the focused Pause button. x stays 679; y = focused button texture y +30. A small bob is fine, no rotation. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Hint | press Esc to resume | 666 | 838 | 588 | 28 | Pixelify Kanto SemiBold | 24px | `#5a6a90` |

## Pog Album, page 1 (collected pogs)  (`pog_album/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `album_page.png` | 75 | 48 | 1770 | 975 | Page background, tape included. Place it first, behind everything. |
| `album_title.png` | 763 | 34 | 394 | 126 |  |
| `album_count_icon.png` | 1252 | 150 | 58 | 63 | Album icon next to the counter. |
| `slot_frame.png` | 255 | 243 | 450 | 294 | Dashed pencil frame for ONE slot (slot 1 shown). Grid of 3 x 2: next column +495 px, next row +327 px. Same frame for collected and locked slots. |
| `pog_sticker_backing.png` | 288 | 307 | 165 | 173 | White sticker disc behind a collected pog (slot 1 shown). The pog texture goes on top at 128x128 (its 32 px art at 4x, Nearest), top-left = backing x +18, y +19. |
| `chip_common.png` | 478 | 410 | 135 | 59 | Rarity chip under the pog name (slot 1). Make one per rarity if you have more than Common (same shape, swap color). |
| `btn_prev_disabled.png` | 244 | 871 | 202 | 105 | Prev button, disabled state (page 1). |
| `btn_next_normal.png` | 779 | 871 | 203 | 105 | Next button, normal state. |
| `btn_next_hover.png` | 779 | 871 | 203 | 105 | Next button, hover AND focus state. |
| `btn_next_pressed.png` | 779 | 871 | 203 | 105 | Next button, pressed state. |
| `page_dot_off.png` | - | - | 21 | 21 | Page dot, other pages. HBox of 5, separation 12. |
| `page_dot_on.png` | - | - | 21 | 21 | Page dot, current page. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Collected count | 6/30 | 1324 | 159 | 70 | 46 | Pixelify Kanto Bold | 39px | `#2b1d14` |
| Pog number | #01 | 483 | 322 | 132 | 39 | Pixelify Kanto Bold | 33px | `#7a5634` |
| Pog name | Tsinelas | 483 | 364 | 132 | 39 | Pixelify Kanto Bold | 33px | `#2b1d14` |
| Page text | Page 1 / 5 | 642 | 903 | 122 | 33 | Pixelify Kanto SemiBold | 27px | `#2b3a67` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Collection progress bar (TextureProgressBar or HSlider style: part_slider_track / part_slider_fill) | 1410 | 168 | 300 | 27 |
| Pog art (your pog texture, 3x native = 96x96) | 306 | 326 | 128 | 128 |
| Page dots (5) | 462 | 909 | 153 | 21 |
| Back button (shared btn_back_*) | 1395 | 879 | 315 | 81 |

## Pog Album, page 2 (locked pogs)  (`pog_album/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `pog_locked.png` | 296 | 315 | 150 | 150 | Locked slot art (slot 1 position on page 2). Replaces the backing + pog when a pog is not collected. |
| `icon_lock.png` | 483 | 420 | 24 | 27 | Lock sticker under the ??? name on locked slots. |
| `btn_prev_normal.png` | 244 | 871 | 202 | 105 | Prev button, normal state. |
| `btn_prev_hover.png` | 244 | 871 | 202 | 105 | Prev button, hover AND focus state. |
| `btn_prev_pressed.png` | 244 | 871 | 202 | 105 | Prev button, pressed state. |
| `btn_next_disabled.png` | 779 | 871 | 203 | 105 | Next button, disabled state (page 5). |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Collected count | 6/30 | 1324 | 159 | 70 | 46 | Pixelify Kanto Bold | 39px | `#2b1d14` |
| Locked number | #07 | 483 | 327 | 63 | 39 | Pixelify Kanto Bold | 33px | `#7d8fb3` |
| Locked name | ??? | 483 | 369 | 63 | 39 | Pixelify Kanto Bold | 33px | `#7d8fb3` |
| Page text | Page 2 / 5 | 642 | 903 | 128 | 33 | Pixelify Kanto SemiBold | 27px | `#2b3a67` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Collection progress bar (TextureProgressBar or HSlider style: part_slider_track / part_slider_fill) | 1410 | 168 | 300 | 27 |
| Page dots (5) | 462 | 909 | 153 | 21 |
| Back button (shared btn_back_*) | 1395 | 879 | 315 | 81 |

## Bag  (`bag/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `bag_page.png` | 529 | 126 | 862 | 834 | Page background, tape included. Place it first, behind everything. |
| `bag_title.png` | 848 | 106 | 223 | 126 |  |
| `label_items.png` | 706 | 520 | 162 | 78 | Section label above the item grid. |
| `item_slot_empty.png` | 711 | 621 | 93 | 93 | One empty item slot (first of 5 shown). GridContainer, 5 columns, separation 21. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Pesos label | Pesos | 798 | 314 | 98 | 39 | Pixelify Kanto SemiBold | 33px | `#2b3a67` |
| Pesos value | 50 | 1208 | 303 | 62 | 62 | Pixelify Kanto Bold | 51px | `#2b1d14` |
| Pogs label | Pogs in bag | 798 | 412 | 177 | 39 | Pixelify Kanto SemiBold | 33px | `#2b3a67` |
| Pogs value | 10 | 1216 | 402 | 52 | 62 | Pixelify Kanto Bold | 51px | `#2b1d14` |
| Empty hint | Items from the tindahan will show up here | 711 | 747 | 573 | 28 | Pixelify Kanto SemiBold | 24px | `#5a6a90` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Pesos icon (HUD hud_icon_coin.png) | 711 | 297 | 66 | 72 |
| Pogs icon (HUD hud_icon_pogs.png) | 711 | 396 | 66 | 72 |
| Item grid (GridContainer 5 columns, h/v separation 14) using item_slot_empty.png | 711 | 621 | 549 | 93 |
| Back button (shared btn_back_*) | 808 | 816 | 315 | 81 |

## Kanto Street Map  (`map/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `map_page.png` | 336 | 135 | 1248 | 810 | Page background, tape included. Place it first, behind everything. |
| `map_title.png` | 637 | 121 | 646 | 126 |  |
| `map_board.png` | 496 | 292 | 982 | 435 | The street drawing: grass, sidewalk, road. Pins go on top of it. |
| `pin_home.png` | 608 | 376 | 74 | 79 | Place pin. |
| `tag_home.png` | 601 | 448 | 89 | 51 | Label under the pin, centered. |
| `pin_sari_sari.png` | 806 | 376 | 74 | 79 | Place pin. |
| `tag_sari_sari.png` | 777 | 448 | 131 | 51 | Label under the pin, centered. |
| `pin_waiting_shed.png` | 1013 | 376 | 73 | 79 | Place pin. |
| `tag_waiting_shed.png` | 966 | 448 | 169 | 51 | Label under the pin, centered. |
| `pin_hangout.png` | 1205 | 376 | 74 | 79 | Place pin. |
| `tag_hangout.png` | 1180 | 448 | 125 | 51 | Label under the pin, centered. |
| `pin_patintero.png` | 1311 | 568 | 74 | 79 | Place pin. |
| `tag_patintero.png` | 1276 | 640 | 142 | 51 | Label under the pin, centered. |
| `pin_you.png` | 962 | 490 | 80 | 85 | Player marker. Move it with the player position. |
| `tag_you.png` | 965 | 565 | 74 | 51 | Label under the player marker. Keep it 75 px below pin_you. |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Map area (place pins inside, positions from game world) | 507 | 303 | 972 | 417 |
| Back button (shared btn_back_*) | 808 | 801 | 315 | 81 |

## Credits  (`credits/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `credits_page.png` | 390 | 39 | 1140 | 1005 | Page background, tape included. Place it first, behind everything. |
| `credits_title.png` | 790 | 25 | 340 | 126 |  |
| `label_group.png` | 910 | 175 | 160 | 78 |  |
| `label_code_art_sound.png` | 790 | 311 | 400 | 78 |  |
| `label_fonts.png` | 911 | 487 | 158 | 78 |  |
| `label_engine.png` | 907 | 662 | 166 | 78 |  |
| `icon_thanks_pog.png` | 775 | 797 | 43 | 50 | Small pog sticker at both ends of the thanks line (use it twice). |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| Group name | RCB Collectibles | 838 | 254 | 304 | 39 | Pixelify Kanto Bold | 39px | `#2b1d14` |
| Made-with text | Made with all our creativity, our nostalgia, and the wish to be kids again, just one more summer on the kanto. | 585 | 390 | 810 | 78 | Atkinson Hyperlegible Regular | 27px | `#2b3a67` |
| Fonts text | Jersey 10, Bungee, Atkinson Hyperlegible, and Pixelify Kanto (modified from Pixelify Sans). All under the SIL Open Font License. | 585 | 566 | 810 | 78 | Atkinson Hyperlegible Regular | 27px | `#2b3a67` |
| Engine text | Godot 4, GDExtension | 814 | 741 | 351 | 33 | Pixelify Kanto Bold | 33px | `#2b1d14` |
| Thanks line | Salamat sa paglalaro! | 828 | 801 | 324 | 36 | Pixelify Kanto SemiBold | 30px | `#c25e2a` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Back button (shared btn_back_*) | 868 | 906 | 315 | 81 |

## Pogs vs Buboy, Rock-Paper-Scissors phase  (`pogs_vs_buboy/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `pvb_page.png` | 0 | 33 | 1920 | 1032 | Page background, tape included. Place it first, behind everything. Same page for both phases. |
| `pvb_title.png` | 634 | 16 | 651 | 126 |  |
| `step_bet_done.png` | 580 | 169 | 141 | 75 | Step tracker: Bet, done. |
| `step_rps_now.png` | 773 | 169 | 363 | 75 | Step tracker: Rock-Paper-Scissors, current. |
| `step_slam_todo.png` | 1189 | 169 | 151 | 74 | Step tracker: Slam, not yet. |
| `score_card_frame.png` | 177 | 252 | 270 | 714 | Dashed frame of a score card. Use it for both cards (Buboy card at x + 1374). |
| `label_you.png` | 193 | 271 | 118 | 78 | Score card label. |
| `pog_slot_won.png` | 198 | 414 | 66 | 66 | Empty won-pog slot. Grid of 3 columns, separation 15. A won pog goes in the slot at 64x64 (its 32 px art at 2x, Nearest). |
| `label_buboy.png` | 1567 | 271 | 160 | 78 | Score card label. |
| `viewport_frame.png` | 484 | 235 | 1024 | 464 | Photo frame around the 3D table. Transparent in the middle: put it ABOVE the SubViewportContainer. |
| `icon_stack_pog.png` | 536 | 275 | 44 | 50 | Pog icon inside the stack chip. |
| `icon_rock.png` | 652 | 775 | 88 | 70 | Hand card icon. |
| `key_1.png` | 785 | 733 | 62 | 72 | Keycap on the card corner. |
| `icon_scissors.png` | 958 | 781 | 76 | 76 | Hand card icon. |
| `key_2.png` | 1082 | 742 | 62 | 72 | Keycap on the card corner. |
| `icon_paper.png` | 1255 | 781 | 76 | 76 | Hand card icon. |
| `key_3.png` | 1379 | 742 | 62 | 72 | Keycap on the card corner. |
| `hand_card_normal.png` | - | - | 265 | 193 | Hand card background, normal (StyleBoxTexture, texture margins 12, bottom 18). |
| `hand_card_hover.png` | - | - | 265 | 193 | Hand card background, hover AND focus. Lift the card 9 px up when focused. |
| `hand_card_pressed.png` | - | - | 265 | 193 | Hand card background, pressed. |
| `part_chip_gold.png` | - | - | 100 | 67 | NinePatchRect for the stack chip. Patch margins 9 on all sides, bottom 12. |
| `part_chip_white.png` | - | - | 100 | 67 | NinePatchRect for the Buboy status chip. Patch margins 9 on all sides, bottom 12. |
| `step_bet_now.png` | - | - | 141 | 75 | Step tracker: Bet, current. |
| `step_rps_todo.png` | - | - | 363 | 74 | Step tracker: Rock-Paper-Scissors, not yet. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| You score | 0 | 399 | 278 | 27 | 57 | Jersey 10 Regular | 72px | `#2b1d14` |
| You: pogs won label | pogs won | 177 | 369 | 270 | 28 | Pixelify Kanto SemiBold | 24px | `#5a6a90` |
| You tip | Win a round to start your stack | 195 | 884 | 234 | 58 | Pixelify Kanto SemiBold | 22px | `#5a6a90` |
| Buboy score | 0 | 1773 | 278 | 27 | 57 | Jersey 10 Regular | 72px | `#2b1d14` |
| Buboy: pogs won label | pogs won | 1551 | 369 | 270 | 28 | Pixelify Kanto SemiBold | 24px | `#5a6a90` |
| Buboy tip | Don't let Buboy fill this up | 1569 | 884 | 234 | 58 | Pixelify Kanto SemiBold | 22px | `#5a6a90` |
| Stack chip text | 6 face-down | 586 | 284 | 146 | 28 | Pixelify Kanto Bold | 24px | `#2b1d14` |
| Buboy status | Buboy is picking | 1209 | 280 | 184 | 28 | Pixelify Kanto Bold | 24px | `#2b1d14` |
| Instruction | Pick your hand! | 770 | 696 | 270 | 44 | Pixelify Kanto Bold | 36px | `#2b1d14` |
| Instruction sub | press 1, 2 or 3 | 1058 | 706 | 164 | 28 | Pixelify Kanto SemiBold | 24px | `#5a6a90` |
| Card name (focused) | Rock | 662 | 843 | 75 | 32 | Pixelify Kanto Bold | 32px | `#ffffff` |
| Card hint (focused) | beats scissors | 620 | 884 | 159 | 21 | Pixelify Kanto SemiBold | 21px | `#e2fffb` |
| Card name | Scissors | 927 | 855 | 138 | 32 | Pixelify Kanto Bold | 32px | `#2b1d14` |
| Card hint | beats paper | 930 | 896 | 132 | 21 | Pixelify Kanto SemiBold | 21px | `#7a5634` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Step tracker (HBox, 10px gap, dashed connector 22px) | 51 | 174 | 1818 | 58 |
| You won-pog grid (3 columns, 10px gap, 15 slots) using pog_slot_won.png | 198 | 414 | 228 | 390 |
| Buboy won-pog grid (3 columns, 10px gap, 15 slots) using pog_slot_won.png | 1572 | 414 | 228 | 390 |
| 3D table SubViewportContainer  | 501 | 252 | 990 | 420 |
| Stack chip (NinePatchRect part_chip_gold + icon + Label) | 519 | 270 | 236 | 56 |
| Buboy status chip (NinePatchRect part_chip_white + Label) | 1186 | 270 | 286 | 51 |
| Hand cards (HBox, 28px gap, each 170x118 Button) | 501 | 762 | 990 | 177 |

## Pogs vs Buboy, Aim and Power phase  (`pogs_vs_buboy/`)

### Images

| File | x | y | w | h | Notes |
|---|---|---|---|---|---|
| `step_rps_done.png` | 773 | 169 | 363 | 75 | Step tracker: Rock-Paper-Scissors, done. |
| `step_slam_now.png` | 1189 | 169 | 151 | 75 | Step tracker: Slam, current. |
| `label_aim.png` | 614 | 748 | 114 | 78 | Meter label. |
| `needle.png` | 915 | 741 | 30 | 69 | Meter needle. Slides along the meter; its center is the value. |
| `label_power.png` | 564 | 844 | 164 | 77 | Meter label. |
| `btn_lock_aim_normal.png` | 835 | 931 | 412 | 111 | Lock Aim button, normal. |
| `btn_lock_aim_hover.png` | 835 | 931 | 412 | 111 | Lock Aim, hover AND focus. |
| `btn_lock_aim_pressed.png` | 835 | 931 | 412 | 111 | Lock Aim, pressed. |
| `meter_track.png` | - | - | 60 | 39 | NinePatchRect / StyleBoxTexture for both meters. Margins 6. |
| `zone_aim.png` | - | - | 60 | 39 | Green target zone inside the Aim meter. NinePatchRect, margins 6. |
| `zone_power.png` | - | - | 60 | 39 | Gold sweet spot inside the Power meter. NinePatchRect, margins 6. |
| `btn_slam_normal.png` | - | - | 412 | 111 | Slam! button (replaces Lock Aim during the Power step), normal. Same position as Lock Aim. |
| `btn_slam_hover.png` | - | - | 412 | 111 | Slam!, hover AND focus. |
| `btn_slam_pressed.png` | - | - | 412 | 111 | Slam!, pressed. |

### Text (live Labels, not images)

| Label | Text | x | y | w | h | Font | Size | Color |
|---|---|---|---|---|---|---|---|---|
| You score | 0 | 399 | 278 | 27 | 57 | Jersey 10 Regular | 72px | `#2b1d14` |
| You: pogs won label | pogs won | 177 | 369 | 270 | 28 | Pixelify Kanto SemiBold | 24px | `#5a6a90` |
| You tip | Win a round to start your stack | 195 | 884 | 234 | 58 | Pixelify Kanto SemiBold | 22px | `#5a6a90` |
| Buboy score | 0 | 1773 | 278 | 27 | 57 | Jersey 10 Regular | 72px | `#2b1d14` |
| Buboy: pogs won label | pogs won | 1551 | 369 | 270 | 28 | Pixelify Kanto SemiBold | 24px | `#5a6a90` |
| Buboy tip | Don't let Buboy fill this up | 1569 | 884 | 234 | 58 | Pixelify Kanto SemiBold | 22px | `#5a6a90` |
| Stack chip text | 6 face-down | 586 | 284 | 146 | 28 | Pixelify Kanto Bold | 24px | `#2b1d14` |
| Instruction | Space / E / click para i-lock ang AIM! | 678 | 696 | 636 | 44 | Pixelify Kanto Bold | 36px | `#2b1d14` |
| Aim hint | lock the cursor in the green zone | 744 | 810 | 705 | 27 | Pixelify Kanto SemiBold | 22px | `#5a6a90` |
| Power hint | stop the needle inside the gold sweet spot | 744 | 906 | 705 | 27 | Pixelify Kanto SemiBold | 22px | `#5a6a90` |

### Controls (rects)

| Control | x | y | w | h |
|---|---|---|---|---|
| Step tracker (HBox, 10px gap, dashed connector 22px) | 51 | 174 | 1818 | 58 |
| You won-pog grid (3 columns, 10px gap, 15 slots) using pog_slot_won.png | 198 | 414 | 228 | 390 |
| Buboy won-pog grid (3 columns, 10px gap, 15 slots) using pog_slot_won.png | 1572 | 414 | 228 | 390 |
| 3D table SubViewportContainer  | 501 | 252 | 990 | 420 |
| Stack chip (NinePatchRect part_chip_gold + icon + Label) | 519 | 270 | 236 | 56 |
| Aim meter (NinePatchRect meter_track, margins 3) | 744 | 762 | 705 | 39 |
| Aim green zone (NinePatchRect zone_aim) | 1054 | 766 | 140 | 30 |
| Power meter (NinePatchRect meter_track, 45% opacity until aim is locked) | 744 | 858 | 705 | 39 |

## Behaviour notes

- **Back** uses the three shared textures on every screen. Esc also triggers Back. The Pog Album's "Close" is now "Back" so every screen matches.
- **Focus**: buttons use their hover texture as the focus texture. Don't use Godot's default focus rectangle anywhere (empty StyleBox for "focus"). Settings also moves `focus_highlight.png` behind the focused row. Pause also moves `focus_cursor_pog.png` to the focused button.
- **Pause**: VBox of Resume, Settings, Controls, Quit. Resume has focus when the menu opens. "Controls" opens How to Play. The reference shows Resume in its focus state on purpose.
- **Settings**: ON/OFF text follows each checkbox (ON `#2b3a67`, OFF `#a0957c`). Slider values update live. Resolution works as described above.
- **Pog Album**: 3 x 2 slots per page, 5 pages, 30 pogs. Collected slot = `slot_frame` + `pog_sticker_backing` + the pog's own texture at 128x128 + number, name, rarity chip. Locked slot = `slot_frame` + `pog_locked` + number + "???" + `icon_lock`. Prev disabled on page 1, Next disabled on page 5. In the counter, the number is 39px `#2b1d14` and "/30" is 27px `#7a5634`.
- **Bag**: peso amount uses the coin icon, never the ₱ character. With items, show each item icon centered in a slot and hide the hint.
- **Map**: pins are placed from game-world positions mapped into the "Map area" rect. `pin_you` follows the player; keep `tag_you` 75 px under it.
- **Credits**: text is live, so it's easy to edit. If the credits grow, put the column in a ScrollContainer, keeping the title and Back button outside it.
- **Pogs vs Buboy**: one scene, two phases.
  - Step tracker swaps textures per phase: Bet now → RPS now → Slam now (done steps use the `_done` texture).
  - Rock-Paper-Scissors: three hand cards (Button with `hand_card_*` styleboxes, icon, name, hint, keycap). Keys 1/2/3 or click. The focused card uses the hover box, lifts 9 px, and its name turns white with a 3 px ink outline and its hint turns `#e2fffb`. The Buboy status chip shows "Buboy is picking" with animated dots, then the result.
  - Aim and Power: the needle moves left/right. Space / E / click locks Aim. Then the Power row goes from 45% to 100% opacity, the Aim row drops to 45%, and Lock Aim is replaced by Slam!. The second press slams.
  - Score cards: won pogs fill the dashed slots left to right, top to bottom.

## The 3D pog stack (zoomed in)  (`pogs_vs_buboy/3d/`)

The reference shows the camera much closer, with the stack as the clear focus. How to get that look in the existing 3D scene:

- **Pixel look:** SubViewportContainer at the "3D table" rect above, **stretch = on, stretch_shrink = 3**, texture filter Nearest. The 3D renders at 330x140 and is scaled up 3x, which matches the pixel art around it (and is cheaper to render).
- **Camera:** Camera3D, FOV **30**, pitched about **-38°**, looking at the stack center. Move it in until the stack is about **28% of the view's width**. Keep the stack a bit below the vertical center, as in the reference.
- **Pogs:** for each pog, a CylinderMesh with height = 0.18 x radius (thicker than real, so the stack reads), cream side `#ecdcb8`, plus a thin colored band at the bottom of each pog's side (a second CylinderMesh, radius x 1.01, 25% of the height) in orange, teal, gold, red, purple and blue. Put the top face as a PlaneMesh disc just above the cylinder with **pog_back.png** (alpha scissor, Nearest). Stack them with a small random X/Z offset (up to 4% of the radius) and a random Y rotation.
- **Ink outline:** for the outlined look, give each pog material a next_pass: unshaded, cull front, color `#2b1d14`, vertices grown by about 3% of the radius.
- **Light:** warm DirectionalLight3D (`#ffe2b8`, energy about 1.3) from the upper left with shadows on, plus a SpotLight3D straight above the stack (`#ffd59a`, angle 35°) for the warm pool of light. Keep ambient low so the table edges fall off darker.
- **Chalk ring:** a Decal on the table under the stack with **chalk_ring.png**, about 2.8x the pog diameter.
- **Slammer (Aim phase):** a TorusMesh in gold `#f6c445` with the same ink outline, hovering above the stack, with a small dark blob Decal under it as its shadow. It follows the aim needle.
- **Slam moment (optional):** tween the FOV from 30 to 24 when Slam! is pressed, then a short camera shake on impact. Skip the shake when the Screen shake setting is off.
