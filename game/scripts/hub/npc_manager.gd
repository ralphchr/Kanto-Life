class_name NpcManager
extends Node3D
## Spawns and schedules the 7 neighborhood NPCs with daily routines keyed to KantoGameState clock.
## All waypoints and schedules live in SCHEDULES below for easy tuning. Visual and audio only.

const STREET_BOUNDS: Rect2 = Rect2(-17.0, -2.4, 36.0, 5.8)

## Schedule entries:
##   id: PixelSprites.preset_look key
##   speed: walk speed in world units/s
##   home: doorway position where NPC walks & hides at night
##   shelter: nearest awning/roof spot used during rain
##   lines: occasional English speech bubble lines
##   schedule: array of {from, to, waypoints, idle, pause}
const SCHEDULES: Array[Dictionary] = [
	{
		"id": &"aling_nena",
		"speed": 1.25,
		"home": Vector3(-14.0, 0.0, -2.1),
		"shelter": Vector3(-6.2, 0.0, -1.9),
		"lines": ["Good morning!", "Fresh snacks, step right up!", "Store is open till dusk."],
		"schedule": [
			{"from": 0.0, "to": 0.55, "waypoints": [Vector3(-6.4, 0.0, -1.8), Vector3(-5.2, 0.0, -1.8)], "idle": &"sweep", "pause": 3.5},
			{"from": 0.55, "to": 1.0, "waypoints": [Vector3(-6.0, 0.0, -1.8)], "idle": &"look", "pause": 3.0},
		],
	},
	{
		"id": &"mang_tonyo",
		"speed": 1.4,
		"home": Vector3(-14.0, 0.0, -2.1),
		"shelter": Vector3(2.8, 0.0, -1.9),
		"lines": ["Careful, {rival} is looking for you.", "Need a ride later?", "Sure is warm out today."],
		"schedule": [
			{"from": 0.0, "to": 0.45, "waypoints": [Vector3(2.2, 0.0, -1.6), Vector3(-1.5, 0.0, -1.6)], "idle": &"wave", "pause": 3.2},
			{"from": 0.45, "to": 1.0, "waypoints": [Vector3(3.0, 0.0, -1.7), Vector3(4.5, 0.0, -1.7)], "idle": &"look", "pause": 3.5},
		],
	},
	{
		"id": &"kite_kid",
		"speed": 1.75,
		"home": Vector3(-13.8, 0.0, -2.1),
		"shelter": Vector3(3.2, 0.0, -1.9),
		"lines": ["Race you to the court!", "Watch me dodge!", "One more round!"],
		"schedule": [
			{"from": 0.0, "to": 0.25, "waypoints": [Vector3(-10.5, 0.0, 1.4), Vector3(-4.0, 0.0, 1.5)], "idle": &"wave", "pause": 1.8},
			{"from": 0.25, "to": 0.78, "waypoints": [Vector3(13.5, 0.0, 1.4), Vector3(17.5, 0.0, 1.8)], "idle": &"look", "pause": 1.4},
			{"from": 0.78, "to": 1.0, "waypoints": [Vector3(-11.5, 0.0, -1.6)], "idle": &"look", "pause": 2.5},
		],
	},
	{
		"id": &"customer_0",
		"speed": 1.65,
		"home": Vector3(-14.2, 0.0, -2.1),
		"shelter": Vector3(-5.8, 0.0, -1.9),
		"lines": ["School's out!", "Let's play Patintero!", "Time to head home soon."],
		"schedule": [
			{"from": 0.0, "to": 0.25, "waypoints": [Vector3(-11.8, 0.0, -1.6), Vector3(-8.5, 0.0, 1.2)], "idle": &"look", "pause": 2.2},
			{"from": 0.25, "to": 0.78, "waypoints": [Vector3(12.2, 0.0, 1.8), Vector3(15.8, 0.0, 1.2)], "idle": &"wave", "pause": 1.6},
			{"from": 0.78, "to": 1.0, "waypoints": [Vector3(-12.5, 0.0, -1.7)], "idle": &"look", "pause": 2.5},
		],
	},
	{
		"id": &"lola",
		"speed": 0.95,
		"home": Vector3(-14.0, 0.0, -2.1),
		"shelter": Vector3(9.8, 0.0, -1.9),
		"lines": ["Good morning!", "Slow down and enjoy the breeze.", "Don't stay out too late, dear."],
		"schedule": [
			{"from": 0.0, "to": 0.30, "waypoints": [Vector3(-12.8, 0.0, -1.7), Vector3(-10.5, 0.0, -1.7)], "idle": &"look", "pause": 3.5},
			{"from": 0.30, "to": 0.80, "waypoints": [Vector3(10.2, 0.0, -1.6)], "idle": &"sit", "pause": 5.0},
			{"from": 0.80, "to": 1.0, "waypoints": [Vector3(-13.2, 0.0, -1.8)], "idle": &"look", "pause": 3.0},
		],
	},
	{
		"id": &"jogger",
		"speed": 1.6,
		"home": Vector3(16.0, 0.0, -2.1),
		"shelter": Vector3(9.6, 0.0, -1.9),
		"lines": ["Winner stays on the court!", "Check out this dribble.", "Nice afternoon for hoops."],
		"schedule": [
			{"from": 0.0, "to": 0.80, "waypoints": [Vector3(11.0, 0.0, 0.8), Vector3(15.2, 0.0, 0.9)], "idle": &"bounce", "pause": 3.2},
			{"from": 0.80, "to": 1.0, "waypoints": [Vector3(11.4, 0.0, -1.6)], "idle": &"look", "pause": 3.0},
		],
	},
	{
		"id": &"vendor",
		"speed": 1.2,
		"home": Vector3(-14.5, 0.0, -2.1),
		"shelter": Vector3(-5.5, 0.0, -1.9),
		"lines": ["Ice candy, ice candy!", "Cold mango and chocolate!", "Good morning!"],
		"schedule": [
			{"from": 0.0, "to": 0.82, "waypoints": [Vector3(-9.0, 0.0, 1.1), Vector3(-1.0, 0.0, 1.1), Vector3(7.5, 0.0, 1.1)], "idle": &"wave", "pause": 2.4},
			{"from": 0.82, "to": 1.0, "waypoints": [Vector3(-10.0, 0.0, -1.6)], "idle": &"look", "pause": 3.0},
		],
	},
	{
		"id": &"cg",
		"speed": 1.45,
		"home": Vector3(-13.5, 0.0, -2.1),
		"shelter": Vector3(2.4, 0.0, -1.9),
		"lines": ["Merry Christmas, kanto!", "Check out the parols tonight!", "Anyone up for pogs?"],
		"schedule": [
			{"from": 0.0, "to": 0.50, "waypoints": [Vector3(-2.5, 0.0, -1.6), Vector3(1.8, 0.0, -1.6)], "idle": &"wave", "pause": 2.8},
			{"from": 0.50, "to": 1.0, "waypoints": [Vector3(-4.2, 0.0, 0.9), Vector3(3.4, 0.0, 0.9)], "idle": &"wave", "pause": 2.5},
		],
	},
]

var _npcs: Array[RoutineNpc] = []


func _ready() -> void:
	for cfg: Dictionary in SCHEDULES:
		var entry: Dictionary = cfg.duplicate(true)
		var raw_lines: Array = entry.get("lines", [])
		var resolved_lines: Array = []
		for line: Variant in raw_lines:
			var text: String = String(line)
			if text.contains("{rival}"):
				text = text.replace("{rival}", NamePool.pick_one())
			resolved_lines.append(text)
		entry["lines"] = resolved_lines
		var npc: RoutineNpc = RoutineNpc.new()
		npc.setup(entry, STREET_BOUNDS)
		add_child(npc)
		_npcs.append(npc)


func update_clock(time_of_day: float, is_night: bool) -> void:
	for npc: RoutineNpc in _npcs:
		npc.apply_time_of_day(time_of_day, is_night)


func update_availability(game_state: Object) -> void:
	if game_state == null:
		return
	for npc: RoutineNpc in _npcs:
		var query_id: String = String(npc.npc_id)
		if npc.npc_id == &"kite_kid" or npc.npc_id == &"customer_0":
			query_id = "court"
		if query_id == "aling_nena" or query_id == "court":
			var avail: bool = bool(game_state.call("is_npc_available", query_id))
			npc.visible = avail
			npc.set_process(avail)


func set_shelter(on: bool) -> void:
	for npc: RoutineNpc in _npcs:
		npc.set_shelter(on)
