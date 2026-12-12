extends CanvasLayer
## HUD: crosshair, health and weapon (bottom-left), objective (top-center)
## and a boss health bar (top).

@onready var health_label: Label = $BottomLeft/HealthLabel
@onready var weapon_label: Label = $BottomLeft/WeaponLabel
@onready var objective_label: Label = $Objective
@onready var boss_panel: Control = $BossPanel
@onready var boss_name: Label = $BossPanel/BossName
@onready var boss_bar: ProgressBar = $BossPanel/BossBar


func _ready() -> void:
	add_to_group("hud")
	boss_panel.visible = false


func set_health(value: int) -> void:
	health_label.text = "HP: %d" % value


func set_weapon_name(weapon_name: String) -> void:
	weapon_label.text = "Weapon: %s" % weapon_name


func set_objective(text: String) -> void:
	objective_label.text = text


func show_boss(boss_name_text: String) -> void:
	boss_name.text = boss_name_text
	boss_panel.visible = true


func set_boss_health(value: int, maximum: int) -> void:
	boss_bar.max_value = maximum
	boss_bar.value = value


func hide_boss() -> void:
	boss_panel.visible = false
