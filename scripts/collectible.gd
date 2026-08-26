extends Area3D
class_name Collectible

@export var rotation_speed: float = 2.5
@export var float_amplitude: float = 0.15
@export var float_speed: float = 3.0
@export var points: int = 100

var initial_y: float = 0.0
var time_passed: float = 0.0
var is_collected: bool = false

var mesh_instance: MeshInstance3D
var light_instance: OmniLight3D

func _ready() -> void:
	initial_y = position.y
	time_passed = randf() * 10.0 # オフセットをランダム化

	# ノードの自己生成（シーン定義がない場合のフォールバック）
	_setup_visuals_and_collision()

	body_entered.connect(_on_body_entered)

func _setup_visuals_and_collision() -> void:
	# コリジョンチェック
	var col_shape = get_node_or_null("CollisionShape3D")
	if not col_shape:
		col_shape = CollisionShape3D.new()
		col_shape.name = "CollisionShape3D"
		var shape = SphereShape3D.new()
		shape.radius = 0.6
		col_shape.shape = shape
		add_child(col_shape)

	# メッシュチェック
	mesh_instance = get_node_or_null("MeshInstance3D")
	if not mesh_instance:
		mesh_instance = MeshInstance3D.new()
		mesh_instance.name = "MeshInstance3D"
		
		# ダイヤモンド型（八面体風）
		var prism = BoxMesh.new()
		prism.size = Vector3(0.5, 0.5, 0.5)
		
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.8, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.2, 0.9, 1.0)
		mat.emission_energy_multiplier = 2.0
		mat.roughness = 0.2
		mat.metallic = 0.8
		prism.material = mat

		mesh_instance.mesh = prism
		mesh_instance.rotation_degrees = Vector3(45, 0, 45)
		add_child(mesh_instance)

	# ポイントライトチェック
	light_instance = get_node_or_null("OmniLight3D")
	if not light_instance:
		light_instance = OmniLight3D.new()
		light_instance.name = "OmniLight3D"
		light_instance.light_color = Color(0.2, 0.8, 1.0)
		light_instance.light_energy = 1.5
		light_instance.omni_range = 3.0
		add_child(light_instance)

func _process(delta: float) -> void:
	if is_collected:
		return

	time_passed += delta

	# 回転
	if mesh_instance:
		mesh_instance.rotate_y(rotation_speed * delta)
		mesh_instance.rotate_x(rotation_speed * 0.5 * delta)

	# 浮遊
	position.y = initial_y + sin(time_passed * float_speed) * float_amplitude

func _on_body_entered(body: Node3D) -> void:
	if is_collected:
		return

	if body is CharacterBody3D or body.name == "Player":
		is_collected = true
		_play_collect_effect()

func _play_collect_effect() -> void:
	# GameManagerに通知
	var gm = get_node_or_null("/root/Main/GameManager")
	if not gm:
		gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("on_item_collected"):
		gm.on_item_collected(self)

	# 取得音（プロシージャル生成）
	_play_collect_sound()

	# フェードアウト＆スケールアップ演出
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3(1.8, 1.8, 1.8), 0.2)
	if light_instance:
		tween.tween_property(light_instance, "light_energy", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)

func _play_collect_sound() -> void:
	var asp = AudioStreamPlayer.new()
	asp.name = "CollectSound"
	
	# サウンド生成
	var sample_rate = 22050
	var duration = 0.25
	var frames = int(sample_rate * duration)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	
	var data = PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var t = float(i) / sample_rate
		# ピッチが上がるアルペジオトーン
		var freq = 587.33 if t < 0.08 else (880.0 if t < 0.16 else 1174.66)
		var s = sin(t * freq * TAU) * 0.4 * (1.0 - t / duration)
		var val = int(clamp(s * 32767.0, -32768.0, 32767.0))
		data.encode_s16(i * 2, val)
	
	stream.data = data
	asp.stream = stream
	get_parent().add_child(asp)
	asp.play()
	asp.finished.connect(asp.queue_free)
