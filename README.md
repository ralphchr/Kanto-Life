<div align="center">
  <picture>
    <source media="(max-width: 600px)" srcset="docs/readme_assets/hero-mobile.svg">
    <img src="docs/readme_assets/hero-desktop.svg" alt="Kanto Life, a CMSC 123 final project by Ralph, Yesha, Alyanna and Kevin" width="100%">
  </picture>
</div>

# Kanto Life

A 2.5D pixel-art game about one Filipino neighborhood street during Christmas break. It is our final project for CMSC 123 (Data Structures and Algorithms), made by Ralph, Yesha, Alyanna and Kevin in Godot 4.6.2 with C++17 (GDExtension).

All game rules and state are in C++. GDScript only draws things and handles input.

## The game

It is December 18, 9:00 AM. You leave the house with ₱50 and 10 pogs. There are no quests and no timers on the player, just the street, the kids on it, and 30 pog designs to collect in your album.

- **Waiting shed (Pogs):** play one of three kids: a newbie, a steady one or a sharp one. Stack pogs, aim your slammer, then pop, roll and restack until the pile is won.
- **Chalk court (Patintero):** play Attacker or Defender on a 7 × 13 grid. A round lasts 90 seconds.
- **Aling Nena's Sari-Sari Store:** line up in the *pila* (kids may *singit* in front of you) and buy candy, ice candy, softdrinks, slammers and blind packs.
- **Bunot-Bunot board:** pay ₱5 to pull a slot from 1 to 30. It is the only way to get the 2 legendary pogs.
- **Tambayan bench:** sit down and watch the street pass in time-lapse; press `E` to stand back up.
- **Curfew:** at 10:00 PM Mom walks down the street and takes you home. The next morning starts fresh.

<div align="center">
  <img src="docs/readme_assets/day-cycle.gif" alt="The street's lighting from 6:00 AM to 11:00 PM" width="800">
  <br>
  <sub>The street from 6:00 AM to 11:00 PM. The clock is in C++ and drives the shadows and lighting.</sub>
</div>

## Screenshots

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/readme_assets/title-screen.png" alt="Title screen" width="100%">
      <br>
      <sub>Title screen</sub>
    </td>
    <td width="50%" valign="top">
      <img src="docs/readme_assets/pogs-vs-buboy.png" alt="Opponent select screen for Pogs" width="100%">
      <br>
      <sub>Choosing an opponent for Pogs</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/readme_assets/pog-album.png" alt="Pog album notebook page" width="100%">
      <br>
      <sub>Pog album: 30 designs over 5 pages</sub>
    </td>
    <td width="50%" valign="top">
      <img src="docs/readme_assets/street-map.png" alt="Hand-drawn street map" width="100%">
      <br>
      <sub>Street map</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/readme_assets/rain-kanto.png" alt="Rain on the street" width="100%">
      <br>
      <sub>Rain, at most 2 days a week</sub>
    </td>
    <td width="50%" valign="top">
      <img src="docs/readme_assets/mom-curfew.png" alt="Mom walking down the street at curfew" width="100%">
      <br>
      <sub>10:00 PM curfew</sub>
    </td>
  </tr>
</table>

## Team

Every rule and all 8 data structures are written by us in plain C++17. `src/adt/` and `src/rules/` use no STL containers and no Godot `Array` or `Dictionary`.

| Who | Worked on | Data structures |
|---|---|---|
| Ralph | Street hub, UI and menus, Pogs, sound and music | Vector, Stack, BST and AVL |
| Yesha | Game state and clock, event scheduler, save and load, Bunot-Bunot | Hash Table, Heap |
| Alyanna | Patintero rules and AI | FixedArray, Grid |
| Kevin | Sari-Sari Store rules, shelf and queue logic, ADT docs | Deque, CircularDll |

## Data structures

| Structure | File | Used for |
|---|---|---|
| Fixed Array and Grid | `src/adt/fixed_array.h` | Patintero court, the 30 Bunot-Bunot slots |
| Vector | `src/adt/vector.h` | Pog bag, bet and transaction history |
| Hash Table | `src/adt/hash_table.h` | Store catalog, inventory, Bunot-Bunot prizes |
| Min-Heap | `src/adt/heap.h` | Event scheduler (restocks, allowances, arrivals) |
| Stack | `src/adt/stack.h` | The Pogs pile, undo in the store cart |
| BST and AVL Tree | `src/adt/bst.h`, `src/adt/avl.h` | Pog album sorted by design number |
| Circular DLL | `src/adt/dll.h` | Browsing store shelves with wrap-around |
| Deque | `src/adt/deque.h` | The *pila*, so a kid can *singit* at the front |

Operations, complexities and why we picked each one are in [docs/ADT.md](docs/ADT.md).

To see them run, type `A`, `D`, `T` in order on the title screen. That opens the ADT Lab, where you push, pop, insert and remove values and watch the real C++ structures change. Try "insert 1 to 7" on the BST and the AVL tree to compare them.

## Controls

| Key | Gamepad | Action |
|---|---|---|
| `W A S D` or arrow keys | Left stick or D-pad | Walk, move through menus |
| `E`, `Enter` or `Space` | A | Talk, interact, enter an activity, confirm |
| `J` / `I` / `M` | Y / X / Back | Open Pog Album, Bag, or Street Map |
| `H` or `?` | Press the left stick | How to play, inside an activity |
| `Esc` | B or Start | Close an overlay or open Pause Menu |

In the store, LB and RB change the shelf, X undoes the last item and Y buys the cart.

## Build and run

You need Godot 4.6.2, SCons, and a C++17 compiler (MSVC on Windows, Apple clang on macOS). Step-by-step setup and troubleshooting: [docs/SETUP.md](docs/SETUP.md).

```sh
git clone https://github.com/ralphchr/Kanto-Life.git
cd Kanto-Life
git clone --branch 10.0.0-stable --depth 1 https://github.com/godotengine/godot-cpp.git
scons api_version=4.6 -j8   # builds the GDExtension library into game/bin/
scons tests -j8             # builds the test runner
./bin/tests                 # runs the tests (Windows: .\bin\tests.exe)
```

Then open `game/project.godot` in Godot and press Run. On Windows, close Godot before rebuilding, since it locks the DLL. Launch with `-- perf` to show the developer frame-time overlay.

## Docs

- [docs/BRIEF.md](docs/BRIEF.md): the game design
- [docs/ADT.md](docs/ADT.md): the data structures
- [docs/SETUP.md](docs/SETUP.md): building on Windows and macOS
- [docs/ASSETS.md](docs/ASSETS.md): the art, sound and interface code

## Credits

Some code and art tools come from Laro, Pogs!, a personal project of one of our team members:

- Generators for textures, sprites, character looks, pog faces and sound effects: `pixel_textures`, `pixel_sprites`, `character_look`, `pog_faces`, `sfx_synth`
- The 3D pog stack and its shader: `pog.gdshader`, `stack_view.gd`
- Pogs rules: `match_rules`, `match_tuning`, `opponent_template`

Fonts, all under the SIL Open Font License 1.1: Jersey 10, Atkinson Hyperlegible, Bungee and Pixelify Kanto. The license files are in `game/assets/fonts/` and `game/fonts/pixelify_kanto/`.
