extends Control
class_name Minimap

@export var maze_generator: Node3D
@export var player: CharacterBody3D

var is_expanded: bool = false
var normal_size: Vector2 = Vector2(180, 180)
var expanded_size: Vector2 = Vector2(480, 480)

var col_bg = Color(0.05, 0.07, 0.1, 0.75)
var col_border = Color(0.3, 0.5, 0.8, 0.9)
var col_wall = Color(0.15, 0.2, 0.3, 0.9)
var col_path = Color(0.7, 0.75, 0.85, 0.15)
var col_goal = Color(1.0, 0.8, 0.1, 1.0)
var col_player = Color(0.2, 1.0, 0.4, 1.0)
var col_item = Color(0.1, 0.85, 1.0, 0.9)

func _ready() -> void:
	if not maze_generator:
		maze_generator = get_tree().root.find_child("MazeGenerator", true, false)
	if not player:
		player = get_tree().root.find_child("Player", true, false)

	custom_minimum_size = normal_size
	size = normal_size

func _process(_delta: float) -> void:
	if not maze_generator:
		maze_generator = get_tree().root.find_child("MazeGenerator", true, false)
	if not player:
		player = get_tree().root.find_child("Player", true, false)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M or event.physical_keycode == KEY_M:
			toggle_expand()

func toggle_expand() -> void:
	is_expanded = not is_expanded
	if is_expanded:
		size = expanded_size
		anchors_preset = Control.PRESET_CENTER
		set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	else:
		size = normal_size
		anchors_preset = Control.PRESET_TOP_RIGHT
		set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
		position = Vector2(get_viewport_rect().size.x - size.x - 20, 20)

func _draw() -> void:
	var map_rect = Rect2(Vector2.ZERO, size)

	draw_rect(map_rect, col_bg, true)
	draw_rect(map_rect, col_border, false, 2.0)

	if not maze_generator or not ("grid" in maze_generator) or maze_generator.grid.is_empty():
		return

	var mw = maze_generator.maze_width
	var mh = maze_generator.maze_height
	var padding = 8.0
	var draw_w = size.x - padding * 2.0
	var draw_h = size.y - padding * 2.0

	var cell_w = draw_w / float(mw)
	var cell_h = draw_h / float(mh)
	var offset = Vector2(padding, padding)

	for y in range(mh):
		for x in range(mw):
			var r = Rect2(offset.x + x * cell_w, offset.y + y * cell_h, cell_w, cell_h)
			if maze_generator.grid[y][x] == 1:
				draw_rect(r, col_wall, true)
			else:
				draw_rect(r, col_path, true)

	var g_pos = maze_generator.goal_pos
	var g_rect = Rect2(
		offset.x + (g_pos.x + 0.15) * cell_w,
		offset.y + (g_pos.y + 0.15) * cell_h,
		cell_w * 0.7,
		cell_h * 0.7
	)
	draw_rect(g_rect, col_goal, true)

	var collectibles = get_tree().get_nodes_in_group("collectibles")
	if collectibles.is_empty() and maze_generator.maze_root:
		var coll_node = maze_generator.maze_root.get_node_or_null("Collectibles")
		if coll_node:
			collectibles = coll_node.get_children()

	for item in collectibles:
		if is_instance_valid(item) and item is Node3D and not (item.has_method("is_collected") and item.is_collected):
			var igrid = maze_generator.world_to_grid(item.global_position)
			var item_center = Vector2(
				offset.x + (igrid.x + 0.5) * cell_w,
				offset.y + (igrid.y + 0.5) * cell_h
			)
			draw_circle(item_center, maxf(cell_w * 0.25, 2.0), col_item)

	if player and is_instance_valid(player):
		var p_grid_f = Vector2(
			(player.global_position.x / maze_generator.cell_size + mw / 2.0 - 0.5),
			(player.global_position.z / maze_generator.cell_size + mh / 2.0 - 0.5)
		)
		var p_center = Vector2(
			offset.x + (p_grid_f.x + 0.5) * cell_w,
			offset.y + (p_grid_f.y + 0.5) * cell_h
		)

		var angle = -player.rotation.y + PI / 2.0
		var dir = Vector2(cos(angle), -sin(angle))
		var radius = maxf(cell_w * 0.5, 4.0)

		var p1 = p_center + dir * radius * 1.4
		var p2 = p_center + dir.rotated(deg_to_rad(140)) * radius
		var p3 = p_center + dir.rotated(deg_to_rad(-140)) * radius

		draw_colored_polygon(PackedVector2Array([p1, p2, p3]), col_player)
