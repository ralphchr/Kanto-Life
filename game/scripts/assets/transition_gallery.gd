extends Control
## Demo for TransitionFx: one button per kind, each plays in -> (scene switch point) -> out with a splash.
## The backdrop swaps color at `midpoint` to show where a scene change would go.

const SPLASHES: Dictionary = {
	&"flash": "Buboy challenges you!",
	&"iris": "Gabi na!",
	&"stripes": "Bagong araw!",
	&"fade": "",
}

var fx: TransitionFx
var _bg: ColorRect
var _flip: bool = false
var _status: Label


func _ready() -> void:
	KitTheme.apply(self)
	_bg = ColorRect.new()
	_bg.color = Color("3aa6a0")
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	var scene_label: Label = Label.new()
	scene_label.text = "SCENE"
	scene_label.theme_type_variation = &"Title"
	scene_label.add_theme_font_size_override("font_size", 120)
	scene_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	scene_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scene_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(scene_label)
	var col: VBoxContainer = VBoxContainer.new()
	col.position = Vector2(40, 200)
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	for kind: StringName in TransitionFx.KINDS:
		var b: KitMenuButton = KitMenuButton.new()
		b.text = String(kind)
		b.tone = &"orange"
		b.pressed.connect(func() -> void: play(kind))
		col.add_child(b)
	_status = Label.new()
	_status.text = "pick a transition"
	_status.theme_type_variation = &"OnDark"
	_status.position = Vector2(40, 650)
	add_child(_status)
	fx = TransitionFx.new()
	add_child(fx)
	fx.midpoint.connect(func() -> void:
		_flip = not _flip
		_bg.color = Color("f08a4b") if _flip else Color("3aa6a0")
		_status.text = "midpoint: switch scene now")


func play(kind: StringName) -> void:
	if fx.is_busy():
		return
	_status.text = "playing %s" % kind
	await fx.play_full(kind, String(SPLASHES.get(kind, "")))
	_status.text = "finished (%s)" % kind
