extends Node
class_name GameManager

enum GameState { PLAYING, PAUSED, CLEARED }

@export var maze_generator: Node3D
@export var player: CharacterBody3D
@export var ui_controller: Control

var state: GameState = GameState.PLAYING
var elapsed_time: float = 0.0
var items_collected: int = 0
var total_items: int = 0
var current_level: int = 1

var difficulty_sizes = {
	1: {"name": "Easy (15x15)", "size": 15, "items": 5},
	2: {"name": "Normal (21x21)", "size": 21, "items": 8},
	3: {"name": "Hard (29x29)", "size": 29, "items": 12},
	4: {"name": "Master (37x37)", "size": 37, "items": 18}
}

signal time_updated(time_str: String)
signal items_updated(collected: int, total: int)
signal game_cleared(time_str: String, collected: int, total: int, level: int)
signal game_paused(is_paused: bool)

func _ready() -> void:
	if not maze_generator:
		maze_generator = get_tree().root.find_child("MazeGenerator", true, false)
	if not player:
		player = get_tree().root.find_child("Player", true, false)
	if not ui_controller:
		ui_controller = get_tree().root.find_child("UIController", true, false)

	if maze_generator and maze_generator.has_signal("maze_generated"):
		maze_generator.maze_generated.connect(_on_maze_generated)

	start_level(current_level)

func _process(delta: float) -> void:
	if state == GameState.PLAYING:
		elapsed_time += delta
		time_updated.emit(get_formatted_time(elapsed_time))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE:
			toggle_pause()

func start_level(lvl: int) -> void:
	current_level = clampi(lvl, 1, 4)
	var config = difficulty_sizes[current_level]
	
	elapsed_time = 0.0
	items_collected = 0
	total_items = config["items"]
	state = GameState.PLAYING

	items_updated.emit(items_collected, total_items)
	time_updated.emit("00:00.00")

	if maze_generator and maze_generator.has_method("generate_new_maze"):
		maze_generator.generate_new_maze(config["size"], config["size"], config["items"])

	if player and player.has_method("set_controllable"):
		player.set_controllable(true)

func _on_maze_generated(start_world_pos: Vector3, _goal_world_pos: Vector3) -> void:
	if player:
		player.global_position = start_world_pos + Vector3(0, 0.5, 0)
		player.rotation = Vector3.ZERO
		player.velocity = Vector3.ZERO
		if player.has_method("capture_mouse"):
			player.capture_mouse()

func on_item_collected(_item: Node3D) -> void:
	items_collected += 1
	items_updated.emit(items_collected, total_items)

func on_goal_reached() -> void:
	if state != GameState.PLAYING:
		return

	state = GameState.CLEARED
	if player and player.has_method("set_controllable"):
		player.set_controllable(false)

	var time_str = get_formatted_time(elapsed_time)
	game_cleared.emit(time_str, items_collected, total_items, current_level)

func toggle_pause() -> void:
	if state == GameState.CLEARED:
		return

	if state == GameState.PLAYING:
		state = GameState.PAUSED
		if player and player.has_method("set_controllable"):
			player.set_controllable(false)
		game_paused.emit(true)
	elif state == GameState.PAUSED:
		state = GameState.PLAYING
		if player and player.has_method("set_controllable"):
			player.set_controllable(true)
		game_paused.emit(false)

func restart_current_level() -> void:
	start_level(current_level)

func next_level() -> void:
	start_level(current_level + 1)

func get_formatted_time(time_in_seconds: float) -> String:
	var mins = int(time_in_seconds) / 60
	var secs = int(time_in_seconds) % 60
	var millis = int((time_in_seconds - int(time_in_seconds)) * 100)
	return "%02d:%02d.%02d" % [mins, secs, millis]
