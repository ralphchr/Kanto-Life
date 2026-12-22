class_name NamePool
extends RefCounted
## Classmate names pool used for Pogs rivals, Sari-Sari Store customers, and street NPC lines.

const NAMES: Array[String] = [
	"CG", "Alyanna", "Zach", "Axel", "Azi", "Bj", "Carina",
	"Dave", "Evah", "Fred", "Drei", "Josh", "Justin", "Kevin",
	"Lester", "Myca", "Neiljan", "Ralph", "Rover", "Ruben", "Sefie",
	"Shakira", "Shawn", "Soami", "Vince", "Windell", "Yesha", "Zhea",
]

## The ids the rules use for the 3 rival slots. The player only ever sees the names picked for them.
const RIVAL_IDS: Array[StringName] = [&"buboy", &"tisoy", &"ineng"]

static var _rng: RandomNumberGenerator = null
static var _rivals: Array[String] = []


static func _get_rng() -> RandomNumberGenerator:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	return _rng


## Returns `count` distinct names via a Fisher-Yates shuffle of a copy of NAMES.
static func pick_distinct(count: int) -> Array[String]:
	var pool: Array[String] = NAMES.duplicate()
	var rng: RandomNumberGenerator = _get_rng()
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var n: int = clampi(count, 0, pool.size())
	var out: Array[String] = []
	for i: int in range(n):
		out.append(pool[i])
	return out


## Returns one name from NAMES, avoiding names in `exclude` when possible.
static func pick_one(exclude: Array[String] = []) -> String:
	var candidates: Array[String] = []
	for entry: String in NAMES:
		if not exclude.has(entry):
			candidates.append(entry)
	if candidates.is_empty():
		candidates = NAMES.duplicate()
	var rng: RandomNumberGenerator = _get_rng()
	return candidates[rng.randi_range(0, candidates.size() - 1)]


## Returns the current 3 distinct rival names; lazily initializes via reroll_rivals().
static func rival_names() -> Array[String]:
	if _rivals.size() != 3:
		return reroll_rivals()
	return _rivals.duplicate()


## The name the player knows a rival by.
static func rival_name(id: StringName) -> String:
	return rival_names()[RIVAL_IDS.find(id)]


## Picks 3 fresh distinct names from NAMES for the 3 Pogs rival slots.
static func reroll_rivals() -> Array[String]:
	_rivals = pick_distinct(3)
	return _rivals.duplicate()
