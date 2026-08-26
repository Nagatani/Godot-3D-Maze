extends Area3D
class_name MazeGoal

@export var rotation_speed: float = 1.5

var portal_ring: MeshInstance3D
var portal_core: MeshInstance3D
var light_instance: OmniLight3D
var is_triggered: bool = false

func _ready() -> void:
	_setup_visuals_and_collision()
	body_entered.connect(_on_body_entered)

func _setup_visuals_and_collision() -> void:
	# コリジョン
	var col_shape = get_node_or_null("CollisionShape3D")
	if not col_shape:
		col_shape = CollisionShape3D.new()
		col_shape.name = "CollisionShape3D"
		var shape = CylinderShape3D.new()
		shape.radius = 1.2
		shape.height = 2.5
		col_shape.shape = shape
		col_shape.position = Vector3(0, 1.25, 0)
		add_child(col_shape)

	# ポータルリング（Torus）
	portal_ring = get_node_or_null("PortalRing")
	if not portal_ring:
		portal_ring = MeshInstance3D.new()
		portal_ring.name = "PortalRing"
		var torus = TorusMesh.new()
		torus.inner_radius = 0.8
		torus.outer_radius = 1.1
		
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.8, 0.2)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.7, 0.1)
		mat.emission_energy_multiplier = 3.0
		mat.roughness = 0.1
		mat.metallic = 0.9
		torus.material = mat

		portal_ring.mesh = torus
		portal_ring.position = Vector3(0, 1.5, 0)
		add_child(portal_ring)

	# ポータルコア（中央の光る球）
	portal_core = get_node_or_null("PortalCore")
	if not portal_core:
		portal_core = MeshInstance3D.new()
		portal_core.name = "PortalCore"
		var sphere = SphereMesh.new()
		sphere.radius = 0.4
		sphere.height = 0.8
		
		var core_mat = StandardMaterial3D.new()
		core_mat.albedo_color = Color(1.0, 0.95, 0.6)
		core_mat.emission_enabled = true
		core_mat.emission = Color(1.0, 0.9, 0.4)
		core_mat.emission_energy_multiplier = 4.0
		sphere.material = core_mat

		portal_core.mesh = sphere
		portal_core.position = Vector3(0, 1.5, 0)
		add_child(portal_core)

	# ゴールライト
	light_instance = get_node_or_null("OmniLight3D")
	if not light_instance:
		light_instance = OmniLight3D.new()
		light_instance.name = "OmniLight3D"
		light_instance.light_color = Color(1.0, 0.85, 0.3)
		light_instance.light_energy = 3.0
		light_instance.omni_range = 6.0
		light_instance.position = Vector3(0, 1.5, 0)
		add_child(light_instance)

func _process(delta: float) -> void:
	if portal_ring:
		portal_ring.rotate_y(rotation_speed * delta)
		portal_ring.rotate_z(rotation_speed * 0.7 * delta)
	if portal_core:
		var scale_factor = 1.0 + sin(Time.get_ticks_msec() * 0.005) * 0.15
		portal_core.scale = Vector3.ONE * scale_factor

func _on_body_entered(body: Node3D) -> void:
	if is_triggered:
		return

	if body is CharacterBody3D or body.name == "Player":
		is_triggered = true
		_play_clear_fanfare()

		var gm = get_node_or_null("/root/Main/GameManager")
		if not gm:
			gm = get_tree().root.find_child("GameManager", true, false)
		if gm and gm.has_method("on_goal_reached"):
			gm.on_goal_reached()

func _play_clear_fanfare() -> void:
	var asp = AudioStreamPlayer.new()
	asp.name = "FanfareSound"
	
	var sample_rate = 22050
	var duration = 1.0
	var frames = int(sample_rate * duration)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	
	var data = PackedByteArray()
	data.resize(frames * 2)
	# ファンファーレコード（C -> E -> G -> C5）
	for i in range(frames):
		var t = float(i) / sample_rate
		var freq = 523.25 # C5
		if t < 0.2:
			freq = 261.63 # C4
		elif t < 0.4:
			freq = 329.63 # E4
		elif t < 0.6:
			freq = 392.00 # G4
		
		var env = clamp((duration - t) / duration, 0.0, 1.0)
		var s = (sin(t * freq * TAU) + 0.5 * sin(t * freq * 2.0 * TAU)) * 0.3 * env
		var val = int(clamp(s * 32767.0, -32768.0, 32767.0))
		data.encode_s16(i * 2, val)
	
	stream.data = data
	asp.stream = stream
	get_parent().add_child(asp)
	asp.play()
	asp.finished.connect(asp.queue_free)
