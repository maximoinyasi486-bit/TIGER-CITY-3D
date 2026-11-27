extends Node3D

const GRID_SIZE := 24
const TILE_SIZE := 2.0
const STARTING_CASH := 5000
const SAVE_PATH := "user://tiger_city_save.json"
const BUILDINGS := {
	"Residential": {"cost": 250, "color": Color("#e9b872"), "population": 12, "income": 18},
	"Shop": {"cost": 400, "color": Color("#63a9d8"), "population": 0, "income": 75},
	"Factory": {"cost": 600, "color": Color("#89939b"), "population": 0, "income": 55},
	"Park": {"cost": 180, "color": Color("#53a85e"), "population": 0, "income": 5},
	"Road": {"cost": 35, "color": Color("#41484c"), "population": 0, "income": 0}
}

var cash := STARTING_CASH
var population := 0
var happiness := 75
var selected_type := "Residential"
var city_cells: Dictionary = {}
var day := 1
var day_timer := 0.0
var camera_target := Vector3.ZERO
var camera_distance := 28.0
var camera: Camera3D
var buildings_root: Node3D
var status_label: Label
var stats_label: Label
var selected_label: Label
var sound_button: Button
var audio_manager: Node
var pointer_down := false
var pointer_dragged := false
var pointer_start := Vector2.ZERO
var pointer_last := Vector2.ZERO
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	audio_manager = preload("res://scripts/audio_manager.gd").new()
	audio_manager.name = "AudioManager"
	add_child(audio_manager)
	_build_world()
	_build_ui()
	_update_camera()
	_update_hud()
	_load_city(false)

func _process(delta: float) -> void:
	day_timer += delta
	if day_timer >= 20.0:
		day_timer -= 20.0
		_advance_day()

func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d6e5f0")
	env.ambient_light_energy = 0.75
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.light_energy = 1.15
	add_child(sun)
	camera = Camera3D.new()
	camera.name = "CityCamera"
	camera.current = true
	camera.fov = 48.0
	add_child(camera)
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(GRID_SIZE * TILE_SIZE + 10.0, GRID_SIZE * TILE_SIZE + 10.0)
	ground.mesh = ground_mesh
	ground.material_override = _material(Color("#739b5b"), 0.0)
	ground.position.y = -0.14
	add_child(ground)
	var lots := Node3D.new()
	lots.name = "Lots"
	add_child(lots)
	for z in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var lot := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(TILE_SIZE - 0.06, 0.12, TILE_SIZE - 0.06)
			lot.mesh = box
			lot.material_override = _material(Color("#8caf6c") if (x + z) % 2 == 0 else Color("#83a664"), 0.0)
			lot.position = _grid_position(x, z) + Vector3(0, -0.04, 0)
			lots.add_child(lot)
	buildings_root = Node3D.new()
	buildings_root.name = "Buildings"
	add_child(buildings_root)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)
	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 12
	top.offset_right = -12
	top.offset_bottom = 78
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 18)
	top.add_child(top_row)
	var title := Label.new()
	title.text = "TIGER CITY 3D  •  SIKU YA %d" % day
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	top_row.add_child(title)
	stats_label = Label.new()
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_label.add_theme_font_size_override("font_size", 18)
	top_row.add_child(stats_label)
	sound_button = Button.new()
	sound_button.custom_minimum_size = Vector2(112, 42)
	sound_button.pressed.connect(_toggle_sound)
	top_row.add_child(sound_button)
	_update_sound_button()
	var bottom := PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 12
	bottom.offset_top = -142
	bottom.offset_right = -12
	bottom.offset_bottom = -12
	root.add_child(bottom)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	bottom.add_child(controls)
	var info_row := HBoxContainer.new()
	controls.add_child(info_row)
	selected_label = Label.new()
	selected_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_child(selected_label)
	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.text = "Gusa eneo tupu kuweka jengo • Buruta kusogeza ramani"
	info_row.add_child(status_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	controls.add_child(buttons)
	for kind in ["Residential", "Shop", "Factory", "Park", "Road"]:
		var button := Button.new()
		button.text = _button_name(kind)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 52)
		button.pressed.connect(_select_building.bind(kind))
		buttons.add_child(button)
	var save_button := Button.new()
	save_button.text = "HIFADHI"
	save_button.custom_minimum_size = Vector2(96, 52)
	save_button.pressed.connect(_save_city)
	buttons.add_child(save_button)
	var load_button := Button.new()
	load_button.text = "PAKIA"
	load_button.custom_minimum_size = Vector2(82, 52)
	load_button.pressed.connect(_load_city.bind(true))
	buttons.add_child(load_button)

func _toggle_sound() -> void:
	var sound_enabled: bool = audio_manager.toggle()
	_update_sound_button()
	status_label.text = "Sauti imewashwa." if sound_enabled else "Sauti imezimwa."

func _update_sound_button() -> void:
	if is_instance_valid(sound_button) and is_instance_valid(audio_manager):
		sound_button.text = "SAUTI: ON" if audio_manager.enabled else "SAUTI: OFF"

func _button_name(kind: String) -> String:
	var names := {"Residential": "NYUMBA", "Shop": "DUKA", "Factory": "Kiwanda", "Park": "BUSTANI", "Road": "BARABARA"}
	return "%s\n$%d" % [names[kind], BUILDINGS[kind]["cost"]]

func _grid_position(x: int, z: int) -> Vector3:
	return Vector3((x - (GRID_SIZE - 1) / 2.0) * TILE_SIZE, 0.0, (z - (GRID_SIZE - 1) / 2.0) * TILE_SIZE)

func _material(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _make_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = _material(color)
	instance.position = pos
	parent.add_child(instance)
	return instance

func _make_building(x: int, z: int, kind: String) -> void:
	var data: Dictionary = BUILDINGS[kind]
	var building := Node3D.new()
	building.name = "%s_%d_%d" % [kind, x, z]
	building.position = _grid_position(x, z)
	buildings_root.add_child(building)
	var color: Color = data["color"]
	match kind:
		"Residential":
			var h := rng.randf_range(2.4, 4.2)
			_make_box(building, Vector3(1.25, h, 1.25), Vector3(0, h / 2.0 + 0.08, 0), color)
			_make_box(building, Vector3(1.34, 0.18, 1.34), Vector3(0, h + 0.17, 0), Color("#9b5545"))
			_make_box(building, Vector3(0.26, 0.55, 0.06), Vector3(0, 0.4, 0.66), Color("#e7e1c7"))
			for window_x in [-0.32, 0.32]:
				for floor_y in [1.05, 2.05]:
					if floor_y < h:
						_make_box(building, Vector3(0.22, 0.28, 0.035), Vector3(window_x, floor_y, 0.635), Color("#8bd3e8"))
		"Shop":
			_make_box(building, Vector3(1.55, 1.75, 1.45), Vector3(0, 0.96, 0), color)
			_make_box(building, Vector3(1.6, 0.22, 1.55), Vector3(0, 1.92, 0), Color("#f4d45d"))
			_make_box(building, Vector3(0.8, 0.42, 0.06), Vector3(0, 1.35, 0.76), Color("#f3f0e2"))
			_make_box(building, Vector3(0.32, 0.62, 0.04), Vector3(-0.49, 0.63, 0.76), Color("#b9e4ed"))
		"Factory":
			_make_box(building, Vector3(1.65, 1.55, 1.55), Vector3(0, 0.86, 0), color)
			_make_box(building, Vector3(0.42, 2.7, 0.42), Vector3(0.48, 2.08, -0.35), Color("#777d80"))
			_make_box(building, Vector3(0.8, 0.22, 1.72), Vector3(0, 1.72, 0), Color("#58656b"))
			for window_x in [-0.48, 0.0, 0.48]:
				_make_box(building, Vector3(0.24, 0.34, 0.04), Vector3(window_x, 0.96, 0.79), Color("#e5c875"))
		"Park":
			_make_box(building, Vector3(1.65, 0.12, 1.65), Vector3(0, 0.04, 0), Color("#5aa85a"))
			_make_box(building, Vector3(0.2, 0.035, 1.55), Vector3(0, 0.12, 0), Color("#d8c99a"))
			var trunk := MeshInstance3D.new()
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.12
			trunk_mesh.bottom_radius = 0.18
			trunk_mesh.height = 0.85
			trunk.mesh = trunk_mesh
			trunk.material_override = _material(Color("#76543b"))
			trunk.position = Vector3(0, 0.55, 0)
			building.add_child(trunk)
			var crown := MeshInstance3D.new()
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 0.62
			crown_mesh.height = 1.2
			crown.mesh = crown_mesh
			crown.material_override = _material(Color("#318449"))
			crown.position = Vector3(0, 1.3, 0)
			building.add_child(crown)
		"Road":
			_make_box(building, Vector3(1.9, 0.1, 1.9), Vector3(0, 0.08, 0), color)
			_make_box(building, Vector3(0.12, 0.025, 0.55), Vector3(0, 0.145, 0), Color("#f5e8a4"))

func _select_building(kind: String) -> void:
	selected_type = kind
	audio_manager.play_effect("select")
	status_label.text = "%s imechaguliwa — gusa eneo tupu kuweka" % _button_name(kind).split("\n")[0]
	_update_hud()

func _place_at_screen(screen_pos: Vector2) -> void:
	var origin := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	if absf(direction.y) < 0.001:
		return
	var distance := -origin.y / direction.y
	if distance < 0.0:
		return
	var point := origin + direction * distance
	var x := int(floor(point.x / TILE_SIZE + GRID_SIZE / 2.0))
	var z := int(floor(point.z / TILE_SIZE + GRID_SIZE / 2.0))
	if x < 0 or z < 0 or x >= GRID_SIZE or z >= GRID_SIZE:
		status_label.text = "Jenga nje ya mipaka ya mji."
		return
	var key := "%d,%d" % [x, z]
	if city_cells.has(key):
		status_label.text = "Eneo hili tayari lina jengo."
		return
	var cost: int = BUILDINGS[selected_type]["cost"]
	if cash < cost:
		status_label.text = "Fedha haitoshi! Unahitaji $%d." % cost
		return
	cash -= cost
	city_cells[key] = {"x": x, "z": z, "type": selected_type}
	_make_building(x, z, selected_type)
	_recalculate_city()
	audio_manager.play_effect("build")
	status_label.text = "%s limejengwa!" % selected_type
	_update_hud()

func _recalculate_city() -> void:
	population = 0
	var parks := 0
	for item in city_cells.values():
		var kind: String = item["type"]
		population += int(BUILDINGS[kind]["population"])
		if kind == "Park":
			parks += 1
	happiness = clampi(68 + parks * 5 - maxi(0, population - 120) / 10, 20, 100)

func _advance_day() -> void:
	day += 1
	var income := 0
	for item in city_cells.values():
		income += int(BUILDINGS[item["type"]]["income"])
	cash += income
	audio_manager.play_effect("income")
	status_label.text = "Siku mpya! Mapato ya kodi: +$%d" % income
	_update_hud()

func _update_hud() -> void:
	if is_instance_valid(stats_label):
		stats_label.text = "Siku %d   •   $%d   •   Watu %d   •   Furaha %d%%" % [day, cash, population, happiness]
	if is_instance_valid(selected_label):
		selected_label.text = "Ujenzi: %s  |  Gharama: $%d" % [selected_type, BUILDINGS[selected_type]["cost"]]

func _save_city() -> void:
	var payload := {"cash": cash, "population": population, "happiness": happiness, "day": day, "cells": city_cells.values()}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		status_label.text = "Imeshindikana kuhifadhi mchezo."
		return
	file.store_string(JSON.stringify(payload))
	status_label.text = "Mji umehifadhiwa kwenye kifaa hiki."

func _load_city(show_message: bool = true) -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		if show_message:
			status_label.text = "Hakuna mchezo uliohifadhiwa bado."
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("cells"):
		status_label.text = "Faili la hifadhi limeharibika."
		return
	for child in buildings_root.get_children():
		child.queue_free()
	city_cells.clear()
	cash = int(parsed.get("cash", STARTING_CASH))
	day = int(parsed.get("day", 1))
	for item in parsed["cells"]:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var x := int(item.get("x", -1))
		var z := int(item.get("z", -1))
		var kind := str(item.get("type", ""))
		if x >= 0 and z >= 0 and x < GRID_SIZE and z < GRID_SIZE and BUILDINGS.has(kind):
			city_cells["%d,%d" % [x, z]] = {"x": x, "z": z, "type": kind}
			_make_building(x, z, kind)
	_recalculate_city()
	_update_hud()
	if show_message:
		status_label.text = "Mji ulihifadhiwa umepakiwa."

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			camera_distance = maxf(12.0, camera_distance - 2.0)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			camera_distance = minf(48.0, camera_distance + 2.0)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_begin_pointer(event.position)
			else:
				_end_pointer(event.position)
	elif event is InputEventMouseMotion and pointer_down:
		_move_pointer(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_begin_pointer(event.position)
		else:
			_end_pointer(event.position)
	elif event is InputEventScreenDrag and pointer_down:
		_move_pointer(event.position)

func _begin_pointer(pos: Vector2) -> void:
	pointer_down = true
	pointer_dragged = false
	pointer_start = pos
	pointer_last = pos

func _move_pointer(pos: Vector2) -> void:
	if not pointer_down:
		return
	if pointer_start.distance_to(pos) > 10.0:
		pointer_dragged = true
	if pointer_dragged:
		var delta := pos - pointer_last
		camera_target += Vector3(-delta.x * 0.035, 0.0, delta.y * 0.035)
		_update_camera()
	pointer_last = pos

func _end_pointer(pos: Vector2) -> void:
	if pointer_down and not pointer_dragged and pointer_start.distance_to(pos) < 12.0:
		_place_at_screen(pos)
	pointer_down = false

func _update_camera() -> void:
	if not is_instance_valid(camera):
		return
	camera.global_position = camera_target + Vector3(0.0, camera_distance * 0.76, camera_distance * 0.76)
	camera.look_at(camera_target, Vector3.UP)
