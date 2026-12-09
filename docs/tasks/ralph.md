# Ralph: everything you see and hear

**Tools:** Claude Code, Antigravity. **Branches:** `ralph/<topic>`. **Also:** you review and merge everyone's pull requests.

## In one paragraph

You own the look and the feel: all UI, the title screen and menus, every sound and the music, the Pogs activity, and the street.
In Round 1 you also unblock everybody else: you build the plug-in that lets any activity open from the street, and the small helper
that rolls pogs by rarity. After that you polish, and you connect sounds and menus to the activities your teammates finish.

## What is already done

- Street, characters, day and night, shadows, clouds, walking and footsteps.
- HUD with buttons, map and bag overlays, pause menu with settings, title screen, intro story, transitions.
- Pogs: C++ rules, the 3D stack and slam animation, the album screen. Sound effects and music.
- Art and screens for the store, Bunot-Bunot and Patintero (view only, waiting for their rules).

## Round 1 (do these first; other people wait on 1 and 2)

### 1. The activity plug-in in the hub  (unblocks Yesha, Alyanna, Kevin)
- **What:** make `game/scripts/hub/hub.gd` open activities from a small table, so adding one is one new entry. Today it only knows Pogs.
- **How it should work:** a constant like `ACTIVITIES` maps a spot id (`shed`, `court`, `store`) to `{scene, splash_text}`. When the player presses E at that spot
  the hub plays the existing transition, opens the scene as an overlay, calls `set_game_state(gs)`, and closes it when the scene emits `closed`.
  Pogs becomes the first entry (it already works, keep it working). `court` and `store` entries can point at their screen scenes
  (`res://scenes/patintero/patintero_view.tscn`, `res://scenes/store/store_view.tscn`) until the real controllers exist.
- **At the store spot** show a small two-choice menu first: **Shop** and **Bunot-Bunot** (the Bunot-Bunot board hangs on the store window).
- **Done when:** pressing E at each of the four spots opens the right screen, Esc closes it, the player can walk afterwards, and a short note in
  `docs/TEAM.md` ("plug-in" section) shows the exact lines to add a new entry.

### 2. The pog loot helper  (unblocks Yesha and Kevin)
- **What:** a small C++ file `src/rules/pogs_loot.h` (header only is fine) next to `pogs_catalogue.h`.
- **Functions** (all take `std::mt19937& rng`, same as the Pogs rules):
  - `int roll_design(PogRarity rarity, std::mt19937& rng)` returns a random design id of that rarity.
  - `void roll_blind_pack(std::mt19937& rng, int out[3])` fills 3 design ids; odds about 70% common, 20% uncommon, 9% rare, 1% legendary.
- **Done when:** tests in `tests/tests.cpp` check that ids always have the asked rarity, a blind pack always has 3 valid ids, and a fixed seed gives the same result twice.

### 3. The readability pass
Small fixes that make everything easier to read and nicer to hear:
- [x] **Fonts:** keep Jersey 10 for the logo, big headings and banners; use a clear reading font (for example Atkinson Hyperlegible) for sentences, captions, tooltips and small labels. Nothing under 20 px.
- [ ] **Text:** every line the player reads is natural English (NPC lines, intro and ending, buttons, messages). Keep the names Kanto, Sari-Sari Store, Bunot-Bunot, Patintero and Pogs. Put NPC lines and story captions in one data file so Taglish can come back later.
- [ ] **Walking sounds:** better footsteps for road, sidewalk and grass (real CC0 recordings if you find good ones, with their licenses written down, otherwise a better synth).
- [ ] **Button icons:** a new 16x16 icon set drawn in code, an icon gallery scene, and the right icon on every button.
- [ ] **Credits panel:** group name "RCB Collectibles", a heartfelt "Core, Art, and Sound" line, Engine "Godot 4, GDExtension", slightly larger text, and a Fonts row that lists only fonts that ship in the repo.

## Round 2

### 4. Pogs polish
- [ ] Target ring over the stack while aiming, so the player sees where the slammer will land.
- [ ] Different slammer looks for bigat and gilid.
- [ ] Won pogs fly to the winner's tray after landing. Skip-ahead with Space or E while an animation plays.
- [x] Delete the unused file `tests/test_b_pogs.cpp` (its checks already live in `tests/tests.cpp`).

### 5. Sounds for the other activities
When each activity's controller is merged, connect its screen's sound hook (`sound_cue` in Bunot-Bunot, signals elsewhere) to `SoundBank.play_sfx`.
The sound ids are listed in `docs/assets/store.md`, `bunot.md` and `patintero.md`. Then listen to all of them in `res://scenes/assets/audio_gallery.tscn` and fix what sounds wrong.

### 6. Main menu: Continue and saving
After Yesha's saving works (tasks/yesha.md, task 6): enable **Continue** on the title screen when a save file exists, autosave when the player sleeps and when
an activity closes, and make **Start** begin a fresh game (and ask before overwriting an old save).

### 7. The ending
When the album reaches 30 out of 30, play the ending story scene (`res://scenes/story/story_scene.tscn`, scene `ending`), then return to the street. Free roam continues after it.

## Round 3
- [ ] Full playthrough to 30 out of 30 on a fresh save, with the title, intro, all four activities, night, sleep and ending.
- [ ] A listening and playtest checklist for the whole team before the presentation.
- [ ] Keep `main` green: review pull requests, check that tests pass and the game opens.

## Your reviewing checklist (when someone opens a pull request)
1. Do the tests pass (`scons tests`, run the tests)? Did they build on both systems?
2. No standard containers or Godot types in `src/adt/` or `src/rules/`?
3. Are there tests for what they added?
4. Does the game still open? Does their scene run?
5. No AI attribution lines in the commit messages?

## How to start (copy into Claude Code or Antigravity)

```text
Read AGENTS.md, docs/TEAM.md and docs/tasks/ralph.md. I am Ralph. Start with Round 1 task 1 (the activity plug-in in the hub).
Create a branch named ralph/hub-plugin, make the change, run the tests and the Godot parse check from AGENTS.md,
and show me screenshots of each spot opening. Do not push or merge until I say so.
```
