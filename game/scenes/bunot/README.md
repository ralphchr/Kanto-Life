# Bunot-Bunot controller

Open `game/scenes/bunot/bunot_screen.tscn` and run the current scene (F6).
It uses the real C++ rules with a new player wallet when run alone.
The `seed` property controls the first board's reproducible shuffle.
Build the GDExtension after changing C++.

## Shared hub connection (Ralph)

The hub can instantiate this controller as an overlay, call
`set_game_state(gs)` before adding it to the tree, and connect `closed` to
its normal activity-close handler. `progress_changed(summary)` supplies the
same HUD summary as `KantoGameState.get_hud_summary()` after each successful draw.

The controller does not edit the street menu. The store's Shop / Bunot-Bunot
choice still needs the hub connection described in `docs/tasks/ralph.md`.

## Rules and ownership

- `src/rules/bunot_rules.*`: validation, P5 ticket charge, shuffled papers,
  prize lookup through HashTable, reward delivery and board renewal.
- `src/rules/bunot_board.h`: FixedArray board data owned by GameState.
  Closing and reopening a screen shares the same board. Loading a saved game
  restores the earned rewards and begins a fresh board; board data is not part
  of the existing version-1 save format.
- `src/rules/bunot_loot.h`: calls Ralph's `pogs_loot.h` functions when available.
  Until that header is merged, a local fallback follows the 70/20/9/1 blind-pack
  weights from his task file. It does not change Pogs or Store code.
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
