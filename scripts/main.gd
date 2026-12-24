extends Node2D

const GRID := 10
const CELL := 50.0
const BOARD_SIZE := CELL * GRID
const PLAYER_ORIGIN := Vector2(110, 245)
const ENEMY_ORIGIN := Vector2(830, 245)
const FLEET := [4, 3, 3, 2, 2, 2, 1, 1, 1, 1]
const WATER_SHADER := preload("res://shaders/sea_surface_2d.gdshader")
const WATER_RIPPLE_NORMAL := preload("res://assets/water_ripple_normal.tres")
const AUDIO_DIRECTOR_SCRIPT := preload("res://scripts/audio_director.gd")
const LOCALIZATION_SCRIPT := preload("res://scripts/localization.gd")
const RESTART_CONFIRM_TIME := 3.0
const RESTART_DOUBLE_CLICK_GUARD := 0.4

enum Phase { PREPARE, PLAYER_TURN, PLAYER_ANIM, AI_THINK, AI_ANIM, OVER }

var phase: Phase = Phase.PREPARE
var player_board: Array = []
var enemy_board: Array = []
var player_ships: Dictionary = {}
var enemy_ships: Dictionary = {}
var player_shots: Array = []
var enemy_shots: Array = []
var ai_known: Array = []
var ai_remaining_lengths: Array = []

var sea_time := 0.0
var ai_delay := 0.0
var projectile: Dictionary = {}
var impacts: Array[Dictionary] = []
var hover_cell := Vector2i(-1, -1)
var turn_number := 1
var player_shot_count := 0
var player_hit_count := 0
var player_streak := 0
var player_best_streak := 0
var ai_shot_count := 0
var ai_hit_count := 0

var title_label: Label
var status_label: Label
var helper_label: Label
var reroll_button: Button
var start_button: Button
var restart_button: Button
var water_layer: ColorRect
var board_layer: Node2D
var wash_layer: ColorRect
var player_ship_viewport: SubViewport
var enemy_ship_viewport: SubViewport
var player_model_root: Node3D
var enemy_model_root: Node3D
var audio_director: Node
var settings_button: Button
var settings_overlay: ColorRect
var music_slider: HSlider
var sound_slider: HSlider
var music_value_label: Label
var sound_value_label: Label
var camera_button: Button
var language_button: Button
var manual_button: Button
var rotate_button: Button
var audio_title_label: Label
var audio_music_label: Label
var audio_effects_label: Label
var audio_hint_label: Label
var audio_close_button: Button
var localization
var status_key := ""
var status_values: Array = []
var helper_key := ""
var helper_values: Array = []
var helper_flavor_key := ""
var restart_confirm := 0.0
var angled_camera := false
var manual_mode := false
var manual_horizontal := true
var manual_pending_ids: Array[int] = []
var manual_active_id := -1
var manual_hover_cell := Vector2i(-1, -1)


# The board plane and ships share the camera's projection, including depth.
func project_board_point(point: Vector2) -> Vector2:
	var origin := PLAYER_ORIGIN if point.x < 720.0 else ENEMY_ORIGIN
	var viewport := player_ship_viewport if origin == PLAYER_ORIGIN else enemy_ship_viewport
	var camera: Camera3D = viewport.get_node("FleetCamera")
	var local := (point - origin) / CELL - Vector2(5, 5)
	return origin + camera.unproject_position(Vector3(local.x, 0, local.y))


func projected_rect(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		project_board_point(rect.position),
		project_board_point(Vector2(rect.end.x, rect.position.y)),
		project_board_point(rect.end),
		project_board_point(Vector2(rect.position.x, rect.end.y))
	])


func toggle_camera() -> void:
	angled_camera = not angled_camera
	update_camera_button()
	var pitch := deg_to_rad(45.0 if angled_camera else 90.0)
	for viewport in [player_ship_viewport, enemy_ship_viewport]:
		var camera: Camera3D = viewport.get_node("FleetCamera")
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE if angled_camera else Camera3D.PROJECTION_ORTHOGONAL
		camera.fov = rad_to_deg(2.0 * atan(6.8 / 14.0))
		camera.position = Vector3(0, sin(pitch), cos(pitch)) * 14.0
		camera.rotation = Vector3(-pitch, 0, 0)
	hover_cell = Vector2i(-1, -1)
	queue_redraw()


func cycle_language() -> void:
	localization.cycle()
	apply_language()


func update_camera_button() -> void:
	camera_button.text = localization.text("VIEW_ANGLE" if angled_camera else "VIEW_TOP")


func update_rotate_button() -> void:
	if is_instance_valid(rotate_button):
		rotate_button.text = localization.text("ROTATE_HORIZONTAL" if manual_horizontal else "ROTATE_VERTICAL")


func apply_language() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_title(localization.text("WINDOW_TITLE"))
	title_label.text = localization.text("TITLE")
	language_button.text = localization.text("LANGUAGE")
	settings_button.text = localization.text("SOUND")
	reroll_button.text = localization.text("RANDOM_FLEET")
	manual_button.text = localization.text("MANUAL_SETUP")
	start_button.text = localization.text("START")
	update_restart_button()
	audio_title_label.text = localization.text("AUDIO_TITLE")
	audio_music_label.text = localization.text("MUSIC")
	audio_effects_label.text = localization.text("EFFECTS")
	audio_hint_label.text = localization.text("AUDIO_HINT")
	audio_close_button.text = localization.text("DONE")
	update_camera_button()
	update_rotate_button()
	if not status_key.is_empty():
		status_label.text = localization.text(status_key, status_values)
	if not helper_key.is_empty():
		update_helper_label()
	# Reordering the hidden overlay invalidates Godot's cached fallback glyphs
	# and button canvases after a live Cyrillic language change.
	move_child(settings_overlay, 0)
	settings_overlay.move_to_front()
	for control in [title_label, status_label, camera_button, language_button, settings_button, manual_button, rotate_button, reroll_button, start_button, restart_button]:
		control.queue_redraw()
	queue_redraw()


func set_status(key: String, values: Array = []) -> void:
	status_key = key
	status_values = values.duplicate()
	status_label.text = localization.text(key, values)


func set_helper(key: String, values: Array = [], flavor_key := "") -> void:
	helper_key = key
	helper_values = values.duplicate()
	helper_flavor_key = flavor_key
	update_helper_label()


# The result screen shows the outcome line above the match statistics.
func update_helper_label() -> void:
	var lines: String = localization.text(helper_key, helper_values)
	if not helper_flavor_key.is_empty():
		lines = localization.text(helper_flavor_key) + "\n" + lines
	helper_label.text = lines
	helper_label.position.y = 815.0 if helper_flavor_key.is_empty() else 802.0


func update_restart_button() -> void:
	restart_button.text = localization.text("NEW_BATTLE" if restart_confirm <= 0.0 else "NEW_BATTLE_CONFIRM")


# An unfinished battle needs a second, deliberate click before it is discarded.
func _on_restart_pressed() -> void:
	if phase == Phase.OVER:
		new_battle()
	elif restart_confirm <= 0.0:
		restart_confirm = RESTART_CONFIRM_TIME
		update_restart_button()
	elif restart_confirm <= RESTART_CONFIRM_TIME - RESTART_DOUBLE_CLICK_GUARD:
		new_battle()


func begin_manual_placement() -> void:
	manual_mode = true
	manual_horizontal = true
	manual_pending_ids.clear()
	for ship_id in FLEET.size():
		manual_pending_ids.append(ship_id)
	manual_active_id = manual_pending_ids[0]
	manual_hover_cell = Vector2i(-1, -1)
	player_board = make_grid(-1)
	player_ships.clear()
	player_shots = make_grid(0)
	start_button.disabled = true
	rotate_button.disabled = false
	rotate_button.show()
	update_rotate_button()
	update_manual_prompt()
	refresh_ship_models()
	queue_redraw()


func rotate_manual_ship() -> void:
	if not manual_mode or manual_active_id < 0:
		return
	manual_horizontal = not manual_horizontal
	update_rotate_button()
	queue_redraw()


func manual_candidate_cells(anchor: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if manual_active_id < 0:
		return cells
	var length: int = FLEET[manual_active_id]
	for offset in length:
		cells.append(anchor + Vector2i(offset if manual_horizontal else 0, 0 if manual_horizontal else offset))
	return cells


func manual_cells_valid(cells: Array[Vector2i]) -> bool:
	if cells.is_empty():
		return false
	for cell in cells:
		if not is_valid_cell(cell):
			return false
	return can_place(player_board, cells)


func place_manual_ship(anchor: Vector2i) -> void:
	if manual_active_id < 0:
		return
	var cells := manual_candidate_cells(anchor)
	if not manual_cells_valid(cells):
		set_status("MANUAL_INVALID")
		return
	var ship_id := manual_active_id
	for cell in cells:
		player_board[cell.y][cell.x] = ship_id
	player_ships[ship_id] = {"length": FLEET[ship_id], "cells": cells}
	manual_pending_ids.erase(ship_id)
	manual_active_id = manual_pending_ids[0] if not manual_pending_ids.is_empty() else -1
	start_button.disabled = manual_active_id >= 0
	rotate_button.disabled = manual_active_id < 0
	update_manual_prompt()
	refresh_ship_models()
	queue_redraw()


func pick_up_manual_ship(ship_id: int) -> void:
	if not player_ships.has(ship_id):
		return
	var ship: Dictionary = player_ships[ship_id]
	var cells: Array = ship.cells
	manual_horizontal = cells.size() == 1 or cells[0].y == cells[1].y
	for cell in cells:
		player_board[cell.y][cell.x] = -1
	player_ships.erase(ship_id)
	manual_pending_ids.erase(ship_id)
	manual_pending_ids.push_front(ship_id)
	manual_active_id = ship_id
	start_button.disabled = true
	rotate_button.disabled = false
	update_rotate_button()
	update_manual_prompt()
	refresh_ship_models()
	queue_redraw()


func update_manual_prompt() -> void:
	if manual_active_id >= 0:
		set_status("MANUAL_PLACE", [FLEET[manual_active_id], player_ships.size()])
		set_helper("MANUAL_HELPER")
	else:
		set_status("MANUAL_READY")
		set_helper("MANUAL_READY_HELPER")


func _ready() -> void:
	seed(hash(Time.get_datetime_string_from_system()) ^ Time.get_ticks_usec())
	localization = LOCALIZATION_SCRIPT.new()
	localization.setup()
	audio_director = AUDIO_DIRECTOR_SCRIPT.new()
	audio_director.name = "AudioDirector"
	add_child(audio_director)
	audio_director.setup()
	build_interface()
	build_3d_ship_views()
	apply_language()
	new_battle()
	set_process(true)
	queue_redraw()


func build_interface() -> void:
	water_layer = ColorRect.new()
	water_layer.name = "FleckyWaterLayer"
	water_layer.position = Vector2(0, 125)
	water_layer.size = Vector2(1440, 675)
	water_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	water_layer.z_index = -10
	var water_material := ShaderMaterial.new()
	water_material.shader = WATER_SHADER
	water_material.set_shader_parameter("ripple_normal", WATER_RIPPLE_NORMAL)
	water_layer.material = water_material
	add_child(water_layer)

	# Boards lie between the sea and a second pass of the same waves, which washes
	# over their rims. Ships, marks and captions are drawn above both.
	board_layer = Node2D.new()
	board_layer.name = "BoardLayer"
	board_layer.z_index = -9
	board_layer.draw.connect(draw_board_surfaces)
	add_child(board_layer)
	wash_layer = water_layer.duplicate()
	wash_layer.name = "BoardWash"
	wash_layer.z_index = -8
	var wash_material := water_material.duplicate()
	wash_material.set_shader_parameter("wash", true)
	wash_layer.material = wash_material
	add_child(wash_layer)

	title_label = make_label("МОРСКАЯ ДУЭЛЬ", 34, Color("eaf8ff"), HORIZONTAL_ALIGNMENT_CENTER)
	title_label.position = Vector2(370, 24)
	title_label.size = Vector2(700, 50)
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	title_label.add_theme_constant_override("shadow_offset_x", 3)
	title_label.add_theme_constant_override("shadow_offset_y", 4)

	status_label = make_label("", 22, Color("bcecff"), HORIZONTAL_ALIGNMENT_CENTER)
	status_label.position = Vector2(240, 78)
	status_label.size = Vector2(960, 38)

	helper_label = make_label("", 17, Color("91b8c9"), HORIZONTAL_ALIGNMENT_CENTER)
	helper_label.position = Vector2(170, 815)
	helper_label.size = Vector2(1100, 28)
	helper_label.add_theme_constant_override("line_spacing", 0)

	rotate_button = make_button("↻  ГОРИЗОНТАЛЬНО", Vector2(50, 852), Vector2(220, 42), Color("314d5d"))
	rotate_button.pressed.connect(rotate_manual_ship)
	rotate_button.hide()
	manual_button = make_button("РУЧНАЯ РАССТАНОВКА", Vector2(300, 852), Vector2(260, 42), Color("245c73"))
	manual_button.pressed.connect(begin_manual_placement)
	reroll_button = make_button("↻  СЛУЧАЙНЫЙ ФЛОТ", Vector2(590, 852), Vector2(260, 42))
	reroll_button.pressed.connect(_on_reroll_pressed)
	start_button = make_button("В БОЙ!", Vector2(880, 852), Vector2(180, 42), Color("c96b35"))
	start_button.pressed.connect(_on_start_pressed)
	restart_button = make_button("НОВЫЙ БОЙ", Vector2(610, 852), Vector2(220, 42), Color("287da0"))
	restart_button.pressed.connect(_on_restart_pressed)
	restart_button.hide()
	settings_button = make_button("ЗВУК", Vector2(1240, 31), Vector2(140, 40), Color("314d5d"))
	settings_button.pressed.connect(open_audio_settings)
	camera_button = make_button("ВИД: СВЕРХУ", Vector2(60, 31), Vector2(220, 40), Color("314d5d"))
	camera_button.pressed.connect(toggle_camera)
	language_button = make_button("РУССКИЙ", Vector2(1010, 31), Vector2(210, 40), Color("314d5d"))
	language_button.pressed.connect(cycle_language)
	build_audio_settings()


func make_label(text: String, font_size: int, color: Color, alignment: HorizontalAlignment, target_parent: Node = null) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.z_index = 20
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	(target_parent if is_instance_valid(target_parent) else self).add_child(label)
	return label


func make_button(text: String, pos: Vector2, button_size: Vector2, accent := Color("245c73"), target_parent: Node = null) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = button_size
	button.z_index = 20
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 17)
	var normal := StyleBoxFlat.new()
	normal.bg_color = accent
	normal.border_color = accent.lightened(0.22)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(9)
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 5
	var hover := normal.duplicate()
	hover.bg_color = accent.lightened(0.12)
	hover.border_color = Color("9be7ff")
	var pressed := normal.duplicate()
	pressed.bg_color = accent.darkened(0.15)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	(target_parent if is_instance_valid(target_parent) else self).add_child(button)
	return button


func build_audio_settings() -> void:
	settings_overlay = ColorRect.new()
	settings_overlay.name = "AudioSettingsOverlay"
	settings_overlay.position = Vector2.ZERO
	settings_overlay.size = Vector2(1440, 900)
	settings_overlay.color = Color(0.012, 0.035, 0.05, 0.86)
	settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_overlay.z_index = 100
	add_child(settings_overlay)

	var panel := Panel.new()
	panel.position = Vector2(455, 220)
	panel.size = Vector2(530, 450)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("0b2735")
	panel_style.border_color = Color("5b9fb3")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(16)
	panel_style.shadow_color = Color(0, 0, 0, 0.55)
	panel_style.shadow_size = 18
	panel.add_theme_stylebox_override("panel", panel_style)
	settings_overlay.add_child(panel)

	audio_title_label = make_label("ЗВУК И МУЗЫКА", 28, Color("e4f8ff"), HORIZONTAL_ALIGNMENT_CENTER, panel)
	audio_title_label.position = Vector2(45, 28)
	audio_title_label.size = Vector2(440, 44)

	audio_music_label = make_label("МУЗЫКА", 18, Color("abd9e5"), HORIZONTAL_ALIGNMENT_LEFT, panel)
	audio_music_label.position = Vector2(58, 105)
	audio_music_label.size = Vector2(250, 30)
	music_value_label = make_label("", 18, Color("e4f8ff"), HORIZONTAL_ALIGNMENT_RIGHT, panel)
	music_value_label.position = Vector2(390, 105)
	music_value_label.size = Vector2(80, 30)
	music_slider = make_volume_slider(panel, Vector2(58, 143), audio_director.music_volume * 100.0)
	music_slider.value_changed.connect(_on_music_volume_changed)
	music_slider.drag_ended.connect(_on_audio_slider_drag_ended)

	audio_effects_label = make_label("ЭФФЕКТЫ", 18, Color("abd9e5"), HORIZONTAL_ALIGNMENT_LEFT, panel)
	audio_effects_label.position = Vector2(58, 220)
	audio_effects_label.size = Vector2(250, 30)
	sound_value_label = make_label("", 18, Color("e4f8ff"), HORIZONTAL_ALIGNMENT_RIGHT, panel)
	sound_value_label.position = Vector2(390, 220)
	sound_value_label.size = Vector2(80, 30)
	sound_slider = make_volume_slider(panel, Vector2(58, 258), audio_director.sound_volume * 100.0)
	sound_slider.value_changed.connect(_on_sound_volume_changed)
	sound_slider.drag_ended.connect(_on_audio_slider_drag_ended)

	audio_hint_label = make_label("Треки сменяют друг друга и повторяются по кругу.", 15, Color("7faab8"), HORIZONTAL_ALIGNMENT_CENTER, panel)
	audio_hint_label.position = Vector2(40, 315)
	audio_hint_label.size = Vector2(450, 28)
	audio_close_button = make_button("ГОТОВО", Vector2(165, 370), Vector2(200, 48), Color("287da0"), panel)
	audio_close_button.pressed.connect(close_audio_settings)
	update_audio_value_labels()
	settings_overlay.hide()


func make_volume_slider(parent: Control, pos: Vector2, initial_value: float) -> HSlider:
	var slider := HSlider.new()
	slider.position = pos
	slider.size = Vector2(412, 36)
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = initial_value
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(slider)
	return slider


func open_audio_settings() -> void:
	settings_overlay.show()
	settings_overlay.move_to_front()


func close_audio_settings() -> void:
	audio_director.save_settings()
	settings_overlay.hide()


func _on_music_volume_changed(value: float) -> void:
	audio_director.set_music_volume(value / 100.0)
	update_audio_value_labels()


func _on_sound_volume_changed(value: float) -> void:
	audio_director.set_sound_volume(value / 100.0)
	update_audio_value_labels()


func _on_audio_slider_drag_ended(_value_changed: bool) -> void:
	audio_director.save_settings()


func update_audio_value_labels() -> void:
	if is_instance_valid(music_value_label):
		music_value_label.text = "%d%%" % roundi(music_slider.value)
	if is_instance_valid(sound_value_label):
		sound_value_label.text = "%d%%" % roundi(sound_slider.value)


func build_3d_ship_views() -> void:
	var player_view := create_ship_viewport("PlayerShipViewport")
	player_ship_viewport = player_view.viewport
	player_model_root = player_view.model_root
	var enemy_view := create_ship_viewport("EnemyShipViewport")
	enemy_ship_viewport = enemy_view.viewport
	enemy_model_root = enemy_view.model_root


func create_ship_viewport(view_name: String) -> Dictionary:
	var viewport := SubViewport.new()
	viewport.name = view_name
	viewport.size = Vector2i(500, 500)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)

	var model_root := Node3D.new()
	model_root.name = "FleetModels"
	viewport.add_child(model_root)

	var camera := Camera3D.new()
	camera.name = "FleetCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.0
	camera.position = Vector3(0, 14, 0)
	camera.rotation_degrees = Vector3(-90, 0, 0)
	camera.current = true
	viewport.add_child(camera)

	var key_light := DirectionalLight3D.new()
	key_light.name = "ColdSun"
	key_light.rotation_degrees = Vector3(-48, -32, -18)
	key_light.light_color = Color("d9f5ff")
	key_light.light_energy = 1.35
	key_light.shadow_enabled = true
	viewport.add_child(key_light)

	var fill_light := DirectionalLight3D.new()
	fill_light.name = "SeaFill"
	fill_light.rotation_degrees = Vector3(58, 142, 12)
	fill_light.light_color = Color("4ba6bd")
	fill_light.light_energy = 0.72
	viewport.add_child(fill_light)
	return {"viewport": viewport, "model_root": model_root}


func refresh_ship_models() -> void:
	if not is_instance_valid(player_model_root):
		return
	clear_model_root(player_model_root)
	clear_model_root(enemy_model_root)
	if player_ships.is_empty():
		return
	for ship_id in player_ships:
		var ship: Dictionary = player_ships[ship_id]
		var sunk := is_ship_sunk(ship, player_shots)
		add_ship_model(player_model_root, ship_id, ship, false, sunk)
	for ship_id in enemy_ships:
		var ship: Dictionary = enemy_ships[ship_id]
		var sunk := is_ship_sunk(ship, enemy_shots)
		if sunk or phase == Phase.OVER:
			add_ship_model(enemy_model_root, ship_id, ship, true, sunk)


func clear_model_root(model_root: Node3D) -> void:
	for child in model_root.get_children():
		model_root.remove_child(child)
		child.free()


func add_ship_model(model_root: Node3D, ship_id: int, ship: Dictionary, enemy: bool, sunk: bool) -> void:
	var cells: Array = ship.cells
	var min_cell: Vector2i = cells[0]
	var max_cell: Vector2i = cells[0]
	for cell in cells:
		min_cell.x = mini(min_cell.x, cell.x)
		min_cell.y = mini(min_cell.y, cell.y)
		max_cell.x = maxi(max_cell.x, cell.x)
		max_cell.y = maxi(max_cell.y, cell.y)
	var horizontal := min_cell.y == max_cell.y
	var center_cell := (Vector2(min_cell) + Vector2(max_cell)) * 0.5
	var ship_model := create_ship_model(ship.length, enemy, sunk)
	ship_model.name = "Ship_%d_%d" % [ship.length, ship_id]
	ship_model.position = Vector3(center_cell.x - 4.5, -0.02 if sunk else 0.0, center_cell.y - 4.5)
	ship_model.rotation.y = 0.0 if horizontal else -PI * 0.5
	if sunk:
		ship_model.rotation.x = deg_to_rad(11.0 if ship_id % 2 == 0 else -9.0)
		ship_model.rotation.z = deg_to_rad(-7.0 if ship_id % 2 == 0 else 8.0)
	ship_model.set_meta("wave_offset", float(ship_id) * 0.91 + (2.4 if enemy else 0.0))
	ship_model.set_meta("base_y", ship_model.position.y)
	ship_model.set_meta("base_rotation_x", ship_model.rotation.x)
	ship_model.set_meta("base_rotation_z", ship_model.rotation.z)
	ship_model.set_meta("sunk", sunk)
	model_root.add_child(ship_model)


func create_ship_model(length: int, enemy: bool, sunk: bool) -> Node3D:
	if length == 4:
		return preload("res://scripts/leviathan.gd").build(enemy, sunk)
	if length == 3:
		return preload("res://scripts/burevestnik.gd").build(enemy, sunk)
	if length == 2:
		return preload("res://scripts/igla.gd").build(enemy, sunk)
	return preload("res://scripts/shmel.gd").build(enemy, sunk)


func new_battle() -> void:
	var player_fleet := generate_fleet()
	var enemy_fleet := generate_fleet()
	player_board = player_fleet.board
	player_ships = player_fleet.ships
	enemy_board = enemy_fleet.board
	enemy_ships = enemy_fleet.ships
	player_shots = make_grid(0)
	enemy_shots = make_grid(0)
	ai_known = make_grid(-1)
	ai_remaining_lengths = FLEET.duplicate()
	phase = Phase.PREPARE
	restart_confirm = 0.0
	update_restart_button()
	projectile.clear()
	impacts.clear()
	hover_cell = Vector2i(-1, -1)
	turn_number = 1
	player_shot_count = 0
	player_hit_count = 0
	player_streak = 0
	player_best_streak = 0
	ai_shot_count = 0
	ai_hit_count = 0
	manual_mode = false
	manual_pending_ids.clear()
	manual_active_id = -1
	manual_hover_cell = Vector2i(-1, -1)
	set_status("FLEET_READY")
	set_helper("PREP_HELPER")
	start_button.disabled = false
	manual_button.show()
	reroll_button.show()
	start_button.show()
	rotate_button.hide()
	restart_button.hide()
	refresh_ship_models()
	queue_redraw()


func _on_reroll_pressed() -> void:
	var fleet := generate_fleet()
	player_board = fleet.board
	player_ships = fleet.ships
	manual_mode = false
	manual_pending_ids.clear()
	manual_active_id = -1
	manual_hover_cell = Vector2i(-1, -1)
	set_status("REROLLED")
	set_helper("PREP_HELPER")
	start_button.disabled = false
	rotate_button.hide()
	refresh_ship_models()
	queue_redraw()


func _on_start_pressed() -> void:
	if player_ships.size() != FLEET.size():
		return
	phase = Phase.PLAYER_TURN
	manual_mode = false
	set_status("PLAYER_TURN")
	set_helper("BATTLE_HELPER")
	manual_button.hide()
	reroll_button.hide()
	start_button.hide()
	rotate_button.hide()
	restart_button.show()
	queue_redraw()


func make_grid(value: int) -> Array:
	var result: Array = []
	for y in GRID:
		var row: Array = []
		for x in GRID:
			row.append(value)
		result.append(row)
	return result


func generate_fleet() -> Dictionary:
	for restart in 100:
		var board := make_grid(-1)
		var ships: Dictionary = {}
		var failed := false
		for ship_id in FLEET.size():
			var length: int = FLEET[ship_id]
			var placed := false
			for attempt in 500:
				var horizontal := randf() < 0.5
				var x := randi_range(0, GRID - (length if horizontal else 1))
				var y := randi_range(0, GRID - (1 if horizontal else length))
				var cells: Array[Vector2i] = []
				for offset in length:
					cells.append(Vector2i(x + (offset if horizontal else 0), y + (0 if horizontal else offset)))
				if can_place(board, cells):
					for cell in cells:
						board[cell.y][cell.x] = ship_id
					ships[ship_id] = {"length": length, "cells": cells}
					placed = true
					break
			if not placed:
				failed = true
				break
		if not failed:
			return {"board": board, "ships": ships}
	push_error("Не удалось расставить флот")
	return {"board": make_grid(-1), "ships": {}}


func can_place(board: Array, cells: Array[Vector2i]) -> bool:
	for cell in cells:
		for ny in range(maxi(0, cell.y - 1), mini(GRID, cell.y + 2)):
			for nx in range(maxi(0, cell.x - 1), mini(GRID, cell.x + 2)):
				if board[ny][nx] != -1:
					return false
	return true


func _process(delta: float) -> void:
	sea_time += delta
	if restart_confirm > 0.0:
		restart_confirm -= delta
		if restart_confirm <= 0.0:
			update_restart_button()
	animate_ship_models()
	for impact in impacts:
		impact.age += delta
	for index in range(impacts.size() - 1, -1, -1):
		if impacts[index].age > 1.25:
			impacts.remove_at(index)

	if not projectile.is_empty():
		projectile.elapsed += delta
		if projectile.elapsed >= projectile.duration:
			var finished := projectile.duplicate()
			projectile.clear()
			resolve_shot(finished.attacker, finished.cell)

	if phase == Phase.AI_THINK:
		ai_delay -= delta
		if ai_delay <= 0.0:
			begin_ai_shot()
	queue_redraw()
	board_layer.queue_redraw()


func animate_ship_models() -> void:
	for model_root in [player_model_root, enemy_model_root]:
		if not is_instance_valid(model_root):
			continue
		for ship_model in model_root.get_children():
			var wave_offset: float = ship_model.get_meta("wave_offset", 0.0)
			var base_y: float = ship_model.get_meta("base_y", 0.0)
			var base_x: float = ship_model.get_meta("base_rotation_x", 0.0)
			var base_z: float = ship_model.get_meta("base_rotation_z", 0.0)
			var sunk: bool = ship_model.get_meta("sunk", false)
			var strength := 0.008 if sunk else 0.020
			ship_model.position.y = base_y + sin(sea_time * 1.18 + wave_offset) * strength
			ship_model.rotation.x = base_x + sin(sea_time * 0.72 + wave_offset * 1.37) * (0.006 if sunk else 0.014)
			ship_model.rotation.z = base_z + sin(sea_time * 0.91 + wave_offset * 0.83) * (0.008 if sunk else 0.018)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(settings_overlay) and settings_overlay.visible:
		close_audio_settings()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(settings_overlay) and settings_overlay.visible:
		return
	if phase == Phase.PREPARE:
		if manual_mode and event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_R or event.physical_keycode == KEY_R):
			rotate_manual_ship()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseMotion:
			manual_hover_cell = point_to_cell(event.position, PLAYER_ORIGIN)
			queue_redraw()
			return
		if event is InputEventMouseButton and event.pressed:
			if manual_mode and event.button_index == MOUSE_BUTTON_RIGHT:
				rotate_manual_ship()
				get_viewport().set_input_as_handled()
				return
			if event.button_index == MOUSE_BUTTON_LEFT:
				var manual_cell := point_to_cell(event.position, PLAYER_ORIGIN)
				if is_valid_cell(manual_cell):
					var placed_ship_id: int = player_board[manual_cell.y][manual_cell.x]
					if placed_ship_id >= 0:
						manual_mode = true
						rotate_button.show()
						pick_up_manual_ship(placed_ship_id)
						get_viewport().set_input_as_handled()
						return
					elif manual_mode:
						place_manual_ship(manual_cell)
						get_viewport().set_input_as_handled()
						return
	if event is InputEventMouseMotion:
		hover_cell = point_to_cell(event.position, ENEMY_ORIGIN)
		if phase != Phase.PLAYER_TURN or not is_valid_cell(hover_cell) or enemy_shots[hover_cell.y][hover_cell.x] != 0:
			hover_cell = Vector2i(-1, -1)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if phase != Phase.PLAYER_TURN:
			return
		var cell := point_to_cell(event.position, ENEMY_ORIGIN)
		if is_valid_cell(cell) and enemy_shots[cell.y][cell.x] == 0:
			begin_projectile("player", cell)


func point_to_cell(point: Vector2, origin: Vector2) -> Vector2i:
	var viewport := player_ship_viewport if origin == PLAYER_ORIGIN else enemy_ship_viewport
	var camera: Camera3D = viewport.get_node("FleetCamera")
	var local_screen := point - origin
	var intersection = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(local_screen), camera.project_ray_normal(local_screen))
	if intersection == null:
		return Vector2i(-1, -1)
	var local := (Vector2(intersection.x, intersection.z) + Vector2(5, 5)) * CELL
	if local.x < 0.0 or local.y < 0.0 or local.x >= BOARD_SIZE or local.y >= BOARD_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(floori(local.x / CELL), floori(local.y / CELL))


func is_valid_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < GRID and cell.y < GRID


func pick_player_firing_origin() -> Vector2:
	var live_cells: Array[Vector2i] = []
	for ship in player_ships.values():
		if is_ship_sunk(ship, player_shots):
			continue
		for cell in ship.cells:
			if player_shots[cell.y][cell.x] != 2:
				live_cells.append(cell)
	if not live_cells.is_empty():
		return cell_center(PLAYER_ORIGIN, live_cells.pick_random())
	return PLAYER_ORIGIN + Vector2(BOARD_SIZE * 0.5, BOARD_SIZE + 22)


func begin_projectile(attacker: String, cell: Vector2i) -> void:
	var to_origin := ENEMY_ORIGIN if attacker == "player" else PLAYER_ORIGIN
	# Player shots launch from a random intact deck; AI shots launch from the horizon so enemy ship positions stay hidden.
	var start := pick_player_firing_origin() if attacker == "player" else ENEMY_ORIGIN + Vector2(BOARD_SIZE * 0.5, BOARD_SIZE + 22)
	var finish := to_origin + Vector2((cell.x + 0.5) * CELL, (cell.y + 0.5) * CELL)
	projectile = {
		"attacker": attacker,
		"cell": cell,
		"start": start,
		"finish": finish,
		"elapsed": 0.0,
		"duration": 0.72
	}
	phase = Phase.PLAYER_ANIM if attacker == "player" else Phase.AI_ANIM
	set_status("PLAYER_FIRE" if attacker == "player" else "ENEMY_FIRE")
	audio_director.play_shot()


func resolve_shot(attacker: String, cell: Vector2i) -> void:
	var target_board: Array = enemy_board if attacker == "player" else player_board
	var shots: Array = enemy_shots if attacker == "player" else player_shots
	var ships: Dictionary = enemy_ships if attacker == "player" else player_ships
	var hit: bool = target_board[cell.y][cell.x] >= 0
	shots[cell.y][cell.x] = 2 if hit else 1
	var origin := ENEMY_ORIGIN if attacker == "player" else PLAYER_ORIGIN
	impacts.append({"position": cell_center(origin, cell), "age": 0.0, "hit": hit})

	if attacker == "player":
		player_shot_count += 1
		if hit:
			player_hit_count += 1
			player_streak += 1
			player_best_streak = maxi(player_best_streak, player_streak)
		else:
			player_streak = 0
	else:
		ai_shot_count += 1
		if hit:
			ai_hit_count += 1
		ai_known[cell.y][cell.x] = 1 if hit else 0

	var sunk := false
	var sunk_length := 0
	if hit:
		var ship_id: int = target_board[cell.y][cell.x]
		sunk = is_ship_sunk(ships[ship_id], shots)
		if sunk:
			sunk_length = ships[ship_id].length
			if attacker == "player":
				mark_sunk_halo(shots, ships[ship_id].cells)
			else:
				mark_ai_sunk(ships[ship_id].cells, sunk_length)
	if hit:
		if sunk:
			audio_director.play_sink()
		else:
			audio_director.play_hit()
	else:
		audio_director.play_miss()

	if all_ships_sunk(ships, shots):
		phase = Phase.OVER
		restart_confirm = 0.0
		update_restart_button()
		var player_acc := roundi(100.0 * float(player_hit_count) / float(maxi(1, player_shot_count)))
		var ai_acc := roundi(100.0 * float(ai_hit_count) / float(maxi(1, ai_shot_count)))
		set_status("VICTORY" if attacker == "player" else "DEFEAT")
		set_helper("BATTLE_STATS", [turn_number, player_acc, ai_acc, player_best_streak], "VICTORY_HELPER" if attacker == "player" else "DEFEAT_HELPER")
		refresh_ship_models()
		queue_redraw()
		return
	refresh_ship_models()

	if attacker == "player":
		if hit:
			set_shot_status(true, hit, sunk, sunk_length)
			phase = Phase.PLAYER_TURN
			set_helper("PLAYER_EXTRA")
		else:
			set_shot_status(true, hit, sunk, sunk_length)
			phase = Phase.AI_THINK
			ai_delay = 1.05
	else:
		if hit:
			set_shot_status(false, hit, sunk, sunk_length)
			phase = Phase.AI_THINK
			ai_delay = 0.88
			set_helper("AI_EXTRA")
		else:
			set_shot_status(false, hit, sunk, sunk_length)
			phase = Phase.PLAYER_TURN
			turn_number += 1
			set_helper("TURN_HELPER", [turn_number])


func set_shot_status(player_attacked: bool, hit: bool, sunk: bool, length: int) -> void:
	if player_attacked:
		if sunk:
			set_status("PLAYER_SUNK", [length])
		else:
			set_status("PLAYER_HIT" if hit else "PLAYER_MISS")
		return
	if sunk:
		set_status("AI_SUNK", [length])
	else:
		set_status("AI_HIT" if hit else "AI_MISS")


func is_ship_sunk(ship: Dictionary, shots: Array) -> bool:
	for cell in ship.cells:
		if shots[cell.y][cell.x] != 2:
			return false
	return true


func all_ships_sunk(ships: Dictionary, shots: Array) -> bool:
	for ship in ships.values():
		if not is_ship_sunk(ship, shots):
			return false
	return true


func mark_sunk_halo(shots: Array, cells: Array) -> void:
	for cell in cells:
		for ny in range(maxi(0, cell.y - 1), mini(GRID, cell.y + 2)):
			for nx in range(maxi(0, cell.x - 1), mini(GRID, cell.x + 2)):
				if shots[ny][nx] == 0:
					shots[ny][nx] = 3


func mark_ai_sunk(cells: Array, length: int) -> void:
	var index := ai_remaining_lengths.find(length)
	if index >= 0:
		ai_remaining_lengths.remove_at(index)
	for cell in cells:
		ai_known[cell.y][cell.x] = 2
		for ny in range(maxi(0, cell.y - 1), mini(GRID, cell.y + 2)):
			for nx in range(maxi(0, cell.x - 1), mini(GRID, cell.x + 2)):
				if ai_known[ny][nx] == -1:
					ai_known[ny][nx] = 0


func begin_ai_shot() -> void:
	var cell := choose_ai_target()
	begin_projectile("ai", cell)


# This function intentionally reads only ai_known and the remaining ship lengths.
# It has no access to player_board, so it cannot peek at the player's fleet.
func choose_ai_target() -> Vector2i:
	var active_hits: Array[Vector2i] = []
	for y in GRID:
		for x in GRID:
			if ai_known[y][x] == 1:
				active_hits.append(Vector2i(x, y))

	var target_candidates: Array[Vector2i] = []
	if not active_hits.is_empty():
		if active_hits.size() >= 2:
			var same_row := true
			var same_column := true
			for hit in active_hits:
				same_row = same_row and hit.y == active_hits[0].y
				same_column = same_column and hit.x == active_hits[0].x
			if same_row:
				active_hits.sort_custom(func(a, b): return a.x < b.x)
				target_candidates.append(active_hits[0] + Vector2i.LEFT)
				target_candidates.append(active_hits[-1] + Vector2i.RIGHT)
			elif same_column:
				active_hits.sort_custom(func(a, b): return a.y < b.y)
				target_candidates.append(active_hits[0] + Vector2i.UP)
				target_candidates.append(active_hits[-1] + Vector2i.DOWN)
		if target_candidates.is_empty():
			for hit in active_hits:
				target_candidates.append_array([hit + Vector2i.LEFT, hit + Vector2i.RIGHT, hit + Vector2i.UP, hit + Vector2i.DOWN])
		target_candidates = target_candidates.filter(func(c): return is_valid_cell(c) and ai_known[c.y][c.x] == -1)
		if not target_candidates.is_empty():
			return target_candidates.pick_random()

	var weights := make_grid(0)
	for length in ai_remaining_lengths:
		var orientations: Array = [true] if length == 1 else [true, false]
		for horizontal in orientations:
			var max_x: int = GRID - (length if horizontal else 1)
			var max_y: int = GRID - (1 if horizontal else length)
			for y in range(max_y + 1):
				for x in range(max_x + 1):
					var placement: Array[Vector2i] = []
					var possible := true
					for offset in length:
						var cell := Vector2i(x + (offset if horizontal else 0), y + (0 if horizontal else offset))
						if ai_known[cell.y][cell.x] == 0 or ai_known[cell.y][cell.x] == 2:
							possible = false
							break
						placement.append(cell)
					if possible:
						for cell in placement:
							if ai_known[cell.y][cell.x] == -1:
								weights[cell.y][cell.x] += 1

	var best_weight := -1
	var best_cells: Array[Vector2i] = []
	for y in GRID:
		for x in GRID:
			if ai_known[y][x] != -1:
				continue
			var weight: int = weights[y][x]
			if weight > best_weight:
				best_weight = weight
				best_cells = [Vector2i(x, y)]
			elif weight == best_weight:
				best_cells.append(Vector2i(x, y))
	if best_cells.is_empty():
		for y in GRID:
			for x in GRID:
				if ai_known[y][x] == -1:
					best_cells.append(Vector2i(x, y))
	return best_cells.pick_random()


func cell_center(origin: Vector2, cell: Vector2i) -> Vector2:
	return origin + Vector2((cell.x + 0.5) * CELL, (cell.y + 0.5) * CELL)


func _draw() -> void:
	draw_background()
	draw_board(PLAYER_ORIGIN, localization.text("PLAYER_BOARD"), player_shots)
	draw_board(ENEMY_ORIGIN, localization.text("ENEMY_BOARD"), enemy_shots)
	draw_manual_placement_ghost()
	draw_enemy_fleet_status()
	if is_valid_cell(hover_cell) and phase == Phase.PLAYER_TURN:
		var hover_rect := Rect2(ENEMY_ORIGIN + Vector2(hover_cell) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))
		var corners := projected_rect(hover_rect)
		draw_colored_polygon(corners, Color(0.95, 0.82, 0.35, 0.24))
		draw_polyline(corners + PackedVector2Array([corners[0]]), Color("f4d566"), 2.0, true)
	for impact in impacts:
		draw_impact(impact)
	if not projectile.is_empty():
		draw_projectile()


func draw_manual_placement_ghost() -> void:
	if phase != Phase.PREPARE or not is_valid_cell(manual_hover_cell):
		return
	var occupied_ship_id: int = player_board[manual_hover_cell.y][manual_hover_cell.x]
	if occupied_ship_id >= 0:
		var occupied_ship: Dictionary = player_ships[occupied_ship_id]
		for cell in occupied_ship.cells:
			var rect := Rect2(PLAYER_ORIGIN + Vector2(cell) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))
			var corners := projected_rect(rect)
			draw_colored_polygon(corners, Color(0.95, 0.82, 0.35, 0.22))
			draw_polyline(corners + PackedVector2Array([corners[0]]), Color("f4d566"), 2.0, true)
		return
	if not manual_mode or manual_active_id < 0:
		return
	var candidate := manual_candidate_cells(manual_hover_cell)
	var valid := manual_cells_valid(candidate)
	var fill := Color(0.25, 0.90, 0.62, 0.25) if valid else Color(0.94, 0.25, 0.20, 0.28)
	var edge := Color("68e5aa") if valid else Color("ef6259")
	for cell in candidate:
		if not is_valid_cell(cell):
			continue
		var rect := Rect2(PLAYER_ORIGIN + Vector2(cell) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))
		var corners := projected_rect(rect)
		draw_colored_polygon(corners, fill)
		draw_polyline(corners + PackedVector2Array([corners[0]]), edge, 2.0, true)


func draw_enemy_fleet_status() -> void:
	if enemy_ships.is_empty():
		return
	var alive := 0
	for ship_id in enemy_ships:
		if not is_ship_sunk(enemy_ships[ship_id], enemy_shots):
			alive += 1
	var baseline := project_board_point(ENEMY_ORIGIN + Vector2(0, BOARD_SIZE)) + Vector2(0, 33)
	draw_sea_label(
		baseline + Vector2(0, 5),
		localization.text("FLEET_COUNT", [alive]),
		HORIZONTAL_ALIGNMENT_LEFT,
		112,
		15,
		Color("9bcbd8")
	)
	var cursor_x := baseline.x + 112.0
	for ship_id in FLEET.size():
		var length: int = FLEET[ship_id]
		var sunk := is_ship_sunk(enemy_ships[ship_id], enemy_shots)
		var width := 8.0 + length * 7.0
		var center_y := baseline.y
		var silhouette := PackedVector2Array([
			Vector2(cursor_x, center_y),
			Vector2(cursor_x + 5, center_y - 5),
			Vector2(cursor_x + width - 4, center_y - 5),
			Vector2(cursor_x + width, center_y),
			Vector2(cursor_x + width - 4, center_y + 5),
			Vector2(cursor_x + 5, center_y + 5)
		])
		var hull_color := Color(0.20, 0.31, 0.35, 0.72) if sunk else Color("9bd7e3")
		draw_colored_polygon(silhouette, hull_color)
		draw_polyline(silhouette + PackedVector2Array([silhouette[0]]), Color("d9f7ff") if not sunk else Color(0.35, 0.42, 0.44, 0.62), 1.0, true)
		for segment in range(1, length):
			var marker_x := cursor_x + 5.0 + segment * 7.0
			draw_line(Vector2(marker_x, center_y - 3), Vector2(marker_x, center_y + 3), Color(0.08, 0.22, 0.27, 0.72), 1.0)
		if sunk:
			draw_line(Vector2(cursor_x + 1, center_y - 7), Vector2(cursor_x + width - 1, center_y + 7), Color("b65348"), 2.0, true)
		cursor_x += width + 7.0


func draw_background() -> void:
	draw_rect(Rect2(0, 0, 1440, 125), Color("071d2b"))
	# The central band stays transparent here so the animated Flecky water layer
	# behind the board remains visible through the translucent grid tiles.
	draw_rect(Rect2(0, 800, 1440, 100), Color("071d2b"))
	draw_line(Vector2(0, 124), Vector2(1440, 124), Color(0.38, 0.78, 0.9, 0.28), 2.0)


func draw_board_surfaces() -> void:
	draw_board_surface(PLAYER_ORIGIN, "player_corners")
	draw_board_surface(ENEMY_ORIGIN, "enemy_corners")


func draw_board_surface(origin: Vector2, corners_parameter: String) -> void:
	var corners := projected_rect(Rect2(origin, Vector2(BOARD_SIZE, BOARD_SIZE)))
	var local_corners := PackedVector2Array()
	for corner in corners:
		local_corners.append(corner - wash_layer.position)
	wash_layer.material.set_shader_parameter(corners_parameter, local_corners)

	board_layer.draw_colored_polygon(corners, Color("0c516b"))
	for y in GRID:
		for x in GRID:
			var rect := Rect2(origin + Vector2(x, y) * CELL + Vector2(1, 1), Vector2(CELL - 2, CELL - 2))
			var pulse := sin(sea_time * 0.7 + x * 0.48 + y * 0.71) * 0.012
			var tile_color := Color(0.035 + pulse, 0.31 + pulse, 0.42 + pulse, 0.78)
			if (x + y) % 2 == 0:
				tile_color = tile_color.lightened(0.035)
			board_layer.draw_colored_polygon(projected_rect(rect), tile_color)
	for line in range(GRID + 1):
		var offset := line * CELL
		board_layer.draw_line(project_board_point(origin + Vector2(offset, 0)), project_board_point(origin + Vector2(offset, BOARD_SIZE)), Color(0.39, 0.78, 0.85, 0.24), 1.0, true)
		board_layer.draw_line(project_board_point(origin + Vector2(0, offset)), project_board_point(origin + Vector2(BOARD_SIZE, offset)), Color(0.39, 0.78, 0.85, 0.24), 1.0, true)
	board_layer.draw_polyline(corners + PackedVector2Array([corners[0]]), Color("75c8db"), 2.0, true)


# A dark rim keeps captions readable over foam and glints.
func draw_sea_label(pos: Vector2, text: String, alignment: HorizontalAlignment, width: float, font_size: int, color: Color) -> void:
	draw_string_outline(ThemeDB.fallback_font, pos, text, alignment, width, font_size, 6, Color(0.012, 0.07, 0.11, 0.85))
	draw_string(ThemeDB.fallback_font, pos, text, alignment, width, font_size, color)


func draw_board(origin: Vector2, board_title: String, shots: Array) -> void:
	var title_pos := Vector2(origin.x, project_board_point(origin).y - 64)
	draw_sea_label(title_pos, board_title, HORIZONTAL_ALIGNMENT_CENTER, BOARD_SIZE, 22, Color("d7f5ff"))
	var ship_viewport := player_ship_viewport if origin == PLAYER_ORIGIN else enemy_ship_viewport
	if is_instance_valid(ship_viewport):
		# The viewport camera has already projected the 3D models.
		draw_texture_rect(ship_viewport.get_texture(), Rect2(origin, Vector2(BOARD_SIZE, BOARD_SIZE)), false)

	var grid_letters: String = localization.text("GRID_LETTERS")
	for x in GRID:
		var letter_pos := project_board_point(origin + Vector2((x + 0.5) * CELL, 0)) + Vector2(-CELL * 0.5, -11)
		draw_sea_label(letter_pos, grid_letters.substr(x, 1), HORIZONTAL_ALIGNMENT_CENTER, CELL, 16, Color("82bbcd"))
	for y in GRID:
		var number_pos := project_board_point(origin + Vector2(0, y * CELL + CELL * 0.5)) + Vector2(-34, 7)
		draw_sea_label(number_pos, str(y + 1), HORIZONTAL_ALIGNMENT_RIGHT, 26, 16, Color("82bbcd"))
	for y in GRID:
		for x in GRID:
			if shots[y][x] == 1:
				draw_miss(project_board_point(cell_center(origin, Vector2i(x, y))))
			elif shots[y][x] == 2:
				draw_hit(project_board_point(cell_center(origin, Vector2i(x, y))))
			elif shots[y][x] == 3:
				draw_halo_mark(project_board_point(cell_center(origin, Vector2i(x, y))))


func draw_halo_mark(center: Vector2) -> void:
	draw_circle(center, 3.0, Color(0.55, 0.83, 0.90, 0.42))
	draw_arc(center, 6.0, 0, TAU, 16, Color(0.55, 0.83, 0.90, 0.22), 1.2, true)


func draw_miss(center: Vector2) -> void:
	var ripple := 8.0 + sin(sea_time * 2.5 + center.x) * 1.2
	draw_arc(center, ripple, 0, TAU, 24, Color("b7eaf3"), 2.0, true)
	draw_circle(center, 2.6, Color("d9f8ff"))


func draw_hit(center: Vector2) -> void:
	var flicker := sin(sea_time * 8.0 + center.y) * 2.0
	draw_circle(center, 13.0, Color(0.12, 0.04, 0.02, 0.75))
	draw_circle(center + Vector2(0, -3), 7.0 + flicker * 0.2, Color("e24b27"))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-5, 2), center + Vector2(0, -17 - flicker), center + Vector2(5, 2)
	]), Color("ffd05c"))
	draw_line(center + Vector2(-10, -10), center + Vector2(10, 10), Color("33110b"), 3.0)
	draw_line(center + Vector2(10, -10), center + Vector2(-10, 10), Color("33110b"), 3.0)


func draw_impact(impact: Dictionary) -> void:
	var t: float = impact.age / 1.25
	var center: Vector2 = project_board_point(impact.position)
	if impact.hit:
		var radius := 12.0 + t * 38.0
		draw_circle(center, radius, Color(1.0, 0.38, 0.09, maxf(0.0, 0.35 * (1.0 - t))))
		for spoke in 10:
			var angle := spoke * TAU / 10.0 + 0.3
			var inner := center + Vector2.from_angle(angle) * (7.0 + t * 8.0)
			var outer := center + Vector2.from_angle(angle) * (22.0 + t * 48.0)
			draw_line(inner, outer, Color(1.0, 0.78, 0.27, 1.0 - t), 3.0)
	else:
		for ring in 3:
			var radius := 8.0 + ring * 8.0 + t * 35.0
			draw_arc(center, radius, 0, TAU, 32, Color(0.65, 0.94, 1.0, (1.0 - t) * (0.75 - ring * 0.14)), 2.5, true)
		for drop in 7:
			var angle := drop * TAU / 7.0
			var pos := center + Vector2(cos(angle), sin(angle) * 0.45) * (15.0 + sin(t * PI) * 38.0)
			draw_circle(pos + Vector2(0, -sin(t * PI) * 28.0), 3.0, Color(0.75, 0.96, 1.0, 1.0 - t))


func draw_projectile() -> void:
	var t: float = clampf(projectile.elapsed / projectile.duration, 0.0, 1.0)
	var start := project_board_point(projectile.start)
	var finish := project_board_point(projectile.finish)
	var base := start.lerp(finish, t)
	var arc_height := 180.0
	var pos := base + Vector2(0, -sin(t * PI) * arc_height)
	var prior_t := maxf(0.0, t - 0.055)
	var prior := start.lerp(finish, prior_t) + Vector2(0, -sin(prior_t * PI) * arc_height)
	draw_line(prior, pos, Color(1.0, 0.66, 0.22, 0.75), 5.0, true)
	draw_circle(pos, 12.0, Color(1.0, 0.45, 0.1, 0.16))
	draw_circle(pos, 6.0, Color("ffe4a1"))
	draw_circle(pos, 2.5, Color.WHITE)
