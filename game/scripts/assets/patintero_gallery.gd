extends Control
## Review screen: every Patintero asset with its name. Scroll with the mouse wheel.

const Art := preload("res://scripts/art/patintero_art.gd")

var _scroll: ScrollContainer
var _body: VBoxContainer


func _ready() -> void:
	KantoTheme.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg: Panel = Panel.new()
	bg.add_theme_stylebox_override("panel", KantoTheme.checker_bg())
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	_scroll.add_child(margin)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	margin.add_child(_body)
	var title: Label = Label.new()
	title.text = "PATINTERO ASSETS"
	title.theme_type_variation = &"OnBar"
	_body.add_child(title)
	_build_tiles()
	_build_court()
	_build_sprites()
	_build_effects()
	_build_hud()
	_build_cards()


## Scroll to a pixel offset (used by screenshot scripts).
func scroll_to(y: int) -> void:
	_scroll.scroll_vertical = y


func _section(name_text: String) -> HFlowContainer:
	var head: Label = Label.new()
	head.text = name_text
	head.theme_type_variation = &"OnBar"
	head.add_theme_font_size_override("font_size", 32)
	_body.add_child(head)
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"Dark"
	_body.add_child(panel)
	var flow: HFlowContainer = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	panel.add_child(flow)
	return flow


func _item(tex: Texture2D, label_text: String, scale: int = 1, bg: Color = Color("77726e")) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var holder: PanelContainer = PanelContainer.new()
	holder.add_theme_stylebox_override("panel", KantoTheme.flat(bg, KantoTheme.INK, 2, 2))
	var rect: TextureRect = TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = tex.get_size() * scale
	holder.add_child(rect)
	box.add_child(holder)
	var l: Label = Label.new()
	l.text = label_text
	l.theme_type_variation = &"OnDark"
	l.add_theme_font_size_override("font_size", 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box


func _build_tiles() -> void:
	var flow: HFlowContainer = _section("COURT TILES (32x32, shown 2x)")
	for kind: StringName in Art.tile_names():
		flow.add_child(_item(Art.tile(kind, true), String(kind), 2))


func _build_court() -> void:
	var flow: HFlowContainer = _section("COURT_TEXTURE(7, 13, [3, 6, 9], 3) = 224x416")
	flow.add_child(_item(Art.court_texture(7, 13, [3, 6, 9], 3), "7 x 13", 1))
	flow.add_child(_item(Art.court_texture(5, 9, [2, 4, 6], 2), "5 x 9 [2,4,6] c2", 1))
	flow.add_child(_item(Art.backdrop_tile(), "backdrop_tile", 2))


func _build_sprites() -> void:
	for team: StringName in [&"attacker", &"defender"]:
		var flow: HFlowContainer = _section("%s: character_frames(team, 0..%d), 24x24, shown 2x" % [String(team).to_upper(), Art.variation_count(team) - 1])
		var frames: SpriteFrames = Art.character_frames(team, 0)
		for dir: StringName in Art.DIRS:
			for kind: String in ["idle", "walk", "crossing"]:
				var anim: StringName = StringName("%s_%s" % [kind, dir])
				var strip: HBoxContainer = HBoxContainer.new()
				strip.add_theme_constant_override("separation", 2)
				for f: int in range(frames.get_frame_count(anim)):
					strip.add_child(_item(frames.get_frame_texture(anim, f), "%s %d" % [anim, f], 3))
				flow.add_child(strip)
		for anim2: StringName in [&"tagged", &"cheer"]:
			var strip2: HBoxContainer = HBoxContainer.new()
			strip2.add_theme_constant_override("separation", 2)
			for f2: int in range(frames.get_frame_count(anim2)):
				strip2.add_child(_item(frames.get_frame_texture(anim2, f2), "%s %d" % [anim2, f2], 3))
			flow.add_child(strip2)
		for v: int in range(1, Art.variation_count(team)):
			var vs: SpriteFrames = Art.character_frames(team, v)
			for anim3: StringName in [&"idle_down", &"idle_up", &"idle_left", &"walk_down", &"tagged", &"cheer"]:
				flow.add_child(_item(vs.get_frame_texture(anim3, 0), "v%d %s" % [v, anim3], 3))


func _build_effects() -> void:
	var flow: HFlowContainer = _section("EFFECTS")
	var slap: SpriteFrames = Art.tag_slap_frames()
	for f: int in range(slap.get_frame_count(&"default")):
		flow.add_child(_item(slap.get_frame_texture(&"default", f), "tag_slap %d (40x40)" % f, 2))
	var dust: SpriteFrames = Art.dust_puff_frames()
	for f: int in range(dust.get_frame_count(&"default")):
		flow.add_child(_item(dust.get_frame_texture(&"default", f), "dust_puff %d (24x24)" % f, 2))
	flow.add_child(_item(Art.cursor_texture(true), "cursor valid", 2))
	flow.add_child(_item(Art.cursor_texture(false), "cursor blocked", 2))
	flow.add_child(_item(Art.player_arrow(), "player_arrow", 3))
	var safe: SpriteFrames = Art.safe_zone_frames()
	for f: int in range(safe.get_frame_count(&"default")):
		flow.add_child(_item(safe.get_frame_texture(&"default", f), "safe_zone %d" % f, 2))
	var flash: SpriteFrames = Art.finish_flash_frames(224)
	for f: int in range(flash.get_frame_count(&"default")):
		flow.add_child(_item(flash.get_frame_texture(&"default", f), "finish_flash %d (224x32)" % f, 1))


func _build_hud() -> void:
	var flow: HFlowContainer = _section("HUD ART")
	var paper: Color = KantoTheme.PAPER_DARK
	flow.add_child(_item(Art.clock_icon(1), "clock_icon(1) 16", 3, paper))
	flow.add_child(_item(Art.whistle_icon(1), "whistle_icon(1) 16", 3, paper))
	flow.add_child(_item(Art.check_icon(1), "check_icon(1) 12", 3, paper))
	flow.add_child(_item(Art.role_badge(true), "role_badge(true) 40", 2, paper))
	flow.add_child(_item(Art.role_badge(false), "role_badge(false) 40", 2, paper))
	flow.add_child(_item(Art.team_pips(3, 0, &"attacker"), "team_pips 3/0 att", 1, paper))
	flow.add_child(_item(Art.team_pips(2, 1, &"attacker"), "team_pips 2/1 att", 1, paper))
	flow.add_child(_item(Art.team_pips(4, 0, &"defender"), "team_pips 4/0 def", 1, paper))
	flow.add_child(_item(Art.line_pips(0, 3), "line_pips 0/3", 1, paper))
	flow.add_child(_item(Art.line_pips(2, 3), "line_pips 2/3", 1, paper))
	flow.add_child(_item(Art.line_pips(3, 3), "line_pips 3/3", 1, paper))
	flow.add_child(_item(Art.result_banner(true), "result_banner(true) 240x72", 1, Color("2b1d14")))
	flow.add_child(_item(Art.result_banner(false), "result_banner(false)", 1, Color("2b1d14")))


func _build_cards() -> void:
	var flow: HFlowContainer = _section("ROLE CARDS (208x232)")
	flow.add_child(_item(Art.role_card(true), "role_card(true)", 1, Color("2b1d14")))
	flow.add_child(_item(Art.role_card(false), "role_card(false)", 1, Color("2b1d14")))
