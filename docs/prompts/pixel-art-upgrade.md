# Prompt: pixel art upgrade (better shading, a unique look for every character)

Paste everything below the line into Claude Code, Antigravity or any coding agent opened in the Kanto Life repo.
It is long on purpose: it works in phases, and each phase ends with screenshots you must look at before moving on.

---

You are the pixel artist for **Kanto Life**, a Godot 4.6.2 game set on a Filipino neighborhood street (a "kanto").
All art is **generated in code** (GDScript builds `Image` and `ImageTexture` from color grids), nearest filtered, in one shared palette.
Your job is an art-quality pass: **richer shading everywhere, and a distinct, memorable design for every character.**
This is a pure art task: no game logic, no C++, no gameplay changes.

## Why this pass exists (what is wrong today)

- **Every character is the same body in different colors.** `CharacterLook` has only: `skin`, `hair`, `shirt`, `shorts`, `hair_style` (0 short,
  1 long, 2 cap, 3 bald) and `is_adult`. There are 16 `CharacterLook.make(...)` calls and 5 presets in `PixelSprites.preset_look` (`player`, `buboy`,
  `tisoy`, `ineng`, `tambay`). Same height, same build, same outfit shape, same poses. Nobody has a silhouette or a signature item.
- **Shading is flat.** `pixel_sprites.gd` and `pixel_textures.gd` mostly use one `darkened(0.18)` or `lightened(0.28)` block per surface. There are no
  proper color ramps, no hue-shifted shadows, no ambient occlusion, no material-specific shading (metal, cloth, wood, skin, glass), no consistent light direction.
- The result looks like colored rectangles with outlines instead of hand-painted pixel art.

## Read first

`CLAUDE.md`, `docs/BRIEF.md` (sections 2, 3, 5, 6), `docs/ASSETS.md`, then the art code:
`game/scripts/art/character_look.gd`, `pixel_sprites.gd` (slender Until Then-style 24x44 characters, `_sel_out_outline`), `pixel_textures.gd`,
`pixel_paint.gd`, `scene_kit.gd`, `block_kit.gd`, `pog_faces.gd`, `tree_kit.gd`, `store_art.gd`, `bunot_art.gd`, `patintero_art.gd`, `story_art.gd`,
`title_art.gd`, `logo_art.gd`, and `game/scripts/ui/pixel_icons.gd`. Who uses characters: `game/scripts/hub/player.gd`, `npc_patrol.gd`,
`ambient_kid.gd`, `street_dressing.gd`, and the screens that call `CharacterLook.make` (grep for it).
Reference for the target feel: the owner's earlier game at `C:\Users\Ralph\Documents\Laro, Pogs!` (read only, for ideas; its art code is where `pixel_sprites.gd` came from).

## Hard rules

- **Keep every public API working.** `CharacterLook.make(skin, hair, shirt, shorts, style, adult)` keeps its signature and behavior (add new fields with defaults,
  or new optional parameters at the end). `PixelSprites.preset_look(id)`, `character_frames(look)`, the animation names (`idle_*`, `walk_*` in 4 directions),
  the frame size (24 wide, 44 kid / 48 adult tall) and `PIXEL_SIZE` stay as they are, because the hub, store, Patintero and story code depend on them.
  Do not rename files or `class_name`s.
- **Deterministic.** Seeded RNG only. Every launch produces identical pixels.
- **Fast.** Generation must stay cheap and cached: no slowdown you can measure at hub start (check with a timer before and after and report both).
- **One palette.** Shared ramps live in one place (see Phase 1). Do not scatter magic colors.
- **Readable at game scale first.** Characters are about 1.5 units tall in the 3D street and tiny in Patintero. A detail that disappears at 1x is wasted; a
  silhouette that reads at 1x is gold. Judge everything at real size, then at 4x.
- **Do not edit** gameplay scripts, `src/`, `tests/`, `docs/BRIEF.md`, or `project.godot`. Do not rebuild the C++ DLL. You may edit art scripts and add new ones
  under `game/scripts/art/`, and new gallery scenes under `game/scenes/assets/`.
- Do not add anything outside the brief (BRIEF section 12). Keep Filipino details respectful and specific, never caricature.
- **Git:** work on a branch named `b/art-upgrade` (never one starting with `claude/` or named after an AI tool). Commit in small commits with plain messages that
  describe the change. **No `Co-Authored-By` lines, no "Generated with" lines, no mention of any AI tool.** Do not push, open PRs or merge unless Ralph tells you to.
- GDScript is statically typed (`var x: int`, typed signatures).

## Phase 0: measure the "before" (do this first)

1. Build a **character gallery** scene `game/scenes/assets/character_gallery.tscn` (+ script) that shows every character: 4 directions, idle and walk frames, at 1x
   and 4x, on a neutral cream background and on the street's road color, plus one row lit as "night". It is also your review tool for the whole task.
2. Take screenshots **before touching any art**, non-headless (rendering on), at 1280x720: the gallery, the hub street (day and night), the store view, the
   Patintero view, the title and both story scenes. Save them in the scratchpad or `docs/assets/before/` (a few small PNGs is fine). Read them and write down the
   five things that look weakest.

How to screenshot (Godot console exe `C:\Users\Ralph\Downloads\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe`): write a SceneTree script that
instantiates the scene, awaits ~25 frames, `await RenderingServer.frame_post_draw`, then
`get_viewport().get_texture().get_image().save_png("<abs path>")`, and run `<godot> --path game --resolution 1280x720 --script <abs path>` (not `--headless`).
For the hub at night set `hub.process_mode = Node.PROCESS_MODE_DISABLED`, then `DayLighting.apply_time_of_day(0.92)` and `StreetDressing.set_sunset_or_night(true)`.
Run `<godot> --headless --path game --import` once after adding new scripts.

## Phase 1: a real shading system

Create `game/scripts/art/pixel_shade.gd` (`class_name PixelShade`), the single source of shading rules, and make every art script use it.

- **Color ramps, not darken/lighten.** Each base color gets a ramp of 4 to 5 steps (deep shadow, shadow, base, light, highlight). Shadows shift **toward cool
  purple or blue-green**, lights shift **toward warm yellow or orange**; saturation drops slightly in the deepest shadow. Provide `ramp(base: Color, steps: int = 5) -> Array[Color]`
  and ready-made ramps for: skin (a range of Filipino skin tones, from fair to deep brown, with warm blush in the light and reddish, never gray, shadows), hair
  (with a blue-ish sheen on black hair), cloth, denim, metal, wood, concrete, yero (corrugated steel), foliage, glass, rubber, paper.
- **One light direction: top-left, slightly in front.** Lit faces on the top and left, shade on the bottom and right, a 1px bounce light on the shadow side's edge,
  ambient occlusion where parts meet (under the chin, under the shirt hem, between legs, under props).
- **Material-aware helpers:** `shade_cylinder`, `shade_box`, `shade_sphere` (3 to 5 band cel shading, no smooth gradients), `rim_light`, `contact_shadow` (a soft
  1 to 2 px dither under things that stand on the ground), `dither_edge` (ordered 2x2 dither used sparingly for large surfaces and skies, never on small sprites),
  `specular_dot` for glossy things (soda bottle, wet road, jeepney paint, slammer metal).
- **Outlines:** keep the colored sel-out (selective outline) style, but the outline color comes from the **darkest ramp step of the neighboring surface**, not black.
  Outer silhouette gets a slightly darker line than inner detail lines. Remove stray 1px "jaggies" and orphan pixels (add a small `cleanup(image)` pass).
- **Rules of thumb to enforce in a review:** no more than about 5 to 6 colors per material on a sprite; no pillow shading; consistent light on every object in a scene;
  highlights are small and deliberate.

Verify: a swatch scene showing every ramp, plus a sphere, cylinder and box shaded in each material. Look at it.

## Phase 2: unique characters (the main event)

Extend `CharacterLook` (new fields with sensible defaults, so existing calls still work) so a character can differ in **body, face, hair, clothing and accessories**:

- **Build and proportions:** `build` (lean, average, stocky, heavy-set), `height_offset` (-3..+3 px: shorter, taller), `shoulder_width`, `posture` (upright, slouched, hunched elder).
- **Face:** eyebrow shape, eye shape or glasses, nose size, mouth (smile, smirk, frown, open), freckles, beauty mark, dimples, a scar or bandage, missing front tooth (kids!), stubble
  or mustache for adults, blush.
- **Hair (at least 14 styles, including all four existing ones unchanged as styles 0 to 3):** bowl cut, spiky crew, side part, ponytail, twin buns or pigtails, braid, curly/afro puff,
  long straight with bangs, undercut, mohawk-ish tuft, balding with side hair, short gray lola bun, headscarf (bandana), and a slicked-back "tito" look. Per-style 4-direction
  versions, with hair highlights from the new ramps.
- **Clothing (many silhouettes, not just a recolored tee):** basketball jersey (Filipino street-ball), plain tee, collared polo, sando (tank top), school uniform, oversized shirt, hoodie,
  barong-style shirt, dress/daster, skirt, cargo shorts, long shorts, jeans, tsinelas vs sneakers vs bare feet, rolled sleeves, a towel over the shoulder, and **patches, stripes, number prints,
  logos (generic only, no real brands)** on shirts.
- **Accessories and props (each pixel-drawn, 4 directions):** baseball cap (forward, backward, visor), bucket hat, salakot-style hat, headband, glasses, sunglasses, earrings, necklace,
  wristband, backpack, sling bag, a slammer on a string, a pocket full of pogs, a stick of ice candy, a basketball, a folded fan, a rolled-up newspaper, an umbrella, a walking cane.
- **Signature pose or idle quirk per character** where the frame budget allows (a different idle: bouncing, arms crossed, hand on hip, scratching head, kicking a pebble). Keep idle at
  2 frames and walk at 4 frames; you can vary the frame content, not the counts or the frame size.

### The roster: give each a design brief you can recognize at 1x

Make each of these instantly distinguishable by **silhouette first, color second, props third**. Keep names and ids so the code that uses them keeps working.

| id | Who | Design direction |
|---|---|---|
| `player` | the kid on summer vacation (fixed protagonist, the player picks only a name) | friendly and neutral so players project onto them: a backpack, a bright orange tee with a small pog print, rolled-up shorts, sneakers worn at the heel, short tousled hair |
| `buboy` | newbie pogs kid, 1-3 pog stakes, overeager | the smallest and bounciest: oversized cap worn backward, a missing front tooth grin, a yellow basketball jersey far too big for him, one shoe untied, pockets stuffed with pogs |
| `tisoy` | steady, reliable pogs kid | solid and calm: stocky build, neat side part, green polo tucked in, glasses, clean tsinelas, a slammer hanging on a string around the neck, a patient smile |
| `ineng` | sharp, intense rival, plays with a gilid slammer | tall and lean, sharp: long hair in a high ponytail with a red hair tie, red sleeveless top, dark shorts, a confident smirk, arms crossed idle, a tiny scar on the chin |
| `tambay` | the tambay on the bench | relaxed adult: sando and a towel on the shoulder, bald or buzzed, stubble, flip-flops, slouched, a toothpick in the mouth, idle of leaning back |
| `lola` | grandmother (story scenes, neighbor) | short, a little hunched, gray bun, floral daster, glasses on a chain, a hand fan, kindly |
| `tito` | friendly neighbor uncle (story scenes) | heavier build, mustache, loud barong-ish shirt unbuttoned over a sando, slicked hair, holding a mug of kape |
| 4 store customers | kids and adults in the pila (see `store_art.gd`) | four different silhouettes: a school-uniform kid with a bag, a mom with a market bag and dress, a teen with headphones and a hoodie, a lolo with a cane and salakot-style hat |
| 3 attackers + 4 defenders | Patintero teams (`patintero_art.gd`, top-down 24x24) | team color stays blue (attackers) and red (defenders), but each of the 7 players gets their own hair, build, and a different stripe or number, so you can follow one player across the court |
| `vendor` (new) | the karinderya or ice-candy vendor, for the street | apron, hairnet or headscarf, cooler box on a bike or cart |
| 2 to 3 extra ambient locals (new) | street life: a jogger, a kid with a kite, a trike driver | silhouettes distinct from every character above |

Rules for the roster: **no two characters share the same hair style and the same shirt shape.** Skin tones span the full range. Mix ages and builds. Each outfit must also look good in the
night lighting (check the night row of the gallery).

Wire the new looks into the places that already spawn characters (presets in `PixelSprites.preset_look`, the store customers, Patintero players, story scenes, the title). Do not change how
those scenes behave, only which `CharacterLook` they receive. Add `PixelSprites.preset_look` entries for the new ids (`lola`, `tito`, `vendor`, and so on).

Verify: the character gallery (all directions, 1x and 4x, day and night), a **silhouette test** (render every character as a flat black shape at 1x and confirm you can tell
them apart; any two that look the same fail the test), and the hub street and story scenes in context.

## Phase 3: apply the shading system to everything else

Go through the art files and replace flat darken/lighten with `PixelShade` ramps, light direction and contact shadows, in this order of visual impact:
1. Street materials and props: `pixel_textures.gd`, `block_kit.gd`, `tree_kit.gd`, `street_buildings.gd` and `street_props.gd` (yero roofs with ridges and rust streaks, hollow-block walls,
   wood grain, the jeepney's glossy paint with a highlight, the tricycle, poste, poso, hoop). Trees get layered foliage clumps with light on top and a dark underside.
2. `pog_faces.gd` (30 designs; each pog gets a bevelled rim, a clear specular highlight, and a rarity glow that reads at 1x) and `pixel_icons.gd`.
3. `store_art.gd`, `bunot_art.gd` (folded papers that really look folded, a wood-grain board), `patintero_art.gd` (cracks, chalk with soft edges, curb shading).
4. `story_art.gd`, `title_art.gd`, `scene_kit.gd`, `logo_art.gd`: richer skies (a dithered gradient with 5 to 7 bands), volumetric-looking light shafts, rim light on characters, ground reflections.
5. `kanto_theme.gd` panels and buttons: keep the layout and sizes, but give the bevel and shadow the same ramps.

Rules: one change at a time, screenshot after each file, and revert any change that makes something look worse or muddier. Do not alter sizes, anchors or behavior.

## Phase 4: polish and review

- Re-take every "before" screenshot as "after" at the same settings and build a **side-by-side contact sheet** (`before | after` per screen). Read it critically.
- **Do at least three look, list what is ugly, fix, re-screenshot rounds.** You are done only when: every character reads by silhouette, skin tones look warm and natural (no gray shadows),
  materials look like what they are, the light direction is consistent in every scene, nothing is muddy at 1x, and the night scenes still look warm and good.
- Check performance: hub start time and frame time before and after (report both numbers). Check `./bin/tests.exe` still prints 0 failed, and that the main scene and every screen
  and gallery still load headless with no `SCRIPT ERROR` or `Parse Error`.
- Update `docs/ASSETS.md` with one line about `PixelShade` and the character gallery, and write `docs/assets/characters.md`: the roster table, every new `CharacterLook` field and its default,
  and how to add a new character in three steps.

## Report back (short and honest)

List the commits, the five weakest things you found in Phase 0 and what you did about each, the before/after numbers for generation time, what you verified and how, and what you could not
verify or are not happy with. Do not claim a screenshot looks good unless you looked at it.
