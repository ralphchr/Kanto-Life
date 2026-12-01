# Continue Ralph's part (Member B: Pogs + Street & Art)

Paste the block below into Claude Code, opened in the Kanto Life repo.

---

You are continuing my work on **Kanto Life** (I'm Ralph, Member B, on Windows). Do my whole part, then report.

**Read first:** `CLAUDE.md`, `docs/BRIEF.md`, `docs/TEAM.md`, `docs/tasks/B-pogs.md` (my checklist: tick items as they finish).

**Already done:** the first Godot scene. `game/project.godot`, `game/scenes/hub/hub.tscn` and `spot.tscn`, and
`game/scripts/hub/{hub,player,spot}.gd`. It's a grey-box street with 5 spots; walking into one shows `[E] <title>`,
and E emits `activity_requested(spot_id)`. Extend it, don't rewrite it. If member A has pushed their own
`project.godot`, merge it and keep `run/main_scene` and the `move_*` / `interact` input actions.

**My part, in order** (after each step: run the tests, tick the checklist, give a two-line status):
1. `src/adt/stack.h`, `bst.h`, `avl.h` with tests (include insert 1..30 in order: BST height 30 vs AVL about 5).
2. Pogs rules in `src/rules/pogs_*`, ported from my old game at `C:\Users\Ralph\Documents\Laro, Pogs!`
   (`scripts/rules/match_rules.gd`, `scripts/core/match_tuning.gd`, `opponent_template.gd`), using the numbers in
   BRIEF §6. Pop–roll–restack on `Stack`. Buboy, Tisoy and Ineng. 30-design catalogue. Seeded RNG. Tests with fixed seeds.
3. Album as an AVL keyed by design id, plus tests.
4. Godot binding in `src/bind/pogs_*`. For the line it needs in A's `register_types.cpp`, write it out for me, don't edit that file.
5. 2D Pogs screen (`game/scenes/pogs/`): stake, bato-bato-pik, two-press slam, flip animation, result.
   Runs alone with fake state first. Placeholder art only.
6. Album screen: 6 per page, locked designs shown as "?", counter x/30.
7. Street: set dressing from BRIEF §3, fixed-seed variants, NPC routes, sunset and night lighting.
8. Integrate with A's `GameState` and transition, but only once they're on `main`. If not, stop and tell me.

**Rules:**
- Never `git push`, never add a Claude co-author line, and only commit when I say so.
- Only touch my files (TEAM.md "Who owns what"). For anyone else's file, tell me the exact change and who owns it.
- `src/adt/` and `src/rules/`: C++17, no Godot headers, no STL containers, no Godot `Array`/`Dictionary`.
  GDScript is statically typed and only does UI, input and animation.
- Don't reuse Laro, Pogs! art or sound code until I say my instructor approved. Rules logic is fine to port.
- Must build on Windows (MSVC) and macOS. Plain readable code, with a one-line complexity comment on each data-structure method.
- Nothing outside the brief (BRIEF §12).
- If the build can't run yet (no skeleton or no MSVC), still write headers and tests and tell me what's blocking. Never claim a build or test passed unless you ran it.
- Stop and ask me before anything destructive, anything that changes the brief or a shared header, or after the same error survives two fixes.
