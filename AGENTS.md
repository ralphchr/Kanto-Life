# Kanto Life: rules for AI agents (Codex, Antigravity, Claude Code)

You are helping **one member of a 4-person student team** build **Kanto Life**, a DSA (data structures and algorithms) class project.
The student must be able to explain every line you write. Prefer plain, readable code over clever code.

## First, every session

1. Ask which team member you are helping if it is not clear: Ralph, Yesha, Alyanna or Kevin.
2. Read [docs/BRIEF.md](docs/BRIEF.md) (the game; if a feature is not in it, it is not in the game) and [docs/TEAM.md](docs/TEAM.md) (who owns what, frozen interfaces, rounds of work).
3. Read that person's task file: [docs/tasks/ralph.md](docs/tasks/ralph.md), [yesha.md](docs/tasks/yesha.md), [alyanna.md](docs/tasks/alyanna.md) or [kevin.md](docs/tasks/kevin.md).
4. Do **one task at a time**, in the order of the task file. Tell the student what you changed and which lines they should be ready to explain.

## Hard rules

- **Only touch the files the student owns** ("Who owns which files" in docs/TEAM.md). If you need a change in someone else's file, stop and tell the student what is needed and who owns it.
- **No standard containers** (`std::vector`, `map`, `unordered_map`, `set`, `queue`, `stack`, `priority_queue`, `list`, `deque`) and **no Godot `Array`/`Dictionary`** in `src/adt/` or `src/rules/`.
  Use the team's own structures in `src/adt/`. Allowed: raw arrays, `new[]`/`delete[]`, `std::string`, `<random>`, `<cmath>`, `<cassert>`.
- `src/adt/` and `src/rules/` include **no Godot headers**. Godot types appear only in `src/bind/`.
- **All game state and rules live in C++.** GDScript only draws, takes input and animates, and never keeps its own copy of game state.
- **Every data structure and rule gets tests** in `tests/tests.cpp`. Run them before saying you are done. Write the tests first when you can.
- Code must build on **Windows (MSVC) and macOS (Apple clang)**: no compiler-specific extensions, no OS-only APIs.
- Data structures are header-only class templates in `src/adt/`, namespace `kanto`, `PascalCase`, one per file, with the **rule of three** and a **one-line time-complexity comment on every public method**. Copy the style of `src/adt/stack.h`. Public method names must match the "Frozen interfaces" in docs/TEAM.md exactly.
- Never add anything from docs/BRIEF.md section 12 (out of scope), and nothing the brief does not describe. Suggest it instead.
- Text the player reads is natural English for now. Keep the names Kanto, Sari-Sari Store, Bunot-Bunot, Patintero and Pogs.
- **Git:** work on a branch named `yourname/topic` (for example `yesha/hash-table`). Make small commits with plain messages that describe the change. **No `Co-Authored-By` lines, no "generated with" lines, and no mention of any AI tool** in commits, files or comments.
  Never name a branch after an AI tool. Do not push, open a pull request or merge unless the student asks you to.
- Do not edit `.gitattributes`, `project.godot`, or built files. Never commit `.dll`, `.dylib`, `.lib`, `.obj`, `.o`, `.godot/` or `.sconsign.dblite`.

## Commands

```sh
scons tests -j8           # build the test runner
./bin/tests               # run the tests (Windows: .\bin\tests.exe). Good = "Summary: N passed, 0 failed"
scons -j8                 # build the GDExtension library into game/bin/ (close Godot first on Windows: it locks the DLL)
```

**Godot checks** (the Godot 4.6.2 console executable is in the `GODOT` environment variable, or ask the student for its path):

```sh
"$GODOT" --headless --path game --import                  # once after new files appear (run it again if it crashes the first time)
"$GODOT" --headless --path game --quit-after 60           # good = no "SCRIPT ERROR" and no "Parse Error" lines
"$GODOT" --path game --resolution 1280x720 --script res://scripts/tools/screenshot.gd -- res://scenes/store/store_view.tscn shots/store.png 30 demo
                                                          # saves a screenshot (needs a window, so no --headless); look at it yourself
```

Never say something works, or looks right, unless you ran the check and looked at the output or the picture.

## Style

- C++17. GDScript is statically typed (`var x: int`, typed function signatures).
- Files and folders are `snake_case`. Keep functions short and names clear.
- More about the tools and the daily git loop: [docs/guides/WORKING-WITH-AI.md](docs/guides/WORKING-WITH-AI.md).
