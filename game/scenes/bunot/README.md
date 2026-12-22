# Bunot-Bunot controller

Open `game/scenes/bunot/bunot_screen.tscn` and run the current scene (F6).
It uses the real C++ rules with a new player wallet when run alone.
The `seed` property controls the first board's reproducible shuffle.
Build the GDExtension after changing C++.

## Hub connection

The hub opens this controller as an overlay from the store's Shop / Bunot-Bunot
choice. It calls `set_game_state(gs)` before adding it to the tree and listens to
`closed`. `progress_changed(summary)` supplies the same HUD summary as
`KantoGameState.get_hud_summary()` after each successful draw.

## Rules and ownership

- `src/rules/bunot_rules.*`: validation, P5 ticket charge, shuffled papers,
  prize lookup through HashTable, reward delivery and board renewal.
- `src/rules/bunot_board.h`: FixedArray board data owned by GameState.
  Closing and reopening a screen shares the same board. The board (paper
  order, drawn papers and legendary order) is saved and restored on load;
  saves from before this was added begin a fresh board.
- Rewards use the shared `src/rules/pogs_loot.h`:
  `roll_blind_pack` for three-pog packs and `roll_design` for rare prizes.
- `src/bind/bunot_session.*`: converts the C++ results into display values.
- `game/scripts/bunot/bunot_screen.gd`: input, animation order and screen refresh.
  The existing view and art are unchanged.

The final prize stays visible until Draw Again; the new-board ribbon then plays.
Leave is accepted after the reveal finishes. In a standalone F6 preview it exits
that preview; in the hub it emits `closed` for the hub to handle.

## Checks

From the repository root:

```sh
scons tests -j8
./bin/tests
scons api_version=4.6 -j8
"$GODOT" --headless --path game --import
"$GODOT" --headless --path game --script res://scripts/bunot/bunot_check.gd
```

The integration check funds a separate in-memory player, runs every paper through
real reveal animations, tests the second board's legendary, and checks errors,
shared rewards and reopening. It never writes a save file.
