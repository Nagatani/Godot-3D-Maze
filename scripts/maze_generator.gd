extends Node3D
class_name MazeGenerator

## 迷路のパラメータ
@export var maze_width: int = 21
@export var maze_height: int = 21
@export var cell_size: float = 3.0
@export var wall_height: float = 3.2
@export var item_count: int = 8

## シーン参照
@export var collectible_scene: PackedScene
@export var goal_scene: PackedScene

var grid: Array = []
var start_pos: Vector2i = Vector2i(1, 1)
var goal_pos: Vector2i = Vector2i(1, 1)
var collectible_positions: Array = []

var maze_root: Node3D = null

var wall_material: StandardMaterial3D
var floor_material: StandardMaterial3D
var ceiling_material: StandardMaterial3D

signal maze_generated(start_world_pos: Vector3, goal_world_pos: Vector3)

func _ready() -> void:
	_setup_materials()

func _setup_materials() -> void:
	wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.18, 0.22, 0.32)
	wall_material.roughness = 0.7
	wall_material.metallic = 0.2
	wall_material.emission_enabled = true
	wall_material.emission = Color(0.04, 0.08, 0.16)

	floor_material = StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.12, 0.14, 0.18)
	floor_material.roughness = 0.5
	floor_material.metallic = 0.1

	ceiling_material = StandardMaterial3D.new()
	ceiling_material.albedo_color = Color(0.08, 0.09, 0.12)
	ceiling_material.roughness = 0.9

func generate_new_maze(width: int = -1, height: int = -1, items: int = -1) -> void:
	if width > 0:
		maze_width = width if width % 2 == 1 else width + 1
	if height > 0:
		maze_height = height if height % 2 == 1 else height + 1
	if items >= 0:
		item_count = items

	collectible_positions.clear()

	if maze_root and is_instance_valid(maze_root):
		maze_root.queue_free()

	maze_root = Node3D.new()
	maze_root.name = "GeneratedMaze"
	add_child(maze_root)

	_generate_grid()
	_determine_start_and_goal()
	_build_3d_maze()
	_spawn_goal()
	_spawn_collectibles()

	var start_world = grid_to_world(start_pos.x, start_pos.y)
	var goal_world = grid_to_world(goal_pos.x, goal_pos.y)
	maze_generated.emit(start_world, goal_world)

func _generate_grid() -> void:
	grid.clear()
	for y in range(maze_height):
		var row: Array = []
		for x in range(maze_width):
			row.append(1)
		grid.append(row)

	var stack: Array = []
	var current = Vector2i(1, 1)
	grid[current.y][current.x] = 0
	stack.append(current)

	var directions = [
		Vector2i(0, -2),
		Vector2i(0, 2),
		Vector2i(-2, 0),
		Vector2i(2, 0)
	]

	var rng = RandomNumberGenerator.new()
	rng.randomize()

	while stack.size() > 0:
		current = stack[-1]
		var neighbors: Array = []

		for dir in directions:
			var nx = current.x + dir.x
			var ny = current.y + dir.y
			if nx > 0 and nx < maze_width - 1 and ny > 0 and ny < maze_height - 1:
				if grid[ny][nx] == 1:
					neighbors.append(dir)

		if neighbors.size() > 0:
			var chosen_dir = neighbors[rng.randi() % neighbors.size()]
			var wall_x = current.x + chosen_dir.x / 2
			var wall_y = current.y + chosen_dir.y / 2
			var next_x = current.x + chosen_dir.x
			var next_y = current.y + chosen_dir.y

			grid[wall_y][wall_x] = 0
			grid[next_y][next_x] = 0

			stack.append(Vector2i(next_x, next_y))
		else:
			stack.pop_back()

func _determine_start_and_goal() -> void:
	start_pos = Vector2i(1, 1)
	
	var queue: Array = []
	var visited: Dictionary = {}
	var max_dist = 0
	var farthest_cell = Vector2i(1, 1)

	queue.append({"pos": start_pos, "dist": 0})
	visited[start_pos] = true

	var dirs = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]

	while queue.size() > 0:
		var current = queue.pop_front()
		var p: Vector2i = current["pos"]
		var d: int = current["dist"]

		if d > max_dist:
			max_dist = d
			farthest_cell = p

		for dir in dirs:
			var next_p = p + dir
			if next_p.x > 0 and next_p.x < maze_width - 1 and next_p.y > 0 and next_p.y < maze_height - 1:
				if grid[next_p.y][next_p.x] == 0 and not visited.has(next_p):
					visited[next_p] = true
					queue.append({"pos": next_p, "dist": d + 1})

	goal_pos = farthest_cell

func _build_3d_maze() -> void:
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(cell_size, wall_height, cell_size)
	box_mesh.material = wall_material

	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(cell_size, wall_height, cell_size)

	var walls_node = Node3D.new()
	walls_node.name = "Walls"
	maze_root.add_child(walls_node)

	for y in range(maze_height):
		for x in range(maze_width):
			if grid[y][x] == 1:
				var wall_body = StaticBody3D.new()
				wall_body.name = "Wall_%d_%d" % [x, y]
				wall_body.position = Vector3(
					(x - maze_width / 2.0 + 0.5) * cell_size,
					wall_height / 2.0,
					(y - maze_height / 2.0 + 0.5) * cell_size
				)

				var mesh_inst = MeshInstance3D.new()
				mesh_inst.mesh = box_mesh
				wall_body.add_child(mesh_inst)

				var col_shape = CollisionShape3D.new()
				col_shape.shape = box_shape
				wall_body.add_child(col_shape)

				walls_node.add_child(wall_body)

	var floor_size_x = maze_width * cell_size
	var floor_size_z = maze_height * cell_size

	var floor_body = StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.position = Vector3(0, -0.1, 0)

	var floor_mesh = BoxMesh.new()
	floor_mesh.size = Vector3(floor_size_x + cell_size * 2, 0.2, floor_size_z + cell_size * 2)
	floor_mesh.material = floor_material

	var floor_col = BoxShape3D.new()
	floor_col.size = Vector3(floor_size_x + cell_size * 2, 0.2, floor_size_z + cell_size * 2)

	var floor_inst = MeshInstance3D.new()
	floor_inst.mesh = floor_mesh
	floor_body.add_child(floor_inst)

	var floor_shape_node = CollisionShape3D.new()
	floor_shape_node.shape = floor_col
	floor_body.add_child(floor_shape_node)

	maze_root.add_child(floor_body)

	var ceiling_body = StaticBody3D.new()
	ceiling_body.name = "Ceiling"
	ceiling_body.position = Vector3(0, wall_height + 0.1, 0)

	var ceiling_mesh = BoxMesh.new()
	ceiling_mesh.size = Vector3(floor_size_x + cell_size * 2, 0.2, floor_size_z + cell_size * 2)
	ceiling_mesh.material = ceiling_material

	var ceiling_col = BoxShape3D.new()
	ceiling_col.size = Vector3(floor_size_x + cell_size * 2, 0.2, floor_size_z + cell_size * 2)

	var ceiling_inst = MeshInstance3D.new()
	ceiling_inst.mesh = ceiling_mesh
	ceiling_body.add_child(ceiling_inst)

	var ceiling_shape_node = CollisionShape3D.new()
	ceiling_shape_node.shape = ceiling_col
	ceiling_body.add_child(ceiling_shape_node)

	maze_root.add_child(ceiling_body)

	_spawn_lights()

func _spawn_lights() -> void:
	var lights_node = Node3D.new()
	lights_node.name = "Lights"
	maze_root.add_child(lights_node)

	for y in range(1, maze_height - 1, 4):
		for x in range(1, maze_width - 1, 4):
			if grid[y][x] == 0:
				var light = OmniLight3D.new()
				light.name = "Torch_%d_%d" % [x, y]
				light.position = grid_to_world(x, y) + Vector3(0, wall_height * 0.75, 0)
				light.light_color = Color(1.0, 0.8, 0.5)
				light.light_energy = 1.0
				light.omni_range = cell_size * 2.8
				light.omni_attenuation = 1.0
				lights_node.add_child(light)

func _spawn_goal() -> void:
	var goal_instance: Node3D
	if goal_scene:
		goal_instance = goal_scene.instantiate()
	else:
		goal_instance = load("res://scripts/goal.gd").new()

	goal_instance.name = "Goal"
	goal_instance.position = grid_to_world(goal_pos.x, goal_pos.y)
	maze_root.add_child(goal_instance)

func _spawn_collectibles() -> void:
	var candidates: Array = []
	for y in range(1, maze_height - 1):
		for x in range(1, maze_width - 1):
			if grid[y][x] == 0 and Vector2i(x, y) != start_pos and Vector2i(x, y) != goal_pos:
				var walls = 0
				if grid[y - 1][x] == 1: walls += 1
				if grid[y + 1][x] == 1: walls += 1
				if grid[y][x - 1] == 1: walls += 1
				if grid[y][x + 1] == 1: walls += 1
				if walls >= 3:
					candidates.push_front(Vector2i(x, y))
				else:
					candidates.append(Vector2i(x, y))

	var rng = RandomNumberGenerator.new()
	rng.randomize()

	var max_to_place = min(item_count, candidates.size())
	var collectibles_node = Node3D.new()
	collectibles_node.name = "Collectibles"
	maze_root.add_child(collectibles_node)

	for i in range(max_to_place):
		var p = candidates[i] if i < candidates.size() else candidates[rng.randi() % candidates.size()]
		collectible_positions.append(p)
		
		var item: Node3D
		if collectible_scene:
			item = collectible_scene.instantiate()
		else:
			item = load("res://scripts/collectible.gd").new()

		item.name = "Collectible_%d" % (i + 1)
		item.position = grid_to_world(p.x, p.y) + Vector3(0, 0.9, 0)
		collectibles_node.add_child(item)

func grid_to_world(gx: int, gy: int) -> Vector3:
	return Vector3(
		(gx - maze_width / 2.0 + 0.5) * cell_size,
		0.0,
		(gy - maze_height / 2.0 + 0.5) * cell_size
	)

func world_to_grid(wpos: Vector3) -> Vector2i:
	var gx = int(round(wpos.x / cell_size + maze_width / 2.0 - 0.5))
	var gy = int(round(wpos.z / cell_size + maze_height / 2.0 - 0.5))
	return Vector2i(
		clampi(gx, 0, maze_width - 1),
		clampi(gy, 0, maze_height - 1)
	)
