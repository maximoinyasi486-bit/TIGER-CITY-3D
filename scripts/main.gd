extends Node3D
## TIGER-CITY-3D — Android-first city builder for Godot 4.4.
## Procedural 3D city assets are generated at runtime; no placeholder cube-only city.

const GRID := 4.0
const CITY_LIMIT := 96.0
const SAVE_PATH := "user://tiger_city_save.json"
const SAVE_VERSION := 2

const BUILD_COSTS := {
	"residential": 1200, "commercial": 1800, "industrial": 2200,
	"road": 120, "park": 650, "tree": 180,
	"power": 4200, "water": 3200, "clinic": 3800,
	"school": 3400, "police": 3600, "waste": 2800
}

var money := 25000
var population := 0
var income_per_minute := 0
var city_happiness := 100
var power_coverage := 100
var water_coverage := 100
var service_label: Label
var current_mode := "residential"
var city_items: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var traffic: Array[Node3D] = []
var placed_items: Array[Dictionary] = []
var occupied: Dictionary = {}
var status_label: Label
var money_label: Label
var population_label: Label
var mode_label: Label
var touch_start := Vector2.ZERO
var touch_moved := false
var touch_multi := false
var touch_points: Dictionary = {}
var pinch_distance := 0.0
var camera_dragging := false
var last_pointer := Vector2.ZERO
var autosave_elapsed := 0.0
var economy_elapsed := 0.0
var day_clock := 0.25
var sun: DirectionalLight3D
var world_environment: WorldEnvironment

func _ready() -> void:
	_setup_environment()
	_setup_world()
	_setup_camera()
	_setup_ui()
	_create_traffic()
	_load_city()
	_refresh_stats()

func _setup_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.27, 0.48)
	sky_material.sky_horizon_color = Color(0.72, 0.79, 0.84)
	sky_material.ground_bottom_color = Color(0.12, 0.15, 0.12)
	sky_material.ground_horizon_color = Color(0.35, 0.39, 0.32)
	environment.sky.sky_material = sky_material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.88)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

func _setup_world() -> void:
	city_items = Node3D.new()
	city_items.name = "CityItems"
	add_child(city_items)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(CITY_LIMIT * 2.5, CITY_LIMIT * 2.5)
	ground.mesh = ground_mesh
	ground.position.y = -0.12
	ground.material_override = _material(Color(0.24, 0.39, 0.22), 0.0, 0.92)
	add_child(ground)
	_create_city_edge()
	_create_starting_roads()

func _create_city_edge() -> void:
	for side in 4:
		var curb := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(CITY_LIMIT * 2.0, 0.35, 0.7) if side < 2 else Vector3(0.7, 0.35, CITY_LIMIT * 2.0)
		curb.mesh = mesh
		curb.position = Vector3(0, 0.02, -CITY_LIMIT if side == 0 else CITY_LIMIT) if side < 2 else Vector3(-CITY_LIMIT if side == 2 else CITY_LIMIT, 0.02, 0)
		curb.material_override = _material(Color(0.42, 0.45, 0.43))
		add_child(curb)

func _create_starting_roads() -> void:
	for x in range(-20, 21, 1):
		_add_city_item("road", Vector3(float(x) * GRID, 0, 0), false)
	for z in range(-20, 21, 1):
		_add_city_item("road", Vector3(0, 0, float(z) * GRID), false)

func _setup_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3.ZERO
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, 0, 42)
	camera.rotation_degrees = Vector3(-42, 0, 0)
	camera.current = true
	camera.fov = 55.0
	camera.near = 0.1
	camera.far = 500.0
	camera_pivot.add_child(camera)

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileHUD"
	add_child(layer)

	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 12
	top.offset_right = -12
	top.offset_bottom = 76
	layer.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 18)
	top.add_child(top_row)
	var title := Label.new()
	title.text = "TIGER CITY"
	title.add_theme_font_size_override("font_size", 21)
	top_row.add_child(title)
	money_label = Label.new()
	top_row.add_child(money_label)
	population_label = Label.new()
	top_row.add_child(population_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	var save_button := Button.new()
	save_button.text = "SAVE"
	save_button.custom_minimum_size = Vector2(84, 44)
	save_button.pressed.connect(_save_city)
	top_row.add_child(save_button)

	var bottom := PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 12
	bottom.offset_top = -174
	bottom.offset_right = -12
	bottom.offset_bottom = -12
	layer.add_child(bottom)
	var bottom_col := VBoxContainer.new()
	bottom.add_child(bottom_col)
	mode_label = Label.new()
	mode_label.text = "BUILD: RESIDENTIAL"
	bottom_col.add_child(mode_label)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	bottom_col.add_child(tools)
	_add_tool(tools, "Home", "residential")
	_add_tool(tools, "Shop", "commercial")
	_add_tool(tools, "Factory", "industrial")
	_add_tool(tools, "Road", "road")
	_add_tool(tools, "Park", "park")
	_add_tool(tools, "Tree", "tree")
	_add_tool(tools, "Bulldoze", "erase")
	var services := HBoxContainer.new()
	services.add_theme_constant_override("separation", 6)
	bottom_col.add_child(services)
	_add_tool(services, "Power", "power")
	_add_tool(services, "Water", "water")
	_add_tool(services, "Clinic", "clinic")
	_add_tool(services, "School", "school")
	_add_tool(services, "Police", "police")
	_add_tool(services, "Waste", "waste")
	service_label = Label.new()
	bottom_col.add_child(service_label)
	status_label = Label.new()
	status_label.text = "Tap a plot to build • Drag to orbit • Pinch/scroll to zoom"
	bottom_col.add_child(status_label)

func _add_tool(parent: HBoxContainer, caption: String, mode: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_set_mode.bind(mode))
	parent.add_child(button)

func _set_mode(mode: String) -> void:
	current_mode = mode
	mode_label.text = "MODE: " + mode.to_upper()
	_set_status("Selected " + mode + " • Cost: " + str(BUILD_COSTS.get(mode, 0)) + " coins")

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			camera_dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_camera(-3.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_camera(3.0)
	elif event is InputEventMouseMotion and camera_dragging:
		_apply_camera_drag(event.relative)

func _unhandled_input(event: InputEvent) -> void:
	# Touch gestures are handled only when GUI controls did not consume the event.
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			if touch_points.size() == 1:
				touch_start = event.position
				touch_moved = false
				touch_multi = false
			else:
				touch_multi = true
				touch_moved = true
				pinch_distance = _current_pinch_distance()
		else:
			if touch_points.size() == 1 and not touch_moved and not touch_multi:
				_place_at_screen_position(event.position)
			touch_points.erase(event.index)
			if touch_points.is_empty():
				touch_multi = false
			camera_dragging = false
	elif event is InputEventScreenDrag:
		touch_points[event.index] = event.position
		if touch_points.size() >= 2:
			touch_multi = true
			touch_moved = true
			var new_distance := _current_pinch_distance()
			if pinch_distance > 0.0:
				_zoom_camera((pinch_distance - new_distance) * 0.045)
			pinch_distance = new_distance
		elif event.position.distance_to(touch_start) > 12.0:
			touch_moved = true
			_apply_camera_drag(event.relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_place_at_screen_position(event.position)

func _current_pinch_distance() -> float:
	if touch_points.size() < 2:
		return 0.0
	var positions: Array = touch_points.values()
	var first_position: Vector2 = positions[0]
	var second_position: Vector2 = positions[1]
	return first_position.distance_to(second_position)

func _apply_camera_drag(relative: Vector2) -> void:
	camera_pivot.rotation.y -= relative.x * 0.006
	camera.rotation.x = clampf(camera.rotation.x - relative.y * 0.004, deg_to_rad(-72), deg_to_rad(-22))

func _zoom_camera(amount: float) -> void:
	camera.position.z = clampf(camera.position.z + amount, 18.0, 85.0)

func _place_at_screen_position(screen_position: Vector2) -> void:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	if hit == null:
		return
	var point: Vector3 = hit
	point.x = snappedf(point.x, GRID)
	point.z = snappedf(point.z, GRID)
	if absf(point.x) > CITY_LIMIT - GRID or absf(point.z) > CITY_LIMIT - GRID:
		_set_status("Outside city boundary")
		return
	if current_mode == "erase":
		_erase_at(point)
	else:
		_place_item(current_mode, point)

func _place_item(kind: String, point: Vector3) -> void:
	var key := _cell_key(point)
	if occupied.has(key):
		_set_status("Plot already occupied")
		return
	var cost: int = int(BUILD_COSTS.get(kind, 0))
	if money < cost:
		_set_status("Not enough coins")
		return
	money -= cost
	_add_city_item(kind, point, true)
	_refresh_stats()
	_set_status(kind.capitalize() + " built • -" + str(cost) + " coins")

func _cell_key(point: Vector3) -> String:
	return str(roundi(point.x / GRID)) + ":" + str(roundi(point.z / GRID))

func _add_city_item(kind: String, point: Vector3, record: bool) -> void:
	var root := Node3D.new()
	root.name = kind.capitalize()
	root.position = Vector3(point.x, 0, point.z)
	city_items.add_child(root)
	match kind:
		"road":
			_build_road(root)
		"residential":
			_build_building(root, 3, Color(0.77, 0.67, 0.48), "home")
		"commercial":
			_build_building(root, 4, Color(0.36, 0.61, 0.76), "shop")
		"industrial":
			_build_building(root, 3, Color(0.59, 0.61, 0.62), "factory")
		"park":
			_build_park(root)
		"tree":
			_build_tree(root)
		"power", "water", "clinic", "school", "police", "waste":
			_build_service(root, kind)
		_:
			root.queue_free()
			return
	occupied[_cell_key(point)] = true
	if record:
		placed_items.append({"kind": kind, "x": point.x, "z": point.z})

func _build_road(root: Node3D) -> void:
	_box(root, Vector3(GRID, 0.16, GRID), Vector3(0, 0.02, 0), Color(0.105, 0.12, 0.14), 0.0, 0.95)
	_box(root, Vector3(0.12, 0.025, GRID), Vector3(-1.72, 0.11, 0), Color(0.92, 0.82, 0.38))
	_box(root, Vector3(0.12, 0.025, GRID), Vector3(1.72, 0.11, 0), Color(0.92, 0.82, 0.38))
	for z in [-1.1, 0.0, 1.1]:
		_box(root, Vector3(0.09, 0.028, 0.48), Vector3(0, 0.115, z), Color(0.92, 0.91, 0.78))

func _build_building(root: Node3D, floors: int, paint: Color, style: String) -> void:
	var height := float(floors) * 2.35
	_box(root, Vector3(3.05, 0.28, 3.05), Vector3(0, 0.16, 0), Color(0.34, 0.34, 0.32))
	_box(root, Vector3(2.75, height, 2.75), Vector3(0, 0.3 + height * 0.5, 0), paint, 0.0, 0.35)
	var window_mat := _material(Color(0.12, 0.25, 0.32), 0.28, 0.18)
	var trim_mat := _material(Color(0.88, 0.84, 0.72))
	for floor_index in floors:
		var y := 0.65 + float(floor_index) * 2.35
		for side in 4:
			for window_index in 2:
				var offset := -0.72 if window_index == 0 else 0.72
				var size := Vector3(0.55, 0.9, 0.07) if side < 2 else Vector3(0.07, 0.9, 0.55)
				var pos := Vector3(offset, y, -1.39 if side == 0 else 1.39) if side < 2 else Vector3(-1.39 if side == 2 else 1.39, y, offset)
				_box_material(root, size, pos, window_mat)
		if style == "home":
			_box_material(root, Vector3(2.9, 0.12, 2.9), Vector3(0, y + 1.05, 0), trim_mat)
	if style == "shop":
		_box(root, Vector3(2.9, 0.8, 0.12), Vector3(0, 0.82, -1.43), Color(0.12, 0.29, 0.38))
		_box(root, Vector3(3.0, 0.22, 3.0), Vector3(0, height + 0.48, 0), Color(0.2, 0.28, 0.34))
	elif style == "factory":
		_box(root, Vector3(0.65, 2.0, 0.65), Vector3(0.8, height + 1.0, 0.8), Color(0.36, 0.37, 0.36))
		_box(root, Vector3(0.9, 0.2, 0.9), Vector3(0.8, height + 2.05, 0.8), Color(0.25, 0.26, 0.25))
	else:
		var roof := CylinderMesh.new()
		roof.top_radius = 0.0
		roof.bottom_radius = 2.0
		roof.height = 1.0
		var roof_node := MeshInstance3D.new()
		roof_node.mesh = roof
		roof_node.position.y = height + 0.78
		roof_node.material_override = _material(Color(0.52, 0.22, 0.16))
		root.add_child(roof_node)

func _build_service(root: Node3D, kind: String) -> void:
	var base_color := Color(0.35, 0.43, 0.52)
	var tower_height := 3.2
	match kind:
		"power":
			base_color = Color(0.83, 0.62, 0.20)
			tower_height = 4.2
			_box(root, Vector3(0.22, 3.4, 0.22), Vector3(0, 1.8, 0), Color(0.28, 0.29, 0.30))
			_box(root, Vector3(2.8, 0.12, 0.12), Vector3(0, 3.0, 0), Color(0.82, 0.78, 0.55))
		"water":
			base_color = Color(0.20, 0.53, 0.76)
			tower_height = 4.0
			var tank := MeshInstance3D.new()
			var tank_mesh := CylinderMesh.new()
			tank_mesh.top_radius = 1.0
			tank_mesh.bottom_radius = 1.0
			tank_mesh.height = 1.4
			tank.mesh = tank_mesh
			tank.position.y = 3.0
			tank.material_override = _material(base_color)
			root.add_child(tank)
		"clinic":
			base_color = Color(0.82, 0.86, 0.84)
		"school":
			base_color = Color(0.78, 0.66, 0.32)
		"police":
			base_color = Color(0.20, 0.32, 0.55)
		"waste":
			base_color = Color(0.34, 0.48, 0.31)
	_box(root, Vector3(3.0, 0.25, 3.0), Vector3(0, 0.14, 0), Color(0.30, 0.31, 0.30))
	if kind != "power" and kind != "water":
		_box(root, Vector3(2.65, tower_height, 2.65), Vector3(0, 0.25 + tower_height * 0.5, 0), base_color)
		_box(root, Vector3(1.1, 0.65, 0.08), Vector3(0, 1.0, -1.36), Color(0.92, 0.90, 0.76))
	else:
		_box(root, Vector3(2.2, 0.35, 2.2), Vector3(0, 0.5, 0), base_color)

func _build_park(root: Node3D) -> void:
	_box(root, Vector3(GRID, 0.12, GRID), Vector3(0, 0.05, 0), Color(0.22, 0.48, 0.22))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_build_tree_at(root, Vector3(x, 0.12, z), 0.75)
	_box(root, Vector3(0.55, 0.18, 2.2), Vector3(0, 0.2, 0), Color(0.68, 0.58, 0.4))

func _build_tree(root: Node3D) -> void:
	_build_tree_at(root, Vector3.ZERO, 1.0)

func _build_tree_at(root: Node3D, at: Vector3, scale_value: float) -> void:
	_box(root, Vector3(0.28, 1.4, 0.28) * scale_value, at + Vector3(0, 0.7, 0), Color(0.32, 0.2, 0.1))
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0 * scale_value
	crown_mesh.height = 2.0 * scale_value
	crown.mesh = crown_mesh
	crown.position = at + Vector3(0, 1.9 * scale_value, 0)
	crown.material_override = _material(Color(0.13, 0.38, 0.16), 0.0, 0.9)
	root.add_child(crown)

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color, metallic := 0.0, roughness := 0.72) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = at
	mesh_instance.material_override = _material(color, metallic, roughness)
	parent.add_child(mesh_instance)
	return mesh_instance

func _box_material(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = at
	mesh_instance.material_override = mat
	parent.add_child(mesh_instance)

func _material(color: Color, metallic := 0.0, roughness := 0.72) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

func _erase_at(point: Vector3) -> void:
	var key := _cell_key(point)
	if not occupied.has(key):
		_set_status("Nothing to remove here")
		return
	for index in range(placed_items.size() - 1, -1, -1):
		var entry: Dictionary = placed_items[index]
		if _cell_key(Vector3(float(entry.x), 0, float(entry.z))) == key:
			money += int(float(BUILD_COSTS.get(str(entry.kind), 0)) * 0.5)
			placed_items.remove_at(index)
			break
	_rebuild_city()
	_refresh_stats()
	_set_status("Removed • 50% refund credited")

func _rebuild_city() -> void:
	for child in city_items.get_children():
		child.queue_free()
	occupied.clear()
	_create_starting_roads()
	for entry in placed_items:
		_add_city_item(str(entry.kind), Vector3(float(entry.x), 0, float(entry.z)), false)

func _create_traffic() -> void:
	for index in 3:
		var vehicle := Node3D.new()
		vehicle.name = "TrafficVehicle" + str(index)
		vehicle.position = Vector3(-78.0 + float(index) * 52.0, 0.25, 0)
		add_child(vehicle)
		_box(vehicle, Vector3(2.2, 0.72, 1.05), Vector3(0, 0.5, 0), [Color(0.78, 0.12, 0.08), Color(0.12, 0.34, 0.72), Color(0.88, 0.72, 0.12)][index])
		_box(vehicle, Vector3(1.1, 0.55, 0.92), Vector3(0.0, 1.08, 0), Color(0.16, 0.23, 0.29))
		traffic.append(vehicle)

func _process(delta: float) -> void:
	for index in traffic.size():
		var vehicle := traffic[index]
		vehicle.position.x += (8.0 + float(index) * 1.8) * delta
		if vehicle.position.x > CITY_LIMIT:
			vehicle.position.x = -CITY_LIMIT
	autosave_elapsed += delta
	economy_elapsed += delta
	day_clock = fposmod(day_clock + delta / 900.0, 1.0)
	if autosave_elapsed >= 60.0:
		autosave_elapsed = 0.0
		_save_city(false)
	if economy_elapsed >= 60.0:
		economy_elapsed = 0.0
		var residents := _count_kind("residential")
		var shops := _count_kind("commercial")
		var factories := _count_kind("industrial")
		population = residents * 12
		_update_city_services()
		var tax_multiplier := 0.35 + float(city_happiness) / 100.0 * 0.65
		income_per_minute = int((shops * 90 + factories * 130 + residents * 25) * tax_multiplier)
		money += income_per_minute
		_refresh_stats()
	_update_daylight()

func _update_daylight() -> void:
	var sun_height := sin(day_clock * TAU)
	sun.light_energy = 0.35 + maxf(0.0, sun_height) * 1.15
	sun.rotation_degrees = Vector3(-20.0 - sun_height * 55.0, -32, 0)

func _count_kind(kind: String) -> int:
	var count := 0
	for entry in placed_items:
		if str(entry.kind) == kind:
			count += 1
	return count

func _update_city_services() -> void:
	var homes := _count_kind("residential")
	var people := homes * 12
	population = people
	var power_capacity := _count_kind("power") * 120
	var water_capacity := _count_kind("water") * 120
	var health_capacity := _count_kind("clinic") * 100
	var school_capacity := _count_kind("school") * 100
	var police_capacity := _count_kind("police") * 120
	var waste_capacity := _count_kind("waste") * 120
	power_coverage = 100 if people == 0 else mini(100, int(float(power_capacity) / float(people) * 100.0))
	water_coverage = 100 if people == 0 else mini(100, int(float(water_capacity) / float(people) * 100.0))
	var scores: Array[int] = [power_coverage, water_coverage]
	if people > 0:
		scores.append(mini(100, int(float(health_capacity) / float(people) * 100.0)))
		scores.append(mini(100, int(float(school_capacity) / float(people) * 100.0)))
		scores.append(mini(100, int(float(police_capacity) / float(people) * 100.0)))
		scores.append(mini(100, int(float(waste_capacity) / float(people) * 100.0)))
	var total_score := 0
	for score in scores:
		total_score += score
	city_happiness = int(float(total_score) / float(scores.size()))

func _refresh_stats() -> void:
	_update_city_services()
	if service_label:
		service_label.text = "POWER %d%% | WATER %d%% | HEALTH %d%% | SCHOOL %d%% | SAFETY %d%% | WASTE %d%% | HAPPINESS %d%%" % [power_coverage, water_coverage, mini(100, int(float(_count_kind("clinic") * 100) / float(maxi(1, population)))), mini(100, int(float(_count_kind("school") * 100) / float(maxi(1, population)))), mini(100, int(float(_count_kind("police") * 120) / float(maxi(1, population)))), mini(100, int(float(_count_kind("waste") * 120) / float(maxi(1, population)))), city_happiness]
	if money_label:
		money_label.text = "  COINS: " + str(money)
	if population_label:
		population_label.text = "  PEOPLE: " + str(population)

func _save_city(show_message := true) -> void:
	var payload := {
		"version": SAVE_VERSION,
		"money": money,
		"items": placed_items,
		"saved_at": Time.get_datetime_string_from_system()
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		_set_status("Save failed: " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(payload))
	if show_message:
		_set_status("City saved successfully")

func _load_city() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_set_status("Welcome Mayor! Build your first district.")
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		_set_status("Could not open city save")
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("items"):
		_set_status("Save data is invalid")
		return
	placed_items.clear()
	money = int(parsed.get("money", 25000))
	for entry in parsed.items:
		if typeof(entry) == TYPE_DICTIONARY and entry.has("kind") and entry.has("x") and entry.has("z"):
			var kind := str(entry.kind)
			if BUILD_COSTS.has(kind):
				placed_items.append({"kind": kind, "x": float(entry.x), "z": float(entry.z)})
	_rebuild_city()
	_refresh_stats()
	_set_status("City loaded")

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_city(false)
