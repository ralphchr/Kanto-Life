class_name SaveStore
extends RefCounted

const SAVE_PATH: String = "user://save.json"
const TEMP_PATH: String = "user://save.json.tmp"
const BACKUP_PATH: String = "user://save.json.broken"

static var pending_load: bool = false


static func exists() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func save(gs: Object) -> bool:
	if gs == null or not gs.has_method("export_save"):
		return false
	var data: Dictionary = gs.call("export_save")
	var file: FileAccess = FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return false
	return DirAccess.rename_absolute(
		ProjectSettings.globalize_path(TEMP_PATH), ProjectSettings.globalize_path(SAVE_PATH)
	) == OK


static func load_into(gs: Object) -> bool:
	if gs == null or not gs.has_method("import_save") or not exists():
		return false
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var contents: String = file.get_as_text()
	var read_error: Error = file.get_error()
	file.close()
	if read_error != OK:
		return false
	var parser: JSON = JSON.new()
	if parser.parse(contents) != OK or not (parser.data is Dictionary):
		_backup_broken_file()
		return false
	var data: Dictionary = parser.data
	if not bool(gs.call("import_save", data)):
		_backup_broken_file()
		return false
	return true


static func _backup_broken_file() -> void:
	# Preserve the original bytes before the next autosave can replace them.
	DirAccess.copy_absolute(
		ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(BACKUP_PATH)
	)
