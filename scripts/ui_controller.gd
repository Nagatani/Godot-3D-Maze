extends Control
class_name UIController

@export var game_manager: Node
@export var minimap: Control

var hud_layer: Control
var timer_label: Label
var item_label: Label
var level_label: Label
var clear_panel: PanelContainer
var clear_time_label: Label
var clear_item_label: Label
var pause_panel: PanelContainer
var reticle: Control

func _ready() -> void:
	if not game_manager:
		game_manager = get_tree().root.find_child("GameManager", true, false)
	if not minimap:
		minimap = get_parent().get_node_or_null("Minimap")

	_setup_ui_elements()
	
	if game_manager:
		if game_manager.has_signal("time_updated"):
			game_manager.time_updated.connect(_on_time_updated)
		if game_manager.has_signal("items_updated"):
			game_manager.items_updated.connect(_on_items_updated)
		if game_manager.has_signal("game_cleared"):
			game_manager.game_cleared.connect(_on_game_cleared)
		if game_manager.has_signal("game_paused"):
			game_manager.game_paused.connect(_on_game_paused)

func _setup_ui_elements() -> void:
	hud_layer = get_node_or_null("HUD")
	if not hud_layer:
		hud_layer = Control.new()
		hud_layer.name = "HUD"
		hud_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hud_layer)

	var top_left = VBoxContainer.new()
	top_left.name = "TopLeftHUD"
	top_left.position = Vector2(20, 20)
	top_left.add_theme_constant_override("separation", 6)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(top_left)

	level_label = Label.new()
	level_label.name = "LevelLabel"
	level_label.text = "LEVEL: Normal (21x21)"
	level_label.add_theme_font_size_override("font_size", 18)
	level_label.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	top_left.add_child(level_label)

	timer_label = Label.new()
	timer_label.name = "TimerLabel"
	timer_label.text = "⏱ TIME: 00:00.00"
	timer_label.add_theme_font_size_override("font_size", 22)
	timer_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	top_left.add_child(timer_label)

	item_label = Label.new()
	item_label.name = "ItemLabel"
	item_label.text = "💎 CRYSTALS: 0 / 8"
	item_label.add_theme_font_size_override("font_size", 20)
	item_label.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	top_left.add_child(item_label)

	var bottom_left = Label.new()
	bottom_left.name = "ControlsGuide"
	bottom_left.text = "WASD: 移動 | Shift: ダッシュ | Space: ジャンプ | F: 懐中電灯 | M: マップ拡大 | Esc: メニュー"
	bottom_left.add_theme_font_size_override("font_size", 14)
	bottom_left.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9, 0.7))
	bottom_left.position = Vector2(20, -40)
	bottom_left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom_left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(bottom_left)

	_create_reticle()
	_create_clear_panel()
	_create_pause_panel()

func _create_reticle() -> void:
	reticle = Control.new()
	reticle.name = "Reticle"
	reticle.set_anchors_preset(Control.PRESET_CENTER)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var dot = ColorRect.new()
	dot.custom_minimum_size = Vector2(4, 4)
	dot.size = Vector2(4, 4)
	dot.position = Vector2(-2, -2)
	dot.color = Color(1.0, 1.0, 1.0, 0.8)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.add_child(dot)

	hud_layer.add_child(reticle)

func _create_clear_panel() -> void:
	clear_panel = PanelContainer.new()
	clear_panel.name = "ClearPanel"
	clear_panel.custom_minimum_size = Vector2(420, 320)
	clear_panel.set_anchors_preset(Control.PRESET_CENTER)
	clear_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	clear_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	clear_panel.visible = false

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.18, 0.92)
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(1.0, 0.8, 0.2)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 25
	style.content_margin_bottom = 25
	clear_panel.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	clear_panel.add_child(vbox)

	var title = Label.new()
	title.text = "🎉 MAZE CLEARED! 🎉"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	vbox.add_child(title)

	clear_time_label = Label.new()
	clear_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_time_label.add_theme_font_size_override("font_size", 20)
	vbox.add_child(clear_time_label)

	clear_item_label = Label.new()
	clear_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_item_label.add_theme_font_size_override("font_size", 18)
	clear_item_label.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	vbox.add_child(clear_item_label)

	var btn_hbox = HBoxContainer.new()
	btn_hbox.add_theme_constant_override("separation", 15)
	btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var next_btn = Button.new()
	next_btn.text = "次の迷路へ (Next)"
	next_btn.custom_minimum_size = Vector2(160, 42)
	next_btn.pressed.connect(_on_next_pressed)
	btn_hbox.add_child(next_btn)

	var retry_btn = Button.new()
	retry_btn.text = "リトライ (Retry)"
	retry_btn.custom_minimum_size = Vector2(140, 42)
	retry_btn.pressed.connect(_on_retry_pressed)
	btn_hbox.add_child(retry_btn)

	vbox.add_child(btn_hbox)
	add_child(clear_panel)

func _create_pause_panel() -> void:
	pause_panel = PanelContainer.new()
	pause_panel.name = "PausePanel"
	pause_panel.custom_minimum_size = Vector2(380, 360)
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	pause_panel.visible = false

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.12, 0.95)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.4, 0.6, 0.9)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 25
	style.content_margin_right = 25
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	pause_panel.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_panel.add_child(vbox)

	var title = Label.new()
	title.text = "⏸ PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.4, 0.7, 1.0))
	vbox.add_child(title)

	var resume_btn = Button.new()
	resume_btn.text = "ゲームに戻る (Resume)"
	resume_btn.custom_minimum_size = Vector2(220, 38)
	resume_btn.pressed.connect(_on_resume_pressed)
	vbox.add_child(resume_btn)

	var restart_btn = Button.new()
	restart_btn.text = "現在の迷路をリスタート"
	restart_btn.custom_minimum_size = Vector2(220, 38)
	restart_btn.pressed.connect(_on_retry_pressed)
	vbox.add_child(restart_btn)

	var diff_label = Label.new()
	diff_label.text = "難易度・サイズ変更:"
	diff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(diff_label)

	var diff_grid = GridContainer.new()
	diff_grid.columns = 2
	diff_grid.add_theme_constant_override("h_separation", 8)
	diff_grid.add_theme_constant_override("v_separation", 8)

	var diffs = [
		{"name": "Easy (15x15)", "lvl": 1},
		{"name": "Normal (21x21)", "lvl": 2},
		{"name": "Hard (29x29)", "lvl": 3},
		{"name": "Master (37x37)", "lvl": 4}
	]

	for d in diffs:
		var btn = Button.new()
		btn.text = d["name"]
		btn.custom_minimum_size = Vector2(150, 34)
		var lvl = d["lvl"]
		btn.pressed.connect(func(): _on_select_level(lvl))
		diff_grid.add_child(btn)

	vbox.add_child(diff_grid)
	add_child(pause_panel)

func _on_time_updated(time_str: String) -> void:
	if timer_label:
		timer_label.text = "⏱ TIME: " + time_str

func _on_items_updated(collected: int, total: int) -> void:
	if item_label:
		item_label.text = "💎 CRYSTALS: %d / %d" % [collected, total]
	if game_manager and level_label:
		var config = game_manager.difficulty_sizes.get(game_manager.current_level, {})
		var lvl_name = config.get("name", "Maze")
		level_label.text = "LEVEL: " + lvl_name

func _on_game_cleared(time_str: String, collected: int, total: int, _level: int) -> void:
	if clear_panel:
		clear_time_label.text = "クリアタイム: " + time_str
		clear_item_label.text = "クリスタル収集: %d / %d 個" % [collected, total]
		clear_panel.visible = true
	if reticle:
		reticle.visible = false

func _on_game_paused(is_paused: bool) -> void:
	if pause_panel:
		pause_panel.visible = is_paused
	if reticle:
		reticle.visible = not is_paused

func _on_resume_pressed() -> void:
	if game_manager and game_manager.has_method("toggle_pause"):
		game_manager.toggle_pause()

func _on_retry_pressed() -> void:
	clear_panel.visible = false
	pause_panel.visible = false
	if reticle:
		reticle.visible = true
	if game_manager and game_manager.has_method("restart_current_level"):
		game_manager.restart_current_level()

func _on_next_pressed() -> void:
	clear_panel.visible = false
	if reticle:
		reticle.visible = true
	if game_manager and game_manager.has_method("next_level"):
		game_manager.next_level()

func _on_select_level(lvl: int) -> void:
	pause_panel.visible = false
	if reticle:
		reticle.visible = true
	if game_manager and game_manager.has_method("start_level"):
		game_manager.start_level(lvl)
