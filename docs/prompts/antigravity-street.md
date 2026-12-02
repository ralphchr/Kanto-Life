# Antigravity prompt: street life (set dressing, NPC barks, night ambience)

Paste everything below the line into Antigravity. It works in its own git worktree, so it will not clash
with the UI work that is happening in the main folder at the same time.

---

You are helping Ralph (Member B, Windows) on **Kanto Life**, a Godot 4.6.2 game about a Filipino neighborhood street (a "kanto").
Your job is the **street life**: make the 3D hub street feel lived-in. You work in your own git worktree.

## Where you work

- Worktree: `C:\Users\Ralph\Documents\Kanto-Life-street` (branch `b/street-polish`). Work only here.
  Do **not** open or edit `C:\Users\Ralph\Documents\Kanto Life`, because other agents are editing it right now.
- Godot project: `game/` inside the worktree. Godot 4.6.2 console exe:
  `C:\Users\Ralph\Downloads\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe`
- The C++ library (`game/bin/libkanto_life.windows.template_debug.x86_64.dll`) is already copied in. **Never rebuild C++** and never edit `src/`.
- First run once, to build Godot's cache: `<godot> --headless --path game --import`

## Read first

`CLAUDE.md`, `docs/BRIEF.md` (section 3 "The kanto", section 4 "Clock"), and the existing scripts you will extend:
`game/scripts/hub/street_dressing.gd`, `npc_patrol.gd`, `day_lighting.gd`, plus the art helpers
`game/scripts/art/pixel_textures.gd`, `pixel_sprites.gd`, `character_look.gd` and the sound helper `game/scripts/audio/sfx_synth.gd`.

## Files you may edit or create

- Edit: `game/scripts/hub/street_dressing.gd`, `npc_patrol.gd`, `day_lighting.gd`
- Create (new files only): `game/scripts/hub/ambient_*.gd`, `game/scripts/hub/speech_bubble.gd`,
  extra art helpers in `game/scripts/art/`, small scenes in `game/scenes/hub/street/`
- **Do not touch**: `game/scripts/hub/hub.gd`, `game/scenes/hub/hub.tscn`, anything in `game/scripts/ui/`,
  `game/scenes/ui/`, `game/scripts/pogs/`, `game/scenes/pogs/`, `src/`, `tests/`, `docs/`.
  If you need a new node in the hub, create it in code from `street_dressing.gd` instead of editing the scene.

## What to build (in this order)

1. **Audit.** Compare the current street with the BRIEF section 3 list: 4-5 houses (yero roofs, hollow-block walls, capiz windows,
   sampayan), tangled wires and poste light, poso, basketball ring on a post, tricycle, jeepney, karinderya stall, videoke house,
   banderitas, aso and pusa, ambient kids playing piko and teks. Write down which are missing or just plain boxes.
2. **Fill the gaps.** Add or improve the missing set pieces with simple blocky geometry plus the pixel textures from `pixel_textures.gd`.
   Keep the look consistent (one palette, `TEXTURE_FILTER_NEAREST`, blocky). Keep the **fixed seed**, so the street looks identical every load.
3. **Speech bubbles.** NPCs and the tambay show a one-line bark in a billboard bubble (`Label3D` or `Sprite3D`) when the player is within
   about 3 units, hidden otherwise. Natural Taglish, short, varied. Example: "Uy, panalo ka kanina ah!", "Laro tayo mamaya!", "Ang init today, grabe."
   Put the logic in `speech_bubble.gd` and attach it from `npc_patrol.gd`. Each NPC has an `npc_id` (`buboy`, `tisoy`, `ineng`): give each its own lines.
4. **Ambient life.** Kids playing piko and teks near the court, and an aso and a pusa that sleep or walk short fixed routes (no pathfinding).
   Billboard sprites via `PixelSprites`/`CharacterLook` where possible.
5. **Night ambience.** At night the poste light is on, more windows are lit, and the videoke house gets loud: play a looping, positional
   `AudioStreamPlayer3D` using `SfxSynth` (check its API first; if it has no suitable loop, generate a simple one in a new helper). It must be silent in the day and
   start/stop when `day_lighting.gd`'s `apply_time_of_day(t)` crosses into night (check `day_lighting.gd` for the threshold it uses).

## Rules

- GDScript must be statically typed (`var x: int`, typed function signatures). Visuals and audio only: **no game state in GDScript**.
- Must run at a steady frame rate: reuse materials, keep node counts modest, avoid per-frame allocation.
- Do not add anything BRIEF section 12 lists as out of scope. Do not change gameplay.
- **Git:** commit on `b/street-polish` in small commits as you go. Commit messages are plain text and describe the change only:
  no `Co-Authored-By` lines, no "Generated with" lines, no mention of any AI tool. **Do not push, merge, or open a PR.** Ralph does that.
  Do not name any branch after an AI tool.

## Verify before you say you are done

- `<godot> --headless --path game --quit-after 60` prints no errors.
- Take screenshots with rendering ON (not headless). Write a small SceneTree script that loads `res://scenes/hub/hub.tscn`, adds it to the root,
  waits about 30 frames, calls `await RenderingServer.frame_post_draw`, then saves
  `root.get_viewport().get_texture().get_image().save_png("<abs path>.png")`, and run
  `<godot> --path game --resolution 1280x720 --script <abs path to that script>`.
  Look at the screenshots for: afternoon, and night (call `apply_time_of_day(0.9)` on the `DayLighting` node).
  Move the player (`$Player.position = Vector3(...)`) next to an NPC to see its speech bubble.
- Fix anything that looks wrong (floating props, z-fighting, props overlapping the road, bubbles clipped or backwards).

## Report back (short and honest)

List the commits, what you added from the audit, what you checked and how, and anything you could not check. Say clearly if something does not work.
