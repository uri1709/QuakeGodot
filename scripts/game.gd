extends Node
## Global game state: kill tracking, objective flow (10 kills -> boss) and
## player-death handling.

signal progress_changed(kills: int, goal: int)
signal boss_spawned()
signal boss_defeated()
signal player_died()

const KILLS_FOR_BOSS: int = 10

var kills: int = 0
var goal: int = KILLS_FOR_BOSS
var boss_active: bool = false
var won: bool = false
var time_of_day: String = "night"


func reset() -> void:
	kills = 0
	goal = KILLS_FOR_BOSS
	boss_active = false
	won = false
	progress_changed.emit(kills, goal)


func register_kill() -> void:
	if boss_active or won:
		return
	kills += 1
	progress_changed.emit(kills, goal)
	if kills >= goal:
		spawn_boss_now()


func register_player_death() -> void:
	player_died.emit()


func spawn_boss_now() -> void:
	if boss_active or won:
		return
	boss_active = true
	boss_spawned.emit()


func on_boss_killed() -> void:
	boss_active = false
	won = true
	boss_defeated.emit()
