# Characters & Shading (`PixelShade` + `PixelSprites`)

All character sprites use `PixelShade` hue-shifted 5-step color ramps, top-left lighting, colored selective outlines (`PixelShade.sel_out`), and orphan pixel cleanup (`PixelShade.cleanup`).

## Roster (`PixelSprites.preset_look`)

| id | Role | Silhouette & Signature Details |
|---|---|---|
| `player` | Protagonist | Tousled hair, bright orange open tee with pog print, rolled shorts, backpack |
| `buboy` | Pogs newbie (1–3) | Shortest (`-3` px), backward cap, missing-tooth grin, oversized yellow jersey, untied shoe |
| `tisoy` | Pogs steady (2–5) | Stocky build, neat side part, green tucked polo, glasses, slammer on a string, tsinelas |
| `ineng` | Pogs sharp (3–5) | Tall & lean (`+2` px), high ponytail with red tie, red sleeveless top, chin scar, arms crossed |
| `tambay` | Bench local | Slouched adult, bald/buzzed, sando + shoulder towel, stubble, tsinelas |
| `lola` | Grandmother | Short hunched elder, gray bun, floral daster, glasses, hand fan |
| `tito` | Neighbor uncle | Heavy-set adult, slicked hair, mustache, unbuttoned barong over sando, coffee mug |
| `vendor` | Street vendor | Headscarf, apron, ice candy prop |
| `customer_0..3` | Store pila | School uniform + backpack, market bag + dress, hoodie + headphones, lolo + salakot |
| `jogger`, `kite_kid` | Ambient locals | Spiky crew + headphones; twin buns + kite |

## `CharacterLook` Fields (all have defaults)

- `build`: `0` average, `1` lean, `2` stocky, `3` heavy-set
- `height_offset`: `-3..+3` px
- `posture`: `0` upright, `1` slouched, `2` hunched
- `face_style`: `0` smile, `1` smirk, `2` tooth_grin, `3` calm, `4` glasses, `5` stubble, `6` mustache, `7` scar_smirk
- `outfit_style`: `0` open_polo, `1` jersey, `2` polo, `3` sleeveless, `4` sando, `5` daster, `6` barong, `7` hoodie, `8` uniform, `9` apron
- `bottom_style`: `0` shorts, `1` pants, `2` skirt, `3` rolled_shorts
- `shoe_style`: `0` sneakers, `1` tsinelas, `2` untied, `3` bare
- `accessory`: `&""`, `&"backpack"`, `&"backward_cap"`, `&"slammer_necklace"`, `&"hair_tie"`, `&"towel"`, `&"fan"`, `&"mug"`, `&"salakot"`, `&"headphones"`, `&"market_bag"`, `&"ice_candy"`, `&"kite"`
- `festive`: Christmas-break dressing drawn on top of the accessory: `&""`, `&"santa"` (hat), `&"reindeer"` (antler headband), `&"scarf"`, `&"sampaguita"` (flower garland), `&"tinsel"`, `&"apron"` (mom's festive apron). Every preset has one; the silhouettes stay distinct.
- `idle_quirk`: `0` breathe, `1` bounce, `2` arms_crossed, `3` lean_back, `4` kick

## How to Add a New Character in 3 Steps

1. Add a `match` branch in `PixelSprites.preset_look(id)` returning a `CharacterLook` with distinct `hair_style`, `outfit_style`, and `accessory`.
2. Add `id` to `IDS` in `game/scripts/assets/character_gallery.gd` and verify it in `character_gallery.tscn` (1x, 4x, night, and Silhouette Test).
3. Spawn it in your scene via `PixelSprites.character_frames(PixelSprites.preset_look(&"your_id"))`.

## Christmas street people (`XmasCarolers`, `game/scripts/hub/xmas_carolers.gd`)

Decoration only (no collision, nothing to talk to). Shown by the clock through the group `xmas_street`:

| Who | When | Where |
|---|---|---|
| 3 carolers (santa hats, reindeer band), one shakes a tin-can tambourine, music notes float up | 17:45 to 20:30 | right of the store |
| Neighbor on a ladder hanging lights | 14:30 to 18:00 | left of the store |
| Kid with a sparkler | 19:30 to 22:30 | in front of the waiting shed |

Sounds (all synthesized in `SfxWorld`, quiet, louder when the player is near the carolers): `xmas_caroling` (humming "la" and "oh", an original tune, no words), `xmas_tambourine`, `xmas_sparkler`.
