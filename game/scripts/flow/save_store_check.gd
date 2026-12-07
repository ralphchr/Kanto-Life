# Run in an isolated test project; refuses to overwrite an existing save.
extends SceneTree

const Store = preload("res://scripts/flow/save_store.gd")


func _initialize() -> void:
	# Refuse to overwrite an existing player save.
	if Store.exists():
		push_error("Use an empty user-data directory for the save check.")
		quit(1)
		return
	var original: Object = ClassDB.instantiate("KantoGameState")
	var restored: Object = ClassDB.instantiate("KantoGameState")
	var busy: Dictionary = original.call("export_save")
	busy["pesos"] = 123
	busy["items"] = [{"id": "candy", "qty": 7}, {"id": "ice_candy", "qty": 2}]
	busy["buffs"] = [true, true]
	busy["patintero_wins_today"] = 2
	if not bool(original.call("import_save", busy)):
		push_error("Could not prepare a busy state.")
		quit(1)
		return
	original.call("sleep_to_dawn")
	original.call("advance_time", 20.0)
	if not Store.save(original) or not Store.load_into(restored):
		push_error("Save round trip failed.")
		quit(1)
		return
	if JSON.stringify(original.call("export_save")) != JSON.stringify(restored.call("export_save")):
		push_error("Restored state differs.")
		quit(1)
		return
	var before: String = JSON.stringify(restored.call("export_save"))
	var invalid: Dictionary = restored.call("export_save")
	invalid["pesos"] = "123"
	if bool(restored.call("import_save", invalid)):
		push_error("String wallet value was accepted.")
		quit(1)
		return
	invalid = restored.call("export_save")
	invalid["pesos"] = 1.5
	if bool(restored.call("import_save", invalid)):
		push_error("Fractional wallet value was accepted.")
		quit(1)
		return
	var file: FileAccess = FileAccess.open(Store.SAVE_PATH, FileAccess.WRITE)
	file.store_string("{broken JSON")
	file.close()
	if Store.load_into(restored) or not FileAccess.file_exists(Store.BACKUP_PATH):
		push_error("Broken save was not rejected and backed up.")
		quit(1)
		return
	if JSON.stringify(restored.call("export_save")) != before:
		push_error("Broken save changed the live state.")
		quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Store.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Store.BACKUP_PATH))
	print("PASS: save/load, broken-file backup, and unchanged state")
	quit(0)
