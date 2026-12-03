# Asset index

All art and audio is generated in code (the only third-party file is the Jersey 10 font, SIL OFL).
The activity screens below are **view-only**: they show what you give them and emit signals. No game rules live in them.

To look at a gallery, open its scene in Godot and press **F6**.

| Area | API note | Screen to plug into | Gallery |
|---|---|---|---|
| Sari-Sari Store | [assets/store.md](assets/store.md) | `scenes/store/store_view.tscn` | `scenes/assets/store_gallery.tscn` |
| Bunot-Bunot | [assets/bunot.md](assets/bunot.md) | `scenes/bunot/bunot_view.tscn` | `scenes/assets/bunot_gallery.tscn` |
| Patintero | [assets/patintero.md](assets/patintero.md) | `scenes/patintero/patintero_view.tscn` | `scenes/assets/patintero_gallery.tscn` |
| Sound and music | [assets/audio.md](assets/audio.md) | `SoundBank.play_sfx(&"id", self)` | `scenes/assets/audio_gallery.tscn` |
| UI kit and transitions | [assets/ui-kit.md](assets/ui-kit.md) | `scripts/ui/kit/` | `scenes/assets/ui_kit_gallery.tscn`, `scenes/assets/transition_gallery.tscn` |
| Title screen | [assets/ui-kit.md](assets/ui-kit.md) | `scenes/title/title.tscn` | open the scene itself |
| Intro and ending | [assets/ui-kit.md](assets/ui-kit.md) | `scenes/story/story_scene.tscn` | `scenes/assets/story_gallery.tscn` |

## Not wired yet

- **Sounds:** the new screens play nothing on their own. Connect their signals (or `sfx(id)` on the kit, title, story and transitions) to `SoundBank`.
- **Title screen:** it is not the main scene yet (`project.godot` still starts at the hub).
- **Custom cursor:** `KitCursor.install()` is not called anywhere.
- **Store, Bunot-Bunot and Patintero:** the backend, and opening these screens from the hub spots.
- **Story scenes:** generating the art takes about a second, so show them under a transition.
