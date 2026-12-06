# Kanto Life

A 2.5D pixel-art Filipino neighborhood sandbox. Walk one kanto street during the Christmas break, play
**Pogs**, **Patintero**, the **Sari-Sari Store** and **Bunot-Bunot**, and complete a 30-design Pog album.

DSA project: Godot 4.6.2 with all data structures and game rules written from scratch in C++ (GDExtension).

## Start here

| If you are... | Read |
|---|---|
| New to the project | [docs/BRIEF.md](docs/BRIEF.md): what the game is |
| Setting up a Windows PC | [docs/SETUP-WINDOWS.md](docs/SETUP-WINDOWS.md) |
| Setting up a Mac | [docs/SETUP-MACOS.md](docs/SETUP-MACOS.md) |
| Looking for your tasks | [docs/TEAM.md](docs/TEAM.md), then your file: [Ralph](docs/tasks/ralph.md), [Yesha](docs/tasks/yesha.md), [Alyanna](docs/tasks/alyanna.md) or [Kevin](docs/tasks/kevin.md) |
| Working with Codex, Antigravity, Gemini or ChatGPT | [docs/guides/WORKING-WITH-AI.md](docs/guides/WORKING-WITH-AI.md) |
| An AI agent starting a session | [AGENTS.md](AGENTS.md) (Claude Code: [CLAUDE.md](CLAUDE.md)) |

## Build and run (after setup)

Clone the repository with its `godot-cpp` submodule:

```sh
git clone --recurse-submodules https://github.com/ralphchr/Kanto-Life.git
cd Kanto-Life
```

**Windows (PowerShell, MSVC):**

```powershell
scons api_version=4.6 -j8   # builds the GDExtension library into game\bin\
scons tests -j8             # builds the C++ test runner
.\bin\tests.exe             # runs the C++ test suite
```

**macOS (Terminal, Apple clang):**

```sh
scons api_version=4.6 -j8   # builds the universal GDExtension library into game/bin/
scons tests -j8             # builds the C++ test runner
./bin/tests                 # runs the C++ test suite
```

Then open `game/project.godot` in Godot 4.6.2 and press Run.

## Controls

| Key | Action |
|---|---|
| WASD / arrow keys | Walk, move |
| E | Interact, enter an activity |
| Esc | Back out, pause |

## Data structures

| Structure | Used for |
|---|---|
| Array (fixed, 1D/2D) | Patintero court, Bunot-Bunot board |
| Vector | Playing bag, histories |
| Hash Table | Store catalog, inventory, prize table |
| Heap | Event scheduler |
| Stack | Pogs pile (pop–roll–restack), cart undo |
| BST → AVL | Pog album |
| Circular DLL | Store shelf browsing |
| Deque | Store pila with singit |

Details, complexities and justifications are in `docs/ADT.md` (written at the end).

## Credits and reuse disclosure

Adapted from **Laro, Pogs!**, a personal project by a team member:

- **Code-generated art and SFX generators:** `pixel_textures`, `pixel_sprites`, `character_look`, `pog_faces`, `sfx_synth`
- **3D Pog stack diorama & shader:** `pog.gdshader` and `stack_view.gd` (`PogStage` slam animation)
- **Pogs rules logic:** `match_rules`, `match_tuning`, `opponent_template`
- **Jersey 10** and **Atkinson Hyperlegible** UI fonts (SIL Open Font License 1.1): `game/assets/fonts/Jersey10-OFL.txt`, `AtkinsonHyperlegible-OFL.txt`
- **Bungee** and **Pixelify Sans** title screen fonts (SIL Open Font License 1.1): `game/assets/fonts/Bungee-OFL.txt`, `PixelifySans-OFL.txt`
