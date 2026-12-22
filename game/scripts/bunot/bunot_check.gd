extends SceneTree
## Integration check: real C++ session, screen signals and reveal animations.

const SCREEN: PackedScene = preload("res://scenes/bunot/bunot_screen.tscn")
var _failures: int = 0
var _closed_count: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		push_error(label)


func _on_closed() -> void:
	_closed_count += 1


func _run() -> void:
	Engine.time_scale = 40.0
	UiSettings.load_and_apply()
	UiSettings.tutorials_seen["bunot"] = true  # the first-time tutorial pauses the tree, and nobody is here to close it
	var gs: Object = ClassDB.instantiate(&"KantoGameState")
	var save: Dictionary = gs.call("export_save")
	save["pesos"] = 1000
	_check(bool(gs.call("import_save", save)), "Bunot check prepares funded shared state")
	var unready: Object = ClassDB.instantiate(&"BunotSession")
	var rejected: Dictionary = unready.call("draw", 0)
	_check(not bool(rejected["ok"]), "Unconfigured session rejects draws safely")
	var screen: Control = SCREEN.instantiate()
	screen.call("set_game_state", gs)
	screen.connect("closed", _on_closed)
	root.add_child(screen)
	await process_frame
	var view: Control = screen.get_node("BunotView")
	var session: Object = screen.get("_session")
	_check(int(session.call("ticket_price")) == 5, "Screen connects to P5 C++ session")
	var expected: Array[int] = [10, 8, 5, 4, 2, 1]
	var prizes: Array = session.call("get_prize_list")
	var counts_ok: bool = prizes.size() == 6
	for i: int in range(prizes.size()):
		counts_ok = counts_ok and int(prizes[i]["remaining"]) == expected[i]
	_check(counts_ok, "Session exposes the exact six prize counts")
	var seen: Dictionary = {}
	var counts: Dictionary = {}
	var first_legendary: int = 0
	for slot: int in range(30):
		view.emit_signal("slot_pressed", slot)
		if slot == 0:
			view.emit_signal("slot_pressed", 1)
			var removed_during_reveal: Array = session.call("get_removed_slots")
			_check(removed_during_reveal.size() == 1, "Controller blocks repeated clicks during a reveal")
		var result: Dictionary = await Signal(screen, &"draw_finished")
		_check(bool(result["ok"]), "Screen draw %d completes a real reveal" % (slot + 1))
		var number: int = int(result["number"])
		_check(not seen.has(number), "Screen reveals a previously unopened number")
		seen[number] = true
		var prize_id: StringName = StringName(result["prize_id"])
		counts[prize_id] = int(counts.get(prize_id, 0)) + 1
		if prize_id == &"legendary_pog":
			first_legendary = int(result["design_ids"][0])
		_check(bool(view.get("_card").visible), "Prize card stays visible until dismissed")
		_check(int(view.get("_shown_pesos")) == int(gs.call("get_pesos")),
			"Screen refreshes pesos from the shared state")
		if slot == 29:
			_check(bool(result["new_board"]) and int(session.call("get_board_number")) == 2,
				"Thirtieth reveal renews the C++ board")
			_check(not bool(view.get("_ribbon").visible), "New-board ribbon waits until the last prize is dismissed")
		view.call("_on_again")
		await process_frame
		while bool(screen.get("_busy")):
			await process_frame
		_check(not bool(view.get("_card").visible), "Draw Again closes the prize card")
	var ids: Array[StringName] = [&"nothing", &"candy", &"peso5", &"blind_pack", &"rare_pog", &"legendary_pog"]
	var distribution_ok: bool = seen.size() == 30
	for i: int in range(ids.size()):
		distribution_ok = distribution_ok and int(counts.get(ids[i], 0)) == expected[i]
	_check(distribution_ok, "Screen completes one board with all 30 numbers and exact prizes")
	var after: Dictionary = gs.call("export_save")
	var candy: int = 0
	for entry: Dictionary in after["items"]:
		if entry["id"] == "candy":
			candy = int(entry["qty"])
	_check(int(after["pesos"]) == 875 and candy == 8 and after["bag"].size() == 25,
		"One board awards all cash, candy and 15 pogs to shared state")
	var removed: Array = session.call("get_removed_slots")
	_check(removed.is_empty(), "New board displays all 30 papers again")
	# Exercise the second board through the binding; C++ tests cover all its draws too.
	var second_legendary: int = 0
	for slot: int in range(30):
		var result: Dictionary = session.call("draw", slot)
		if StringName(result["prize_id"]) == &"legendary_pog":
			second_legendary = int(result["design_ids"][0])
	_check(first_legendary == 29 and second_legendary == 30, "Session alternates legendary designs across boards")
	view.emit_signal("leave_pressed")
	_check(_closed_count == 1, "Leave emits the controller's closed signal")
	screen.free()
	# Reopening must retain the current board instead of giving thirty free resets.
	var previous: Dictionary = session.call("draw", 0)
	var reopened: Object = ClassDB.instantiate(&"BunotSession")
	reopened.call("setup", gs, 999)
	var duplicate: Dictionary = reopened.call("draw", 0)
	_check(bool(previous["ok"]) and not bool(duplicate["ok"]), "New session preserves removed slots for the same player")
	var poor: Object = ClassDB.instantiate(&"KantoGameState")
	save = poor.call("export_save")
	save["pesos"] = 0
	poor.call("import_save", save)
	var poor_screen: Control = SCREEN.instantiate()
	poor_screen.call("set_game_state", poor)
	root.add_child(poor_screen)
	await process_frame
	var poor_view: Control = poor_screen.get_node("BunotView")
	poor_view.emit_signal("slot_pressed", 0)
	_check(String(poor_view.get("_toast_label").text) == "Not enough pesos." and
		not bool(poor_view.get("_card").visible), "Unaffordable draw shows an English error without a reveal")
	poor_screen.free()
	Engine.time_scale = 1.0
	print("BUNOT CHECK: ", _failures, " failures")
	quit(0 if _failures == 0 else 1)
