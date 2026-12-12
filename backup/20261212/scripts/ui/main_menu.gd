extends Control
## Main menu: pick the level / time of day, then start the arena.

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	$Menu/DayButton.pressed.connect(_start_day)
	$Menu/NightButton.pressed.connect(_start_night)
	$Menu/QuitButton.pressed.connect(_quit)
	$Menu/DayButton.grab_focus()


func _start_day() -> void:
	Game.time_of_day = "day"
	get_tree().change_scene_to_file("res://scenes/arena.tscn")


func _start_night() -> void:
	Game.time_of_day = "night"
	get_tree().change_scene_to_file("res://scenes/arena.tscn")


func _quit() -> void:
	get_tree().quit()
