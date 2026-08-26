extends CharacterBody3D
class_name Player

## 移動パラメータ
@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.5
@export var jump_velocity: float = 4.8
@export var acceleration: float = 12.0
@export var deceleration: float = 16.0
@export var mouse_sensitivity: float = 0.0025

## ヘッドボブ
@export var head_bob_frequency: float = 2.4
@export var head_bob_amplitude: float = 0.06

# ノード参照
var camera: Camera3D
var flashlight: SpotLight3D
var collision_shape: CollisionShape3D

# 内部変数
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var camera_pitch: float = 0.0
var head_bob_timer: float = 0.0
var original_camera_y: float = 1.6
var is_flashlight_on: bool = true
var is_controllable: bool = true

func _ready() -> void:
	_setup_player_components()
	capture_mouse()

func _setup_player_components() -> void:
	# コリジョン設定
	collision_shape = get_node_or_null("CollisionShape3D")
	if not collision_shape:
		collision_shape = CollisionShape3D.new()
		collision_shape.name = "CollisionShape3D"
		var capsule = CapsuleShape3D.new()
		capsule.radius = 0.4
		capsule.height = 1.8
		collision_shape.shape = capsule
		collision_shape.position = Vector3(0, 0.9, 0)
		add_child(collision_shape)

	# カメラ設定
	camera = get_node_or_null("Camera3D")
	if not camera:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		camera.position = Vector3(0, 1.6, 0)
		camera.current = true
		camera.fov = 75.0
		add_child(camera)
	
	original_camera_y = camera.position.y

	# 懐中電灯設定
	flashlight = camera.get_node_or_null("SpotLight3D")
	if not flashlight:
		flashlight = SpotLight3D.new()
		flashlight.name = "SpotLight3D"
		flashlight.light_color = Color(1.0, 0.96, 0.88)
		flashlight.light_energy = 2.5
		flashlight.spot_range = 16.0
		flashlight.spot_angle = 45.0
		flashlight.spot_attenuation = 1.2
		flashlight.shadow_enabled = true
		camera.add_child(flashlight)

func _unhandled_input(event: InputEvent) -> void:
	if not is_controllable:
		return

	# マウスによる視点操作
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pitch = clampf(camera_pitch - event.relative.y * mouse_sensitivity, -deg_to_rad(85), deg_to_rad(85))
		if camera:
			camera.rotation.x = camera_pitch

	# 懐中電灯トグル (Fキー)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F or event.physical_keycode == KEY_F:
			toggle_flashlight()

	# マウスクリックでキャプチャ復帰
	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			capture_mouse()

func _physics_process(delta: float) -> void:
	if not is_controllable:
		return

	# 重力
	if not is_on_floor():
		velocity.y -= gravity * delta

	# ジャンプ
	var jump_pressed = Input.is_action_just_pressed("jump") or Input.is_key_pressed(KEY_SPACE)
	if jump_pressed and is_on_floor():
		velocity.y = jump_velocity

	# 移動入力取得
	var sprint_pressed = Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT)
	var current_speed = sprint_speed if sprint_pressed else walk_speed

	var input_dir = Vector2.ZERO
	if Input.is_action_pressed("move_forward") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1.0
	if Input.is_action_pressed("move_backward") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1.0
	if Input.is_action_pressed("move_left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if Input.is_action_pressed("move_right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0

	input_dir = input_dir.normalized()

	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, direction.x * current_speed, acceleration * delta * current_speed)
		velocity.z = move_toward(velocity.z, direction.z * current_speed, acceleration * delta * current_speed)
	else:
		velocity.x = move_toward(velocity.x, 0.0, deceleration * delta * current_speed)
		velocity.z = move_toward(velocity.z, 0.0, deceleration * delta * current_speed)

	move_and_slide()

	# ヘッドボブ（揺れ）
	_apply_head_bob(delta, input_dir.length() > 0.1 and is_on_floor(), sprint_pressed)

func _apply_head_bob(delta: float, is_moving: bool, is_sprinting: bool) -> void:
	if not camera:
		return

	if is_moving:
		var speed_mult = 1.4 if is_sprinting else 1.0
		head_bob_timer += delta * head_bob_frequency * speed_mult
		var bob_y = sin(head_bob_timer * TAU) * head_bob_amplitude * (1.3 if is_sprinting else 1.0)
		var bob_x = cos(head_bob_timer * PI) * (head_bob_amplitude * 0.5)
		camera.position.y = original_camera_y + bob_y
		camera.position.x = bob_x
	else:
		head_bob_timer = 0.0
		camera.position.y = move_toward(camera.position.y, original_camera_y, delta * 2.0)
		camera.position.x = move_toward(camera.position.x, 0.0, delta * 2.0)

func toggle_flashlight() -> void:
	if flashlight:
		is_flashlight_on = not is_flashlight_on
		flashlight.visible = is_flashlight_on

func capture_mouse() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func release_mouse() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func set_controllable(enabled: bool) -> void:
	is_controllable = enabled
	if not enabled:
		velocity = Vector3.ZERO
		release_mouse()
	else:
		capture_mouse()
