extends Node

signal game_started
signal game_paused(is_paused: bool)
signal game_over

var is_paused: bool = false


func set_paused(value: bool) -> void:
	is_paused = value
	get_tree().paused = is_paused
	game_paused.emit(is_paused)
