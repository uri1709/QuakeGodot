extends CanvasLayer
## Pause menu. Esc toggles pause, F5 restarts the level, and the buttons let the
## player resume, restart or quit. Runs while the tree is paused.

@onready var panel: Control = $Panel

func _ready() -> void:
	add_to_group("pause_menu")
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false
	$Panel/Buttons/ResumeButton.pressed.connect(resume)
	$Panel/Buttons/RestartButton.pressed.connect(restart)
	$Panel/Buttons/QuitButton.pressed.connect(quit_game)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: InputEventKey = event
		if key.physical_keycode == KEY_ESCAPE:
			_toggle()
			get_viewport().set_input_as_handled()
		elif key.physical_keycode == KEY_F5:
			restart()
			get_viewport().set_input_as_handled()


func _toggle() -> void:
	if get_tree().paused:
		resume()
	else:
		pause()


func pause() -> void:
	get_tree().paused = true
	panel.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func resume() -> void:
	get_tree().paused = false
	panel.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func quit_game() -> void:
	get_tree().quit()
