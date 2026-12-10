class_name LeaveConfirm
extends RefCounted
## The one "Leave this game?" question every activity asks when a round is in progress.

const TITLE := "Leave this game?"
const BODY := "Leave this game? Your progress in this round is lost."


## Shows the question over `host`. `on_yes` runs only if the player confirms; `on_stay` runs if they stay.
static func ask(host: Control, on_yes: Callable, on_stay: Callable = Callable()) -> void:
	var dialog := KitDialog.new()
	dialog.z_index = 3500
	dialog.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, host))
	var did_confirm: Array[bool] = [false]
	dialog.confirmed.connect(func() -> void:
		did_confirm[0] = true
		on_yes.call())
	dialog.closed.connect(func() -> void:
		if not did_confirm[0] and on_stay.is_valid():
			on_stay.call()
		dialog.queue_free())
	host.add_child(dialog)
	dialog.open_dialog(TITLE, BODY, "Leave", "Stay")
