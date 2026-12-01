extends Area3D
## Interactive street spot: shows [E] <title> when player enters and emits activity_requested.

signal activity_requested(spot_id: String)

@export var spot_id: String = ""
@export var title: String = "Spot"

var _player_inside: bool = false

@onready var _prompt_label: Label3D = $PromptLabel


func _ready() -> void:
	_prompt_label.text = "[E] %s" % title
	_prompt_label.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if _player_inside and event.is_action_pressed("interact"):
		activity_requested.emit(spot_id)
		get_viewport().set_input_as_handled()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		_prompt_label.visible = true


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		_prompt_label.visible = false
