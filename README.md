<div align="center">
  <picture>
    <source media="(max-width: 600px)" srcset="docs/readme_assets/banner-mobile.svg">
    <img src="docs/readme_assets/banner.svg" alt="Kanto Life. A pixel-art Filipino street at night during Christmas break, with parols, string lights, a jeepney, a tricycle, Santa and kids tossing a pog." width="100%">
  </picture>
  <br>
  <b>One Filipino street, one Christmas break, 30 pogs to collect.</b>
  <br>
  <sub>Godot 4.6.2 · C++17 GDExtension · 8 custom data structures · CMSC 123 final project</sub>
  <br><br>
  <a href="#the-game">The game</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#data-structures">Data structures</a> ·
  <a href="#controls">Controls</a> ·
  <a href="#build-and-run">Build and run</a>
</div>

## The game

Kanto Life is a 2.5D pixel-art game about a neighborhood street at Christmas. It is December 18, and you step out of the house with ₱50 and 10 pogs. Fill all 30 spots in your pog album before December 25.

| Where | What you do there |
|---|---|
| **Waiting shed** | Play **Pogs** against a newbie, a steady kid or a sharp one. Bet, win rock-paper-scissors, aim your slammer, and keep every pog you flip. |
| **Chalk court** | Play **Patintero** as a runner or a guard. A round lasts 90 seconds, and your first 3 wins each day pay ₱20. |
| **Sari-Sari Store** | Wait in the *pila*, where a kid may *singit* in front of you, then buy snacks, slammers and blind packs. |
| **Bunot-Bunot board** | Pay ₱5 to pull one of 30 papers. It is the only way to get the 2 legendary pogs. |
| **Tambayan bench** | Sit down and watch the street go by. |
| **Bahay** | Sleep until morning. Stay out until 10:00 PM and Mom comes to get you. |

<div align="center">
  <img src="docs/readme_assets/day-cycle.webp" alt="The street changing from early morning to daylight, sunset and night" width="100%">
  <br>
  <sub>One day on the street, from 6:00 AM to 9:30 PM. A full day takes 10 real minutes.</sub>
</div>

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="docs/readme_assets/street.webp" alt="The street in the evening, with string lights, carolers and Santa" width="100%"><br><sub><b>The street.</b> Lights and carolers come out in the evening.</sub></td>
    <td width="50%"><img src="docs/readme_assets/pogs.webp" alt="Pogs flying off the stack after a slam" width="100%"><br><sub><b>Pogs.</b> Slam the stack and keep what flips.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/readme_assets/patintero.webp" alt="Runners in blue and guards in red on the Patintero court" width="100%"><br><sub><b>Patintero.</b> Cross all 3 lines, then come back.</sub></td>
    <td><img src="docs/readme_assets/store.webp" alt="Store shelf with candy, chichirya, ice candy and softdrinks, and a basket below" width="100%"><br><sub><b>Sari-Sari Store.</b> Browse the shelf, fill the basket, undo a mistake.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/readme_assets/bunot-bunot.webp" alt="Bunot-Bunot board with folded papers and a prize list" width="100%"><br><sub><b>Bunot-Bunot.</b> 30 papers, 1 legendary.</sub></td>
    <td><img src="docs/readme_assets/pog-album.webp" alt="Notebook page showing the first six pog designs" width="100%"><br><sub><b>Pog album.</b> 30 designs over 5 pages.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/readme_assets/rain.webp" alt="Rain and puddles on the street in the afternoon" width="100%"><br><sub><b>Rain.</b> Some days get a midday or afternoon shower.</sub></td>
    <td><img src="docs/readme_assets/curfew.webp" alt="Mom standing beside the player at night, telling them to go to bed" width="100%"><br><sub><b>Curfew.</b> "Bed. Now. The parols will still be here tomorrow."</sub></td>
  </tr>
</table>

## Data structures

All game state and rules live in C++. GDScript only draws, animates and reads input. The code in `src/adt/` and `src/rules/` uses no STL containers and no Godot `Array` or `Dictionary`.

| Structure | File | What it does in the game |
|---|---|---|
| Fixed Array and Grid | [`fixed_array.h`](src/adt/fixed_array.h) | Patintero court and teams, the 30 Bunot-Bunot papers |
| Vector | [`vector.h`](src/adt/vector.h) | Pog bag, bet and transaction history |
| Hash Table | [`hash_table.h`](src/adt/hash_table.h) | Store catalog, inventory, Bunot-Bunot prizes |
| Min-Heap | [`heap.h`](src/adt/heap.h) | Event scheduler, with the next event always on top |
| Stack | [`stack.h`](src/adt/stack.h) | The pile in Pogs, undo in the store basket |
| BST and AVL Tree | [`bst.h`](src/adt/bst.h), [`avl.h`](src/adt/avl.h) | Pog album, sorted by design number |
| Circular Doubly Linked List | [`dll.h`](src/adt/dll.h) | Store shelves that wrap around |
| Deque | [`deque.h`](src/adt/deque.h) | The *pila*, so a kid can *singit* at the front |

[docs/ADT.md](docs/ADT.md) lists the operations, their time complexity and where the game uses each one.

### Try them in the ADT Lab

On the title screen, type `A`, `D`, `T`. The lab runs the same C++ structures the game uses, so you can push, pop, insert and remove values and watch them change. Here is "insert 1 to 7" on both trees:

<table>
  <tr>
    <td width="50%"><img src="docs/readme_assets/lab-bst.webp" alt="ADT Lab showing a BST with keys 1 to 7 in one long chain, height 7" width="100%"><br><sub><b>BST:</b> sorted input makes a chain of height 7.</sub></td>
    <td width="50%"><img src="docs/readme_assets/lab-avl.webp" alt="ADT Lab showing an AVL tree with keys 1 to 7, balanced, height 3" width="100%"><br><sub><b>AVL:</b> rotations keep the height at 3.</sub></td>
  </tr>
</table>

## Controls

| Key | Gamepad | Action |
|---|---|---|
| `W A S D` or arrow keys | Left stick or D-pad | Walk, move through menus |
| `E`, `Enter` or `Space` | A | Talk, enter an activity, confirm |
| `J` / `I` / `M` | Y / X / Back | Open the pog album, bag or street map |
| `H` or `?` | Press the left stick | How to play, inside an activity |
| `Esc` | B or Start | Close a screen or open the pause menu |

In the store, LB and RB change the shelf, X undoes the last item and Y buys the basket.

## Build and run

You need Godot 4.6.2, SCons and a C++17 compiler (MSVC on Windows, Apple clang on macOS). [docs/SETUP.md](docs/SETUP.md) has the full setup, exporting and troubleshooting.

```sh
git clone https://github.com/ralphchr/Kanto-Life.git
cd Kanto-Life
git clone --branch 10.0.0-stable --depth 1 https://github.com/godotengine/godot-cpp.git
scons api_version=4.6 -j8   # builds the game library into game/bin/
```

Then open `game/project.godot` in Godot and press Run. On Windows, close Godot before you rebuild, because it locks the library.

To run the C++ tests:

```sh
scons tests -j8
./bin/tests                 # Windows: .\bin\tests.exe
```

## Project layout

```text
src/adt/     data structures, header-only templates
src/rules/   game rules and state, plain C++ with no Godot headers
src/bind/    thin classes that expose the rules to Godot
game/        Godot project: scenes, scripts, art and sound
tests/       C++ tests for the structures and rules
docs/        game design, data structures, setup and asset notes
```

More to read: [game design](docs/BRIEF.md), [data structures](docs/ADT.md), [setup](docs/SETUP.md), [art and sound](docs/ASSETS.md).

## Credits

Some code and art tools come from *Laro, Pogs!*, an earlier personal project by a member of the team:

- Generators for textures, sprites, character looks, pog faces and sound effects: `pixel_textures`, `pixel_sprites`, `character_look`, `pog_faces`, `sfx_synth`
- The street's building blocks: `block_kit`
- The 3D pog stack and its shader: `pog_stage`, `pog.gdshader`
- The Pogs rules, now in C++ in `src/rules/pogs_rules.cpp`

Fonts, all under the SIL Open Font License 1.1: Jersey 10, Atkinson Hyperlegible, Bungee and Pixelify Kanto. The license files are in `game/assets/fonts/` and `game/fonts/pixelify_kanto/`.
