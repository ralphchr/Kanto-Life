extends SceneTree
## Dev tool: copies real C++ snippets from src/ into res://scripts/ui/adt_lab_catalog.gd for the ADT lab screen.
## Run:   godot --headless --path game --script res://scripts/tools/extract_adt_snippets.gd
## Check: godot --headless --path game --script res://scripts/tools/extract_adt_snippets.gd -- --check
## (--check rebuilds the catalog in memory, compares it with the file on disk and exits 1 if they differ,
## for example because the C++ changed after the catalog was generated.)
## Each snippet starts at the single line that contains "anchor" and runs "count" lines. Never use line numbers here.

const OUT_PATH: String = "res://scripts/ui/adt_lab_catalog.gd"
const MIN_LINES: int = 6
const MAX_LINES: int = 30

## adt, title, trigger, file, anchor, count, focus (substrings; every line containing one is highlighted), why, ops.
const SPECS: Array[Dictionary] = [
	{
		"adt": "vector", "title": "Your pog bag grows at the end",
		"trigger": "When you win a pog in Pogs, or a Bunot-Bunot paper or blind pack pays out pogs, the game calls add_pog and your bag gets the new design number. (remove_pog, below it, takes a pog out by design number, but the game does not call it yet. When a match starts, the stake pogs are popped off the end of the bag instead.)",
		"file": "src/rules/game_state.cpp", "anchor": "void GameState::add_pog(int design_id) {", "count": 17,
		"focus": ["bag_.push_back", "bag_.remove_at", "bag_[i]"],
		"why": "The bag only grows when you win pogs, and nobody knows how big it will get, so it needs an array that grows by itself. A Vector gives index access in O(1) and adding at the end is cheap. Taking one pog out from the middle (remove_at) shifts the rest left, which costs O(n), but a bag is small.",
		"ops": [["push_back", "O(1) amortized"], ["operator[]", "O(1)"], ["remove_at", "O(n)"], ["size", "O(1)"]],
	},
	{
		"adt": "vector", "title": "The Sari-Sari Store keeps a purchase history",
		"trigger": "When you press Buy in the Sari-Sari Store, every product in your cart is added to the history, in the order you picked it.",
		"file": "src/rules/store_rules.cpp", "anchor": "// Preserve the actual sequence in which the player selected the products.", "count": 9,
		"focus": ["history_.push_back", "products[i]", "products.size()"],
		"why": "The history is a log that only gets new entries at the end and is read from the first entry to the last. The number of purchases is not known ahead of time, so a growing Vector fits better than a fixed array.",
		"ops": [["push_back", "O(1) amortized"], ["operator[]", "O(1)"], ["size", "O(1)"]],
	},
	{
		"adt": "stack", "title": "Restacking the pogs after a slam",
		"trigger": "When you slam the pile in a Pogs match (press Enter or click once to lock aim and again to lock power), every pog is popped off the top, rolled for a flip, and the face-down ones are put back in the same order.",
		"file": "src/rules/pogs_rules.cpp", "anchor": "Stack<int> survivors_reversed;", "count": 24,
		"focus": ["state.stack.pop()", "survivors_reversed.push", "survivors_reversed.pop()", "state.stack.push"],
		"why": "A pile of pogs is last in, first out: you can only touch the top one, so a Stack is the natural fit. Popping the whole pile puts the survivors in reverse order, so a second Stack flips them back when they are pushed onto the pile again.",
		"ops": [["push", "O(1) amortized"], ["pop", "O(1)"], ["empty", "O(1)"]],
	},
	{
		"adt": "stack", "title": "The store cart and its Undo button",
		"trigger": "When you add something to the cart in the Sari-Sari Store, it is pushed. When you press Undo, the newest item is popped. The cart list on screen is rebuilt by moving the stack into a second stack and back.",
		"file": "src/rules/store_rules.cpp", "anchor": "void StoreCart::add(StoreProduct product) {", "count": 21,
		"focus": ["items_.push(product)", "items_.pop()", "reversed.push(temp.pop())", "reversed.pop()"],
		"why": "Undo always removes the newest item, which is exactly what pop does on a Stack. To show the cart oldest-first, the code copies the stack and pops it into a second stack, which reverses the order, then pops that one into a Vector.",
		"ops": [["push", "O(1) amortized"], ["pop", "O(1)"], ["empty", "O(1)"], ["size", "O(1)"], ["clear", "O(1)"]],
	},
	{
		"adt": "deque", "title": "A customer who cuts the line (written and tested, not called by the game yet)",
		"trigger": "The Sari-Sari Store draws its pila (waiting line) from this Deque every time the screen refreshes. The rule that adds customers, where a cutter goes to the front, and the rule that serves the first one are written and tested, but nothing in the game calls them yet, so the line on screen stays empty for now.",
		"file": "src/rules/store_rules.cpp", "anchor": "void StoreRules::customer_arrives(int variant, bool cuts) {", "count": 23,
		"focus": ["line_.push_front", "line_.push_back", "line_.pop_front", "line_.empty()"],
		"why": "A normal customer joins at the back and the first customer is served from the front, like a queue. A line cutter (singit) has to join at the front, and a plain queue cannot do that. A Deque adds and removes at both ends in O(1).",
		"ops": [["push_back", "O(1) amortized"], ["push_front", "O(1) amortized"], ["pop_front", "O(1)"], ["empty", "O(1)"]],
	},
	{
		"adt": "heap", "title": "The event scheduler picks the next event",
		"trigger": "When you go to sleep at home, the game schedules a Dawn event. Every frame in the hub the game advances the clock, and each time it asks this heap whether the earliest event is due yet.",
		"file": "src/rules/event_scheduler.cpp", "anchor": "void EventScheduler::schedule(EventKind kind, double time, int number) {", "count": 10,
		"focus": ["events_.push(", "events_.peek_min()", "events_.pop_min()"],
		"why": "The game only ever needs the event with the smallest time. A Min-Heap keeps that event at the root, so looking at it is O(1) and adding or removing one is O(log n). Sorting the whole list on every insert would cost more.",
		"ops": [["push", "O(log n) amortized"], ["peek_min", "O(1)"], ["pop_min", "O(log n)"], ["empty", "O(1)"]],
	},
	{
		"adt": "hash", "title": "Your items are stored by name",
		"trigger": "When you press Buy in the Sari-Sari Store, checkout calls add_item for every product, and a Pogs match looks up your slammer items with item_count. Each item name (like \"candy\") is the key and the count is the value.",
		"file": "src/rules/game_state.cpp", "anchor": "int GameState::item_count(const std::string& item_id) const {", "count": 18,
		"focus": ["items_.get", "items_.put", "items_.remove"],
		"why": "Items are looked up by a name, not by a position, so a Hash Table can jump straight to the right bucket and find the count in O(1) on average. A Vector would have to scan every item to find one name.",
		"ops": [["get", "O(1) average"], ["put", "O(1) average amortized"], ["remove", "O(1) average"]],
	},
	{
		"adt": "hash", "title": "Bunot-Bunot looks up the prize behind a number",
		"trigger": "When you pick a paper on the Bunot-Bunot board, the game finds the number printed on that paper and looks up which prize it stands for. The table maps number 1 to 30 to a prize and is filled once when the game starts.",
		"file": "src/rules/bunot_rules.cpp", "anchor": "DrawResult BunotGame::draw(int slot_index) {", "count": 26,
		"focus": ["prizes_.get("],
		"why": "The board shuffles the numbers, but each number always keeps the same prize. That is a key to value lookup, so a Hash Table answers it in O(1) on average without scanning a list of 30 prizes on every pick.",
		"ops": [["get", "O(1) average"], ["put", "O(1) average amortized (when the table is filled)"]],
	},
	{
		"adt": "bst", "title": "Not used in the game: why the album needs AVL",
		"trigger": "The plain BST is not used anywhere in the game. It is here to show what goes wrong without balancing: insert the pog numbers 1 to 30 in order and every new key goes to the right, so the tree becomes a chain.",
		"file": "src/adt/bst.h", "anchor": "// O(h): inserts key if not already present (h = tree height, O(n) worst case).", "count": 28,
		"focus": ["cur = cur->right", "cur->right = new Node(key)"],
		"why": "A BST never moves nodes after inserting them. Sorted keys always go right, so tests/tests.cpp proves that inserting 1 to 30 gives a height of 30, and each search or insert walks through up to 30 nodes. The AVL tree used by the album holds the same 30 keys at height 5.",
		"ops": [["insert", "O(h), O(n) worst case"], ["contains", "O(h), O(n) worst case"]],
	},
	{
		"adt": "avl", "title": "The Pog album unlocks designs",
		"trigger": "Every time a pog enters your bag (Pogs win, Bunot-Bunot prize, blind pack), add_pog stamps its design number into the album. Opening the album checks which designs are unlocked.",
		"file": "src/rules/pogs_album.h", "anchor": "void stamp(int design_id) {", "count": 10,
		"focus": ["unlocked_.insert", "unlocked_.contains"],
		"why": "Design numbers often arrive in sorted order, which would make a plain BST a chain. The AVL tree rotates after each insert to stay balanced, so inserting 1 to 30 in order keeps the height at 5 instead of 30 (proved in tests/tests.cpp). Losing a pog never removes a design from the album.",
		"ops": [["insert", "O(log n)"], ["contains", "O(log n)"]],
	},
	{
		"adt": "avl", "title": "How an AVL tree fixes a lean: a rotation",
		"trigger": "Inside every album stamp, when the left side of a node gets two levels taller than the right side, the tree does a right rotation. The left child becomes the new top of that part of the tree.",
		"file": "src/adt/avl.h", "anchor": "// Right rotation (fixes LL imbalance).", "count": 10,
		"focus": ["Node* x = y->left;", "x->right = y;", "y->left = t2;", "return x;"],
		"why": "Rotating moves one node up and one node down without breaking the sorted order, and only a few pointers change. Doing this after each insert keeps the tree balanced, so the height stays near log n.",
		"ops": [["insert", "O(log n), rebalances with rotations"]],
	},
	{
		"adt": "dll", "title": "Scrolling the store shelf in a circle",
		"trigger": "When you press the left or right arrow button on the Sari-Sari Store shelf, the shelf moves to the previous or next product. After the last product it wraps to the first one, and the other way round.",
		"file": "src/rules/store_rules.cpp", "anchor": "StoreShelf::StoreShelf() {", "count": 8,
		"focus": ["products_.insert_back", "products_.next()", "products_.prev()"],
		"why": "A shelf has no start or end, you just keep scrolling. In a circular doubly linked list the last node links back to the first, and each node links both ways, so next and prev wrap around in O(1) with no special case for the ends.",
		"ops": [["insert_back", "O(1)"], ["next", "O(1)"], ["prev", "O(1)"], ["current", "O(1)"], ["at_offset", "O(|k| mod n)"]],
	},
	{
		"adt": "array", "title": "The Bunot-Bunot board: 30 fixed papers",
		"trigger": "When the Bunot-Bunot board is made (the first time you visit, and again after all 30 papers are opened), the numbers 1 to 30 are written into a Fixed Array and shuffled. Each paper you open is marked in a second Fixed Array.",
		"file": "src/rules/bunot_rules.cpp", "anchor": "void BunotGame::new_board() {", "count": 14,
		"focus": ["board_.removed.fill(false)", "board_.numbers[i]", "board_.numbers[other]"],
		"why": "The board always has exactly 30 papers, so the size never changes and there is no need to grow. A Fixed Array gives O(1) access by slot number, and the shuffle just swaps two slots.",
		"ops": [["operator[]", "O(1)"], ["fill", "O(n)"], ["in_range", "O(1)"]],
	},
	{
		"adt": "array", "title": "Patintero checks who got tagged",
		"trigger": "On every tick of a Patintero match (the game timer calls step_tick), the rules loop over the 3 attackers (attackers_) and, for each one, over the 4 defenders (defenders_) to see who gets tagged. This is the inner loop over the defenders.",
		"file": "src/rules/patintero_rules.cpp", "anchor": "bool tagged = false;", "count": 13,
		"focus": ["defenders_[j]"],
		"why": "There are always 3 attackers and 4 defenders, so each group is a Fixed Array with a constant size. Looping over indexes is O(1) per access and never needs to grow or shrink.",
		"ops": [["operator[]", "O(1)"], ["in_bounds", "O(1)"]],
	},
]

var _root: String = ""


func _initialize() -> void:
	_root = ProjectSettings.globalize_path("res://").path_join("../src")
	var entries: Array[String] = []
	for spec: Dictionary in SPECS:
		var text: String = _entry_text(spec)
		if text.is_empty():
			quit(1)
			return
		entries.append(text)
	var content: String = _file_text(entries)
	if "--check" in OS.get_cmdline_user_args():
		quit(_check(entries, content))
		return
	var out: FileAccess = FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if out == null:
		printerr("Cannot write %s" % OUT_PATH)
		quit(1)
		return
	out.store_string(content)
	out.close()
	print("Wrote %d entries to %s" % [entries.size(), OUT_PATH])
	quit(0)


func _check(entries: Array[String], content: String) -> int:
	if not FileAccess.file_exists(OUT_PATH):
		printerr("Missing %s" % OUT_PATH)
		return 1
	var disk: String = FileAccess.get_file_as_string(OUT_PATH)
	if disk == content:
		print("OK: catalog matches src/ (%d entries)" % entries.size())
		return 0
	for i: int in range(entries.size()):
		if not disk.contains(entries[i]):
			printerr("MISMATCH: entry %d (%s: %s)" % [i, SPECS[i]["adt"], SPECS[i]["title"]])
	printerr("Catalog is out of date. Run the tool without --check to regenerate it.")
	return 1


func _file_text(entries: Array[String]) -> String:
	var text: String = "class_name AdtLabCatalog\nextends RefCounted\n"
	text += "## Generated by res://scripts/tools/extract_adt_snippets.gd. Do not edit by hand; run the tool.\n\n"
	text += "const ENTRIES: Array[Dictionary] = [\n"
	for e: String in entries:
		text += e
	return text + "]\n"


## Builds one catalog entry, or "" (after printing the reason) if the anchor is missing, not unique or too long.
func _entry_text(spec: Dictionary) -> String:
	var file: String = spec["file"]
	var src_path: String = _root.path_join(file.trim_prefix("src/"))
	if not FileAccess.file_exists(src_path):
		printerr("Missing source file %s" % file)
		return ""
	var lines: PackedStringArray = FileAccess.get_file_as_string(src_path).replace("\r", "").split("\n")
	var count: int = spec["count"]
	if count < MIN_LINES or count > MAX_LINES:
		printerr("%s: count %d is outside %d..%d" % [spec["title"], count, MIN_LINES, MAX_LINES])
		return ""
	var start: int = -1
	var hits: int = 0
	for i: int in range(lines.size()):
		if lines[i].contains(spec["anchor"]):
			hits += 1
			start = i
	if hits != 1 or start + count > lines.size():
		printerr("%s: anchor found %d times in %s (need exactly 1)" % [spec["title"], hits, file])
		return ""
	var code_lines: PackedStringArray = []
	var focus_lines: Array[int] = []
	for i: int in range(start, start + count):
		var line: String = lines[i].replace("\t", "    ")
		code_lines.append(line)
		for needle: String in spec["focus"]:
			if line.contains(needle):
				focus_lines.append(i + 1)
				break
	if focus_lines.is_empty():
		printerr("%s: no line contains any focus text" % spec["title"])
		return ""
	var t: String = "\t{\n"
	t += "\t\t\"adt\": %s,\n" % _q(spec["adt"])
	t += "\t\t\"title\": %s,\n" % _q(spec["title"])
	t += "\t\t\"trigger\": %s,\n" % _q(spec["trigger"])
	t += "\t\t\"file\": %s,\n" % _q(file)
	t += "\t\t\"first_line\": %d,\n" % (start + 1)
	t += "\t\t\"last_line\": %d,\n" % (start + count)
	t += "\t\t\"focus_lines\": %s,\n" % str(focus_lines)
	t += "\t\t\"code\": %s,\n" % _q("\n".join(code_lines))
	t += "\t\t\"why\": %s,\n" % _q(spec["why"])
	var ops: Array[String] = []
	for op: Array in spec["ops"]:
		ops.append("[%s, %s]" % [_q(op[0]), _q(op[1])])
	t += "\t\t\"ops\": [%s],\n" % ", ".join(ops)
	return t + "\t},\n"


## A GDScript string literal on one line.
func _q(s: String) -> String:
	return "\"" + s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n") + "\""
