# Asset index

All art and audio is generated in code (the only third-party files are the Jersey 10, Bungee and Pixelify Sans fonts, all SIL OFL).
The activity screens below are **view-only**: they show what you give them and emit signals. No game rules live in them.

To look at a gallery, open its scene in Godot and press **F6**.

| Area | API note | Screen to plug into | Gallery |
|---|---|---|---|
| Sari-Sari Store | [assets/store.md](assets/store.md) | `scenes/store/store_view.tscn` | `scenes/assets/store_gallery.tscn` |
| Bunot-Bunot | [assets/bunot.md](assets/bunot.md) | `scenes/bunot/bunot_view.tscn` | `scenes/assets/bunot_gallery.tscn` |
| Patintero | [assets/patintero.md](assets/patintero.md) | `scenes/patintero/patintero_view.tscn` | `scenes/assets/patintero_gallery.tscn` |
| Sound and music | [assets/audio.md](assets/audio.md) | `SoundBank.play_sfx(&"id", self)` | `scenes/assets/audio_gallery.tscn` |
| UI kit and transitions | [assets/ui-kit.md](assets/ui-kit.md) | `scripts/ui/kit/` | `scenes/assets/ui_kit_gallery.tscn`, `scenes/assets/transition_gallery.tscn` |
| Button & UI icons | [assets/ui-kit.md](assets/ui-kit.md) | `scripts/ui/pixel_icons.gd` | `scenes/assets/icon_gallery.tscn` |
| Title screen | [assets/ui-kit.md](assets/ui-kit.md) | `scenes/title/title.tscn` | open the scene itself |
| Intro and ending | [assets/ui-kit.md](assets/ui-kit.md) | `scenes/story/story_scene.tscn` | `scenes/assets/story_gallery.tscn` |
| Characters & shading | [assets/characters.md](assets/characters.md) | `scripts/art/pixel_shade.gd`, `pixel_sprites.gd` | `scenes/assets/character_gallery.tscn` |

## Next art pass

[prompts/pixel-art-upgrade.md](prompts/pixel-art-upgrade.md): better shading everywhere and a unique design for every character.

[prompts/polish-audio-motion-ui.md](prompts/polish-audio-motion-ui.md): better sound effects and music, shadows, clouds, natural walking and the main UI.

## Wired into the game

The game starts at `scenes/flow/title_flow.tscn` (title, then the intro, then the hub). Transitions, music and sounds are
connected for the title, intro, hub, pause menu, Pogs and album. Use `scripts/flow/screen_flow.gd` for a new transition.

## Not wired yet

- **Store, Bunot-Bunot and Patintero:** the backend, opening these screens from the hub spots, and their sounds
  (connect their signals to `SoundBank` with the ids in each API note).
- **Continue:** disabled on the title screen until a save system exists.
- **Ending scene:** nothing plays it when the album reaches 30/30.
- **Custom cursor:** `KitCursor.install()` is not called anywhere.
- **Story scenes:** generating the art takes about a second, so show them under a transition.
