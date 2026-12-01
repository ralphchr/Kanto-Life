# Kanto Life: Agent Instructions

You are helping one member of a 4-person student team build **Kanto Life**, a DSA class project.

## Read first, every session

1. [docs/BRIEF.md](docs/BRIEF.md): the game. If a feature is not in it, it is not in the game.
2. [docs/TEAM.md](docs/TEAM.md): repository layout, who owns which files, the workflow.
3. The task file of the member you're helping, in [docs/tasks/](docs/tasks/). Ask which member if you don't know.

## Hard rules

- **Stay inside the member's owned files** (TEAM.md "Who owns what"). To change another member's
  file, stop and tell the user what change is needed and who owns it.
- **No STL containers** (`std::vector`, `map`, `unordered_map`, `set`, `queue`, `stack`,
  `priority_queue`, `list`, `deque`) and **no Godot `Array`/`Dictionary`** in `src/adt/` or `src/rules/`.
  Use the team's own structures in `src/adt/`. Allowed: raw arrays, `new[]`/`delete[]`,
  `std::string`, `<random>`, `<cmath>`.
- **`src/adt/` and `src/rules/` include no Godot headers.** Godot types live only in `src/bind/`.
- **All data structures and the game state live in C++.** GDScript only does UI, input,
  animation and glue, and never keeps its own copy of game state.
- **Every data structure and rule you add gets checks in `tests/tests.cpp`.** Run the test runner before saying you're done.
- **Never add anything from BRIEF §12 (Out of scope)**, and nothing the brief doesn't describe. Suggest it instead.
- Code must build on **both Windows (MSVC) and macOS (Apple clang)**. No compiler-specific
  extensions, no `#pragma` that only one compiler knows, no Windows-only or macOS-only APIs.
- Students must be able to explain every line during their defense. Prefer plain, readable C++17
  over clever templates. Put time complexity in a one-line comment on each public data-structure method.

## Commands

```sh
scons -j8                 # build the GDExtension library into game/bin/
scons tests -j8           # build the test runner
./bin/tests               # run tests (Windows: .\bin\tests.exe)
scons compiledb=yes       # regenerate compile_commands.json for the editor
```

The Godot project is `game/project.godot` (Godot 4.6.2). On Windows, close Godot before rebuilding,
because it locks the DLL.

## Style

- C++17. Data structures are header-only class templates in `src/adt/`, named `PascalCase`, one per file.
- Files and folders are `snake_case`. GDScript is statically typed.
- Player-facing text is English with natural Taglish, as in the brief.
