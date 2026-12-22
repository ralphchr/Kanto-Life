# Kanto Life: development guidelines

Read [docs/BRIEF.md](docs/BRIEF.md) for the game's scope and rules before changing behavior. Features outside it, and anything in its section 12, are not added.

## Architecture

- **All game state and rules live in C++.** GDScript draws, takes input and animates, and never keeps its own copy of game state.
- `src/adt/`: the data structures. Header-only class templates, namespace `kanto`, one per file, with the rule of three and a one-line time-complexity comment on every public method. Follow the style of `src/adt/stack.h`.
- `src/rules/`: game rules and state built on `src/adt/`.
- `src/bind/`: thin Godot classes that expose the rules to GDScript.
- `src/adt/` and `src/rules/` include no Godot headers and use no standard containers and no Godot `Array` or `Dictionary`. Allowed: raw arrays, `new[]`/`delete[]`, `std::string`, `<random>`, `<cmath>`, `<cassert>`.
- Every data structure and rule has tests in `tests/`.

## Style

- C++17 that builds on MSVC and Apple clang, with no compiler-specific extensions or OS-only APIs. Prefer plain, readable code that can be explained line by line.
- GDScript is statically typed. Files and folders are `snake_case`.
- Text the player reads is natural English. The names Kanto, Sari-Sari Store, Bunot-Bunot, Patintero and Pogs stay as they are.

## Commands

```sh
scons tests -j8 && ./bin/tests     # good: "Summary: N passed, 0 failed"
scons api_version=4.6 -j8          # game library (close Godot first on Windows, it locks the DLL)
"$GODOT" --headless --path game --import           # after new files appear; run again if the first run crashes
"$GODOT" --headless --path game --quit-after 60    # good: no "SCRIPT ERROR" and no "Parse Error"
"$GODOT" --path game --resolution 1280x720 --script res://scripts/tools/screenshot.gd -- res://scenes/store/store_view.tscn shots/store.png 30 demo
```

`GODOT` is the path of the Godot 4.6.2 console executable. The screenshot tool needs a window, so it does not work with `--headless`. A change is finished only after its check was run and its output or picture was looked at.

## Git

- Work on a branch and make small commits with plain messages that describe the change. Commits carry the author's name only: no co-author or "generated with" lines.
- `main` always builds and passes the tests.
- Never commit built files (`.dll`, `.dylib`, `.lib`, `.obj`, `.o`), `.godot/` or `.sconsign.dblite`.
