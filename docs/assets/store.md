# Sari-Sari Store assets

Visuals only. No prices, stock, cart or queue rules live in these files; the store backend supplies all values.

Review screen: `game/scenes/assets/store_gallery.tscn`. Store screen: `game/scenes/store/store_view.tscn`.

## Item ids

`candy`, `chichirya`, `ice_candy`, `softdrinks`, `blind_pack`, `slammer_bigat`, `slammer_gilid`
(also `StoreArt.ITEM_IDS`). An unknown id draws a red square.

## StoreArt (`game/scripts/art/store_art.gd`)

All static. Draw with nearest filtering (`KantoTheme.apply` already sets it). Sizes are in pixels.

| Function | Returns | Size |
|---|---|---|
| `item_icon(item_id)` | ImageTexture | 32x32 |
| `item_icon_large(item_id)` | ImageTexture | 64x64 |
| `shelf_background()` | ImageTexture (window, rejas, shelves, ledge, SARI-SARI sign) | 640x360, show x2 |
| `customer_frames(variant 0..3)` | SpriteFrames, animation `idle`, 2 frames | 16x24 kids (0, 1), 16x32 adults (2, 3) |
| `customer_texture(variant)` | Texture2D, first idle frame | as above |
| `coin()` | ImageTexture | 32x32 |
| `price_tag(price)` | ImageTexture, "₱N" tag | height 28, width varies |
| `stock_badge(count)` | ImageTexture, "X12"; orange at 3 or less, grey at 0 | height 22, width varies |
| `sold_out_stamp()` | ImageTexture | about 113x49 |
| `cart_icon()`, `undo_icon()`, `leave_icon()`, `queue_arrow()` | ImageTexture | 32x32 |
| `receipt_strip(lines = 3)` | ImageTexture | 36 wide, height grows with lines |
| `tingi_tag()` | ImageTexture | 52x22 |
| `speech_bubble_style()` | StyleBoxTexture (nine-patch) | any |
| `bubble_tail()` | ImageTexture, points down | 20x14 |

## Store screen (`game/scripts/store/store_view.gd`)

### Signals

| Signal | When |
|---|---|
| `prev_pressed`, `next_pressed` | shelf arrows |
| `item_selected(item_id: StringName)` | a card is clicked |
| `add_pressed(item_id: StringName)` | "Add to basket" for the selected item |
| `undo_pressed`, `buy_pressed` | basket buttons (disabled while the basket is empty) |
| `leave_pressed` | "Leave" |

### Methods

Call these after the screen is in the tree.

| Method | Notes |
|---|---|
| `set_pesos(n: int)` | header |
| `set_items(items: Array)` | `{id, name, price, stock, tingi, buff_text}`. Shows at most 4 (`CARD_SLOTS`). Pass the current shelf and call again on prev/next (wrapping is the backend's job). Keeps the selection if that id is still shown, else selects the first. Does not emit `item_selected`. Keep names short (about 14 characters). `stock <= 0` shows the SOLD OUT stamp. |
| `set_cart(lines: Array, total: int)` | `{id, name, qty, price, subtotal?}`; `price` is per piece |
| `set_pila(customers: Array)` | ints 0..3 or `{variant}`; index 0 is the front. The screen fits 4. Clears bubbles. |
| `show_bubble(who_index: int, text: String)` | over a customer, fades after 2 s; a bad index does nothing |
| `show_error(text: String)` | red reason under the total, fades |
| `show_sold_out(item_id)` | stamps that card if it is on screen; stays until the next `set_items` |
| `demo()` | fake sample data, for looking at the screen only |

`add_pressed` is still sent for sold-out items, so the backend can block it and give the reason.

## Sound ids

The sounds are built elsewhere; the screen plays none itself.

| Id | Action |
|---|---|
| `store_door_bell` | entering the store |
| `store_pick` | selecting an item |
| `store_coin` | spending pesos |
| `store_register` | purchase done |
| `store_bag` | item goes in the bag |
| `store_undo` | undo |
| `store_out_of_stock` | out of stock |
| `pila_shuffle` | the line moves |
| `pila_singit` | a kid cuts the line |
