class_name StreetBuildings
extends RefCounted
## Builds the ground, the closed street ends, the backdrop and every building on the -z side:
## the five spot buildings (bahay, store, shed, bench corner) and the neighbors. The house
## fronts stand on one line (StreetKit.FACADE_Z); the camera looks at them from +z.

const F: float = StreetKit.FACADE_Z
const S: float = StreetKit.SIDEWALK_TOP
const END_X: float = 21.8

var k: StreetKit
var _eave_shade: StandardMaterial3D = null
var _base_shade: StandardMaterial3D = null


func _init(kit: StreetKit) -> void:
	k = kit


func build(bahay_x: float, store_x: float, shed_x: float, bench_x: float) -> void:
	_ground()
	_ends()
	_backdrop()
	# Neighbors (4) and the videoke house, between and beyond the spot buildings.
	_house("House_1", -18.9, 4.0, Color("7fb3c8"), k.rusty, 2.8, true, -1.0)
	_house("House_2", -1.5, 3.6, Color("9cc58e"), k.zinc, 2.7, true, 1.0)
	_house("House_3", 7.0, 3.0, Color("e6d6a8"), k.rusty, 2.6, true, -1.0)
	_house("House_5", 20.0, 2.6, Color("d99a8f"), k.zinc, 2.8, true, 1.0)
	_bahay(bahay_x)
	_store(store_x)
	_karinderya(-10.0)
	_shed(shed_x)
	_bench_corner(bench_x)
	_wall_gap(12.6, 1.8)
	_videoke(16.0)


## Tropical tree chosen deterministically from the street seed (coconut, mango, or bamboo).
func tree(at: Vector3, size: float) -> void:
	var kind: int = k.rng.randi_range(0, 2)
	match kind:
		0:
			TreeKit.coconut_palm(k, at, size)
		1:
			TreeKit.mango_tree(k, at, size)
		_:
			TreeKit.bamboo_clump(k, at, size)


func bush(at: Vector3, size: float) -> void:
	TreeKit.banana_plant(k, at, size * 0.85)


# ---------------------------------------------------------------- ground and ends

func _ground() -> void:
	var ground_group: Node3D = k.begin_group("Ground")
	var grass: StandardMaterial3D = BlockKit.tiled(PixelTextures.grass())
	var dirt: StandardMaterial3D = BlockKit.tiled(PixelTextures.dirt())
	var sidewalk: StandardMaterial3D = BlockKit.tiled(PixelTextures.sidewalk())
	var drain: StandardMaterial3D = BlockKit.tiled(PixelTextures.drain())
	k.box(Vector3(130.0, 0.2, 70.0), Vector3(0.0, -0.15, -14.0), grass)
	k.box(Vector3(130.0, 0.1, 3.4), Vector3(0.0, -0.045, 6.8), dirt)
	k.box(Vector3(130.0, 0.1, 3.0), Vector3(0.0, -0.045, -8.2), dirt)
	k.box(Vector3(60.0, 0.3, 1.65), Vector3(0.0, -0.12, -2.375), sidewalk)
	k.box(Vector3(60.0, 0.3, 0.2), Vector3(0.0, -0.03, -1.45), k.curb)
	k.box(Vector3(60.0, 0.12, 0.35), Vector3(0.0, -0.08, -1.175), drain)
	k.box(Vector3(60.0, 0.2, 5.8), Vector3(0.0, -0.1, 1.9), k.concrete)
	k.box(Vector3(60.0, 0.3, 0.2), Vector3(0.0, -0.03, 4.9), k.curb)
	# Dashed centre line down the middle of the road.
	var dash: StandardMaterial3D = BlockKit.picture(PixelTextures.road_dash(), Vector2(21.0, 1.0))
	k.quad(Vector2(42.0, 1.0), Vector3(0.0, 0.012, 1.9), dash, Vector3(-90.0, 0.0, 0.0))
	# Cracked patches in the concrete.
	var cracked: StandardMaterial3D = BlockKit.tiled(PixelTextures.road_cracked(), Color(0.86, 0.86, 0.9))
	for at: Vector2 in [Vector2(-17.5, 0.2), Vector2(-16.5, 0.2), Vector2(-4.5, 3.4), Vector2(-3.5, 3.4),
			Vector2(0.5, 0.0), Vector2(8.5, 1.1), Vector2(9.5, 1.1), Vector2(18.5, 3.9)]:
		k.box(Vector3(1.0, 0.01, 1.0), Vector3(at.x, 0.004, at.y), cracked)
	_road_wear()
	_no_shadows(ground_group)
	k.end_group()


## Tyre tracks, oil drips, repairs and scuffs laid over the tiles so the road and sidewalk do not
## read as one repeated square.
func _road_wear() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	var road: Image = Image.create_empty(192, 92, false, Image.FORMAT_RGBA8)
	for track: int in [18, 34, 58, 74]:
		for x: int in range(192):
			for y: int in range(track - 3, track + 4):
				if rng.randf() < 0.75 - absf(y - track) * 0.18:
					road.set_pixel(x, y, Color(0.08, 0.06, 0.1, 0.12))
	for blot: int in range(34):
		var light: bool = blot % 3 == 0
		PixelPaint.ellipse(road, rng.randi_range(8, 183), rng.randi_range(6, 85), rng.randi_range(2, 8), rng.randi_range(1, 4),
			Color(1.0, 0.95, 0.85, 0.09) if light else Color(0.1, 0.07, 0.1, 0.13))
	for grit: int in range(280):
		road.set_pixel(rng.randi_range(0, 191), rng.randi_range(0, 91), Color(0.95, 0.9, 0.8, 0.16) if grit % 2 == 0 else Color(0.1, 0.08, 0.12, 0.3))
	k.quad(Vector2(60.0, 5.75), Vector3(0.0, 0.0106, 1.9), _decal(road, Vector2(5.0, 1.0)), Vector3(-90.0, 0.0, 0.0))
	var walk: Image = Image.create_empty(160, 26, false, Image.FORMAT_RGBA8)
	for blot: int in range(30):
		PixelPaint.ellipse(walk, rng.randi_range(5, 154), rng.randi_range(3, 22), rng.randi_range(1, 5), rng.randi_range(1, 3),
			Color(0.3, 0.18, 0.1, 0.13) if blot % 4 != 0 else Color(1.0, 0.96, 0.9, 0.14))
	k.quad(Vector2(60.0, 1.65), Vector3(0.0, 0.034, -2.375), _decal(walk, Vector2(6.0, 1.0)), Vector3(-90.0, 0.0, 0.0))


## Both ends of the street are shut: a hollow-block wall and a gate, trees behind.
func _ends() -> void:
	k.begin_group("Ends")
	for side: float in [-1.0, 1.0]:
		var x: float = side * END_X
		k.box(Vector3(0.4, 2.2, 15.0), Vector3(x, 1.1, -0.5), k.block)
		k.box(Vector3(0.6, 0.14, 15.2), Vector3(x, 2.27, -0.5), k.curb)
		for z: float in [-7.0, -3.0, 1.0, 5.0]:
			k.box(Vector3(0.6, 2.5, 0.5), Vector3(x, 1.25, z), k.curb)
		# An iron gate across the road, shut.
		for bar: int in range(14):
			k.box(Vector3(0.06, 2.0, 0.06), Vector3(x - side * 0.1, 1.0, -1.0 + bar * 0.4), k.iron)
		k.box(Vector3(0.08, 0.08, 5.6), Vector3(x - side * 0.1, 0.6, 1.8), k.iron)
		k.box(Vector3(0.08, 0.08, 5.6), Vector3(x - side * 0.1, 1.5, 1.8), k.iron)
		tree(Vector3(x + side * 2.6, 0.0, -0.6), 1.5)
		tree(Vector3(x + side * 3.4, 0.0, 3.6), 1.3)
		bush(Vector3(x + side * 0.9, 0.0, 6.0), 1.2)
		bush(Vector3(x + side * 1.0, 0.0, -7.6), 1.3)
	# West: a painted welcome board. East: the fiesta poster.
	k.quad(Vector2(1.6, 1.8), Vector3(-END_X + 0.22, 1.2, 4.0), BlockKit.picture(PixelTextures.bawal_sign()), Vector3(0.0, 90.0, 0.0))
	k.quad(Vector2(1.6, 1.8), Vector3(END_X - 0.22, 1.2, -4.0), BlockKit.picture(PixelTextures.fiesta_poster()), Vector3(0.0, -90.0, 0.0))
	k.end_group()


## The back neighbourhood behind the street: lots, roofs and hills, so nothing ends in empty sky.
func _backdrop() -> void:
	k.begin_group("Backdrop")
	var lots: StreetBacklot = StreetBacklot.new(k)
	k.root.add_child(lots)
	for index: int in range(15):
		# The draws stay in this order so every prop built after this keeps its place.
		var x: float = -41.0 + index * 6.0 + k.rng.randf_range(-0.6, 0.6)
		var z: float = -10.0 + k.rng.randf_range(-0.8, 0.5)
		var height: float = k.rng.randf_range(2.2, 3.4)
		lots.lot(index, x, z, height)
		tree(Vector3(x + lots.tree_offset(index), 0.0, -8.0 - k.rng.randf_range(0.0, 1.0)), 0.9 + k.rng.randf() * 0.4)
	lots.build_far()
	_no_shadows(k.end_group())


func _no_shadows(group: Node3D) -> void:
	for child: Node in group.get_children():
		if child is GeometryInstance3D:
			(child as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- shared house parts

## A see-through picture laid flat on a surface, for shade and wear.
func _decal(image: Image, repeat: Vector2 = Vector2.ONE) -> StandardMaterial3D:
	var material: StandardMaterial3D = BlockKit.picture(ImageTexture.create_from_image(image), repeat)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


## Stepped shade, darkest at the top (or the bottom when flipped).
func _shade_mat(flipped: bool) -> StandardMaterial3D:
	var image: Image = Image.create_empty(1, 8, false, Image.FORMAT_RGBA8)
	for y: int in range(8):
		var alpha: float = [0.46, 0.34, 0.24, 0.16, 0.1, 0.05, 0.0, 0.0][y]
		image.set_pixel(0, 7 - y if flipped else y, Color(0.12, 0.05, 0.16, alpha))
	return _decal(image)


## The soft dark under an eave and where the wall meets the ground, on a front at depth `z`.
func _wall_shade(x: float, width: float, top: float, z: float = F) -> void:
	if _eave_shade == null:
		_eave_shade = _shade_mat(false)
		_base_shade = _shade_mat(true)
	if top > 0.0:
		k.quad(Vector2(width, 0.75), Vector3(x, top - 0.375, z + 0.012), _eave_shade)
	k.quad(Vector2(width, 0.4), Vector3(x, S + 0.2, z + 0.045), _base_shade)

## A shed roof sloping down toward the street, with a fascia board along the front eave.
func _shed_roof(x: float, width: float, wall_h: float, material: Material, run: float = 4.1, rise: float = 0.9) -> void:
	var length: float = sqrt(run * run + rise * rise)
	var angle: float = rad_to_deg(atan2(rise, run))
	var front_z: float = F + 0.5
	k.box(Vector3(width + 0.5, 0.1, length), Vector3(x, wall_h + 0.05 + rise / 2.0, front_z - run / 2.0), material, Vector3(angle, 0.0, 0.0))
	k.box(Vector3(width + 0.5, 0.2, 0.07), Vector3(x, wall_h - 0.02, front_z), k.dark_wood)


func _door(x: float, height: float = 2.1) -> void:
	k.box(Vector3(1.3, 0.1, 0.45), Vector3(x, S + 0.05, F + 0.22), k.curb)
	k.box(Vector3(1.0, height, 0.1), Vector3(x, S + 0.1 + height / 2.0, F + 0.05), k.dark_wood)
	k.box(Vector3(0.78, height - 0.35, 0.05), Vector3(x, S + 0.1 + height / 2.0 - 0.05, F + 0.1), k.wood)
	k.cylinder(0.05, 0.07, Vector3(x + 0.3, S + 1.2, F + 0.15), k.chrome, Vector3(90.0, 0.0, 0.0))


## A plain neighbor: painted block walls, a door, a capiz window, a sloping yero roof.
func _house(group: String, x: float, width: float, paint: Color, roof: Material, height: float, lit: bool, door_side: float) -> void:
	k.begin_group(group)
	k.box(Vector3(width, height, 3.6), Vector3(x, height / 2.0, -5.0), k.painted(paint))
	k.box(Vector3(width + 0.06, 0.7, 3.66), Vector3(x, 0.35, -5.0), k.block)
	_shed_roof(x, width, height, roof)
	var door_x: float = x + door_side * (width / 2.0 - 0.9)
	_door(door_x)
	var window_x: float = x - door_side * (width / 2.0 - 1.15)
	k.window(window_x, 1.6, 1.5, 1.0, lit)
	_wall_shade(x, width, height - 0.1)
	_flower_box(window_x, 0.92, paint.lerp(PixelTextures.RED, 0.6))
	# A down pipe on the corner and a patched sheet on the roof, so no two roofs match.
	k.cylinder(0.04, height - 0.2, Vector3(x - door_side * (width / 2.0 - 0.1), height / 2.0, F + 0.07), k.iron)
	var patch: Material = k.zinc if roof == k.rusty else k.rusty
	var slope: float = rad_to_deg(atan2(0.9, 4.1))
	k.box(Vector3(0.9, 0.02, 1.3), Vector3(x + door_side * width * 0.18, height + 0.47, F - 1.3), patch, Vector3(slope, 0.0, 0.0))
	k.box(Vector3(width + 0.5, 0.06, 0.16), Vector3(x, height + 0.99, F - 3.55), k.zinc, Vector3(slope, 0.0, 0.0))
	k.end_group()


## Potted greens on the window sill.
func _flower_box(x: float, y: float, color: Color) -> void:
	k.box(Vector3(0.9, 0.14, 0.16), Vector3(x, y - 0.02, F + 0.2), BlockKit.flat(color.darkened(0.3)))
	for i: int in range(4):
		k.box(Vector3(0.18, 0.12 + 0.04 * (i % 2), 0.12), Vector3(x - 0.31 + i * 0.205, y + 0.11, F + 0.2), k.leaves)


# ---------------------------------------------------------------- spots

func _bahay(x: float) -> void:
	k.begin_group("BahayBuilding")
	var width: float = 5.0
	var depth: float = 3.6
	var height: float = 2.8
	k.box(Vector3(width, height, depth), Vector3(x, height / 2.0, -5.0), k.painted(Color("e8b9a0")))
	k.box(Vector3(width + 0.06, 0.8, depth + 0.06), Vector3(x, 0.4, -5.0), k.block)
	# Gable roof: two yero slopes meeting at a ridge, with the gable ends filled in.
	var run: float = 2.45
	var rise: float = 1.15
	var length: float = sqrt(run * run + rise * rise)
	var angle: float = rad_to_deg(atan2(rise, run))
	var eave_y: float = height + 0.02
	k.box(Vector3(width + 0.7, 0.09, length), Vector3(x, eave_y + rise / 2.0, -2.55 - run / 2.0), k.rusty, Vector3(angle, 0.0, 0.0))
	k.box(Vector3(width + 0.7, 0.09, length), Vector3(x, eave_y + rise / 2.0, -5.0 - run / 2.0), k.rusty, Vector3(-angle, 0.0, 0.0))
	k.box(Vector3(width + 0.76, 0.14, 0.22), Vector3(x, eave_y + rise + 0.03, -5.0), k.zinc)
	k.box(Vector3(width + 0.7, 0.16, 0.06), Vector3(x, height - 0.04, -2.55), k.dark_wood)
	for side: float in [-1.0, 1.0]:
		k.prism(Vector3(depth, 1.0, 0.1), Vector3(x + side * (width / 2.0 + 0.02), height + 0.5, -5.0), k.painted(Color("e8b9a0")), Vector3(0.0, 90.0, 0.0))
	# Porch: a raised slab and two posts under the eave.
	k.box(Vector3(width, 0.1, 0.9), Vector3(x, S + 0.05, F + 0.45), k.curb)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.14, height - 0.1, 0.14), Vector3(x + side * 2.3, S + 0.1 + (height - 0.1) / 2.0, -2.58), k.wood)
	# Door, house sign, capiz windows.
	var door_x: float = x - 1.3
	k.box(Vector3(1.0, 2.1, 0.1), Vector3(door_x, S + 0.1 + 1.05, F + 0.05), k.dark_wood)
	k.box(Vector3(0.78, 1.75, 0.05), Vector3(door_x, S + 0.1 + 1.0, F + 0.1), k.wood)
	k.cylinder(0.05, 0.07, Vector3(door_x + 0.3, S + 1.2, F + 0.15), k.chrome, Vector3(90.0, 0.0, 0.0))
	var plate: ImageTexture = PixelTextures.sign_plate("BAHAY", Color("f2e2b8"), Color("8a3a22"), Color("4a2a1a"), 2)
	k.quad(Vector2(1.5, 0.52), Vector3(door_x, 2.5, -2.47), k.sign_mat(plate, 0.3))
	k.window(x + 1.05, 1.6, 1.5, 1.0, true)
	k.window(x + 2.4 - 0.05, 1.6, 0.5, 1.0, false)
	_wall_shade(x, width, height - 0.1)
	_flower_box(x + 1.05, 0.92, PixelTextures.BLUE)
	k.lamp(Vector3(x + 1.9, 2.45, F + 0.2), 4.5, 1.5)
	# Doormat and a little hollow-block step down to the street.
	k.box(Vector3(0.9, 0.02, 0.5), Vector3(door_x, S + 0.11, F + 0.6), BlockKit.flat(PixelTextures.RED.darkened(0.3)))
	k.end_group()


func _store(x: float) -> void:
	k.begin_group("StoreBuilding")
	var width: float = 5.0
	var wall: StandardMaterial3D = k.painted(Color("ecc055"))
	var red: StandardMaterial3D = k.painted(Color("c23a2e"))
	k.box(Vector3(width, 3.2, 3.6), Vector3(x, 1.6, -5.0), wall)
	k.box(Vector3(width + 0.04, 0.85, 0.06), Vector3(x, 0.43 + 0.05, F + 0.03), k.painted(Color("3f8a62")))
	# False front: a red parapet carrying the painted SARI-SARI board.
	k.box(Vector3(width + 0.2, 1.1, 0.3), Vector3(x, 3.75, F - 0.05), red)
	var board: ImageTexture = PixelTextures.sign_plate("SARI-SARI", Color("f2e2b8"), Color("c23a2e"), Color("2a1a1a"), 2, "STORE")
	k.quad(Vector2(3.9, 1.0), Vector3(x, 3.75, F + 0.11), k.sign_mat(board, 0.4))
	_shed_roof_behind_parapet(x, width)
	# The window: an open frame, the shelves behind, an iron grille in front. Kept clear for the board.
	var win_x: float = x - 0.4
	var shelves: StandardMaterial3D = k.sign_mat(PixelTextures.store_shelves(), 0.7)
	k.quad(Vector2(2.8, 1.2), Vector3(win_x, 1.55, F + 0.03), shelves)
	k.box(Vector3(3.1, 0.14, 0.12), Vector3(win_x, 2.2, F + 0.05), k.dark_wood)
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.14, 1.32, 0.12), Vector3(win_x + side * 1.47, 1.55, F + 0.05), k.dark_wood)
	k.quad(Vector2(2.8, 1.2), Vector3(win_x, 1.55, F + 0.14), BlockKit.picture(PixelTextures.window_grille(), Vector2(2.8, 1.2)))
	# Counter ledge and its front panel; jars stand at the ends, the middle stays clear.
	k.box(Vector3(3.2, 0.1, 0.6), Vector3(win_x, 0.95, F + 0.3), k.dark_wood)
	k.box(Vector3(3.0, 0.78, 0.4), Vector3(win_x, 0.51, F + 0.22), k.wood)
	var jars: Array[Color] = [PixelTextures.RED, PixelTextures.YELLOW, PixelTextures.PINK]
	for index: int in range(3):
		for side: float in [-1.0, 1.0]:
			var jar_x: float = win_x + side * (1.18 - index * 0.2)
			k.cylinder(0.09, 0.24, Vector3(jar_x, 1.12, F + 0.35), BlockKit.flat(jars[index]))
			k.cylinder(0.06, 0.05, Vector3(jar_x, 1.27, F + 0.35), k.chrome)
	# Striped awning over the window, with a scalloped-looking valance.
	var stripes: StandardMaterial3D = BlockKit.picture(PixelTextures.awning_stripes(PixelTextures.RED, PixelTextures.CREAM), Vector2(3.0, 1.0))
	k.quad(Vector2(3.6, 1.1), Vector3(win_x, 2.78, F + 0.5), stripes, Vector3(-65.0, 0.0, 0.0))
	k.quad(Vector2(3.6, 0.22), Vector3(win_x, 2.46, F + 0.97), BlockKit.picture(PixelTextures.awning_stripes(PixelTextures.RED, PixelTextures.CREAM), Vector2(3.0, 1.0)))
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(0.05, 0.05, 0.9), Vector3(win_x + side * 1.75, 2.62, F + 0.5), k.iron, Vector3(25.0, 0.0, 0.0))
	# Door, poster, soda crates and a lamp.
	k.box(Vector3(0.9, 2.0, 0.1), Vector3(x + 1.95, S + 0.1 + 1.0, F + 0.05), k.dark_wood)
	k.quad(Vector2(0.55, 0.6), Vector3(x - 2.2, 2.0, F + 0.04), BlockKit.picture(PixelTextures.soda_poster()))
	for crate: int in range(3):
		var crate_color: Color = PixelTextures.RED if crate != 1 else PixelTextures.YELLOW
		k.box(Vector3(0.5, 0.32, 0.36), Vector3(x - 2.2, S + 0.16 + crate * 0.33, F + 0.3), BlockKit.flat(crate_color))
	k.lamp(Vector3(x + 1.95, 2.45, F + 0.2), 5.0, 1.6)
	_wall_shade(x, width, 3.2)
	k.end_group()


func _shed_roof_behind_parapet(x: float, width: float) -> void:
	k.box(Vector3(width + 0.3, 0.1, 3.4), Vector3(x, 3.5, -5.2), k.zinc, Vector3(9.5, 0.0, 0.0))


func _karinderya(x: float) -> void:
	k.begin_group("Karinderya")
	k.box(Vector3(2.6, 3.0, 2.4), Vector3(x, 1.5, -4.4), k.wood)
	k.box(Vector3(3.0, 0.08, 2.9), Vector3(x, 3.18, -4.5), k.zinc, Vector3(9.0, 0.0, 0.0))
	k.quad(Vector2(2.1, 1.0), Vector3(x, 1.5, F + 0.03), k.sign_mat(PixelTextures.store_shelves(), 0.6))
	k.box(Vector3(2.6, 0.08, 0.5), Vector3(x, 0.95, F + 0.3), k.dark_wood)
	k.box(Vector3(2.4, 0.78, 0.34), Vector3(x, 0.51, F + 0.2), k.dark_wood)
	var tarp: StandardMaterial3D = BlockKit.picture(PixelTextures.awning_stripes(PixelTextures.BLUE, PixelTextures.CREAM), Vector2(2.0, 1.0))
	k.quad(Vector2(2.8, 1.0), Vector3(x, 2.75, F + 0.45), tarp, Vector3(-65.0, 0.0, 0.0))
	var sign: ImageTexture = PixelTextures.sign_plate("KARINDERYA", Color("f2e2b8"), Color("2f5a9a"), Color("2a1a1a"))
	k.quad(Vector2(2.4, 0.56), Vector3(x, 3.32, F + 0.06), k.sign_mat(sign, 0.35))
	for pot: int in range(3):
		var pot_x: float = x - 0.8 + pot * 0.8
		k.cylinder(0.24, 0.26, Vector3(pot_x, 1.12, F + 0.32), k.chrome)
		k.cylinder(0.25, 0.04, Vector3(pot_x, 1.27, F + 0.32), k.iron)
	for stool: float in [-0.7, 0.8]:
		k.box(Vector3(0.32, 0.38, 0.32), Vector3(x + stool, S + 0.19, F + 1.25), k.wood)
	_wall_shade(x, 2.6, 0.0, F + 0.01)
	k.end_group()


func _shed(x: float) -> void:
	k.begin_group("ShedBuilding")
	var width: float = 5.4
	var back: StandardMaterial3D = k.painted(Color("a8c8a0"))
	# Back wall with posters, front slab, four posts, a yero roof and a painted fascia.
	k.box(Vector3(width, 2.8, 0.3), Vector3(x, 1.4, F - 0.15), back)
	k.quad(Vector2(0.9, 1.0), Vector3(x - 1.7, 1.55, F + 0.02), BlockKit.picture(PixelTextures.bawal_sign()))
	k.quad(Vector2(0.9, 1.0), Vector3(x + 1.9, 1.55, F + 0.02), BlockKit.picture(PixelTextures.fiesta_poster()))
	k.box(Vector3(width + 0.2, 0.1, 2.0), Vector3(x, S + 0.0, F + 1.0), k.curb)
	for px: float in [-2.55, 2.55]:
		for pz: float in [0.12, 1.75]:
			k.box(Vector3(0.16, 2.7, 0.16), Vector3(x + px, S + 1.35, F + pz), k.dark_wood)
	var rise: float = 0.45
	var run: float = 2.15
	var length: float = sqrt(run * run + rise * rise)
	k.box(Vector3(width + 0.6, 0.1, length), Vector3(x, 2.8 + rise / 2.0 + 0.0, F + 1.0), k.rusty, Vector3(rad_to_deg(atan2(rise, run)), 0.0, 0.0))
	k.box(Vector3(width + 0.5, 0.14, 0.1), Vector3(x, 2.72, F + 2.07), k.dark_wood)
	var fascia: ImageTexture = PixelTextures.sign_plate("WAITING SHED", Color("f2e2b8"), Color("2f5a9a"), Color("3a2a1a"), 2)
	k.quad(Vector2(4.8, 0.74), Vector3(x, 2.32, F + 2.12), k.sign_mat(fascia, 0.4))
	# Benches: a long one against the wall, a short one at the side.
	k.box(Vector3(4.4, 0.08, 0.45), Vector3(x, S + 0.45, F + 0.4), k.worn_wood)
	for leg: float in [-2.0, 0.0, 2.0]:
		k.box(Vector3(0.1, 0.4, 0.4), Vector3(x + leg, S + 0.2, F + 0.4), k.dark_wood)
	k.box(Vector3(0.45, 0.08, 1.2), Vector3(x - 2.4, S + 0.45, F + 1.2), k.worn_wood)
	k.box(Vector3(0.4, 0.4, 0.1), Vector3(x - 2.4, S + 0.2, F + 0.8), k.dark_wood)
	k.box(Vector3(0.4, 0.4, 0.1), Vector3(x - 2.4, S + 0.2, F + 1.6), k.dark_wood)
	k.lamp(Vector3(x, 2.4, F + 0.5), 5.0, 1.5)
	_wall_shade(x, width, 2.75)
	k.end_group()


func _bench_corner(x: float) -> void:
	k.begin_group("TambayanCorner")
	# A low hollow-block wall with a house standing taller behind it; the bench sits against the wall.
	k.box(Vector3(3.2, 1.9, 0.3), Vector3(x, 0.95, F - 0.15), k.block)
	k.box(Vector3(3.5, 0.12, 0.46), Vector3(x, 1.96, F - 0.15), k.curb)
	k.quad(Vector2(0.9, 1.0), Vector3(x - 0.9, 1.15, F + 0.02), BlockKit.picture(PixelTextures.soda_poster()))
	_wall_shade(x, 3.2, 1.9)
	k.box(Vector3(3.2, 3.5, 2.4), Vector3(x, 1.75, -5.6), k.painted(Color("e8b0b8")))
	k.box(Vector3(3.8, 0.1, 3.0), Vector3(x, 3.75, -5.4), k.rusty, Vector3(12.0, 0.0, 0.0))
	k.box(Vector3(1.2, 1.0, 0.1), Vector3(x + 0.3, 2.75, -4.38), k.dark_wood)
	k.quad(Vector2(1.0, 0.8), Vector3(x + 0.3, 2.75, -4.32), k.capiz_dark)
	# The tambayan bench: worn planks with gaps, a leaning backrest, crooked legs.
	k.box(Vector3(1.9, 0.05, 0.16), Vector3(x, S + 0.48, F + 0.55), k.worn_wood)
	k.box(Vector3(1.9, 0.05, 0.16), Vector3(x, S + 0.49, F + 0.4), k.worn_wood, Vector3(0.0, 0.0, 1.0))
	k.box(Vector3(1.9, 0.05, 0.16), Vector3(x, S + 0.48, F + 0.25), k.worn_wood)
	k.box(Vector3(1.9, 0.14, 0.04), Vector3(x, S + 0.75, F + 0.13), k.worn_wood, Vector3(-8.0, 0.0, 0.0))
	k.box(Vector3(1.9, 0.14, 0.04), Vector3(x, S + 0.95, F + 0.14), k.dark_wood, Vector3(-8.0, 0.0, 0.0))
	for leg_x: float in [-0.8, 0.8]:
		k.box(Vector3(0.09, 0.46, 0.09), Vector3(x + leg_x, S + 0.23, F + 0.6), k.dark_wood)
		k.box(Vector3(0.09, 0.9, 0.09), Vector3(x + leg_x, S + 0.45, F + 0.1), k.dark_wood, Vector3(-6.0, 0.0, 0.0))
	# A few bottle caps on the seat, so people clearly sit here.
	for cap: int in range(3):
		k.cylinder(0.04, 0.012, Vector3(x - 0.5 + cap * 0.45, S + 0.52, F + 0.4), BlockKit.flat([PixelTextures.RED, PixelTextures.YELLOW, PixelTextures.ZINC][cap]))
	k.end_group()


## A block wall closing the gap between the bench corner and the videoke house.
func _wall_gap(x: float, width: float) -> void:
	k.begin_group("WallGap")
	k.box(Vector3(width, 1.9, 0.3), Vector3(x, 0.95, F - 0.15), k.block)
	k.box(Vector3(width + 0.3, 0.12, 0.46), Vector3(x, 1.96, F - 0.15), k.curb)
	_wall_shade(x, width, 1.9)
	k.end_group()


func _videoke(x: float) -> void:
	k.begin_group("VideokeHouse")
	var width: float = 5.0
	k.box(Vector3(width, 3.0, 3.6), Vector3(x, 1.5, -5.0), k.painted(Color("7a5aa0")))
	k.box(Vector3(width + 0.06, 0.7, 3.66), Vector3(x, 0.35, -5.0), k.block)
	_shed_roof(x, width, 3.0, BlockKit.tiled(PixelTextures.yero_fresh(), Color(0.7, 0.8, 1.0)))
	# The screen window: dark by day, magenta and cyan at night. Speakers on both sides.
	var screen: StandardMaterial3D = k.bulb(Color("ff50c8"), 2.2, Color("2a2048"))
	var cyan: StandardMaterial3D = k.bulb(Color("40e0ff"), 2.4, Color("203050"))
	k.box(Vector3(2.5, 1.3, 0.1), Vector3(x, 1.5, F + 0.04), k.dark_wood)
	k.quad(Vector2(2.3, 1.1), Vector3(x, 1.5, F + 0.1), screen)
	k.quad(Vector2(2.3, 0.3), Vector3(x, 1.2, F + 0.11), cyan)
	k.box(Vector3(0.55, 1.0, 0.4), Vector3(x + 1.9, S + 0.8, F + 0.2), k.black)
	k.cylinder(0.2, 0.05, Vector3(x + 1.9, S + 0.5, F + 0.42), k.iron, Vector3(90.0, 0.0, 0.0))
	k.cylinder(0.1, 0.05, Vector3(x + 1.9, S + 1.05, F + 0.42), k.iron, Vector3(90.0, 0.0, 0.0))
	var sign: ImageTexture = PixelTextures.sign_plate("VIDEOKE", Color("221c26"), Color("ff7ad0"), Color("ffe070"), 2)
	k.quad(Vector2(2.3, 0.6), Vector3(x, 2.5, F + 0.06), k.sign_mat(sign, 1.2))
	_door(x - 1.95)
	_wall_shade(x, width, 2.9)
	k.end_group()
