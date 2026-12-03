class_name AudioBuses
extends RefCounted
## Four mixing buses (Music, SFX, Ambient, UI) created in code and routed to Master, so volume sliders can work
## without editing project.godot. Players pick their bus with bus_for_id(); call ensure() before first use
## (bus_for_id() does it for you).

const MUSIC: StringName = &"Music"
const SFX: StringName = &"SFX"
const AMBIENT: StringName = &"Ambient"
const UI: StringName = &"UI"
const ALL: Array[StringName] = [MUSIC, SFX, AMBIENT, UI]


## Creates the buses once. Safe to call many times.
static func ensure() -> void:
	for bus_name: StringName in ALL:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")


## Which bus a sound or music id belongs to: bgm_* Music, amb_* Ambient, ui_* UI, everything else SFX.
static func bus_for_id(id: StringName) -> StringName:
	ensure()
	var text: String = String(id)
	if text.begins_with("bgm_"):
		return MUSIC
	if text.begins_with("amb_"):
		return AMBIENT
	if text.begins_with("ui_"):
		return UI
	return SFX


## Volume of a bus (or &"Master") as 0.0 (silent) to 1.0 (full).
static func get_volume_linear(bus_name: StringName) -> float:
	ensure()
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1 or AudioServer.is_bus_mute(index):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(index))


## Sets a bus volume from 0.0 to 1.0; 0.0 mutes it.
static func set_volume_linear(bus_name: StringName, value: float) -> void:
	ensure()
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	var v: float = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_mute(index, v <= 0.0001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(v, 0.0001)))
