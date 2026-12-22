# Asset index

All art and audio is generated in code (the only third-party files are the Jersey 10, Bungee and Pixelify Sans fonts, all SIL OFL).
The activity views below only draw what they are given and emit signals. No game rules live in them.

| Area | API note | Screen to plug into |
|---|---|---|
| Sari-Sari Store | [assets/store.md](assets/store.md) | `scenes/store/store_view.tscn` |
| Bunot-Bunot | [assets/bunot.md](assets/bunot.md) | `scenes/bunot/bunot_view.tscn` |
| Patintero | [assets/patintero.md](assets/patintero.md) | `scenes/patintero/patintero_view.tscn` |
| Sound and music | [assets/audio.md](assets/audio.md) | `SoundBank.play_sfx(&"id", self)` |
| UI kit and transitions | [assets/ui-kit.md](assets/ui-kit.md) | `scripts/ui/kit/` |
| Button & UI icons | [assets/ui-kit.md](assets/ui-kit.md) | `scripts/ui/pixel_icons.gd` |
| Title screen | [assets/ui-kit.md](assets/ui-kit.md) | `scenes/title/title.tscn` |
| Intro and ending | [assets/ui-kit.md](assets/ui-kit.md) | `scenes/story/story_scene.tscn` |
| Characters & shading | [assets/characters.md](assets/characters.md) | `scripts/art/pixel_shade.gd`, `pixel_sprites.gd` |

## How the screens connect

The game starts at `scenes/boot.tscn`, then `scenes/flow/title_flow.tscn` (title and intro), then the street in `scenes/hub/hub.tscn`.
The hub opens each activity as an overlay and passes it the shared `KantoGameState`. Each activity has a controller (`*_screen.gd`) that
calls the C++ session, and a view (`*_view.gd`) that only draws. Transitions go through `scripts/flow/screen_flow.gd`.
