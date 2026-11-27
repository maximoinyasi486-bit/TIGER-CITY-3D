extends Node3D

const GRID_SIZE: float = 2.0
const CITY_LIMIT: float = 18.0
const SAVE_PATH: String = "user://tiger_city_save.json"

var build_mode: String = "building"
var placed_items: Array[Dictionary] = []
var city_items: Node3D
var car: Node3D
var car_speed: float = 3.0
var status_label: Label

func _ready() -> void:
	_setup_world()
	_setup_ui()
	_create_car()
	_load_city()

func _setup_world() -> void:
	city_items = Node3D.new()
	city_items.name = "CityItems"
	add_child(city_items)
	var ground := get_node_or_null("Ground") as MeshInstance3D
	if ground:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.22, 0.48, 0.24)
		ground.material_override = material

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.custom_minimum_size = Vector2(190, 0)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "TIGER CITY 3D"
	column.add_child(heading)
	status_label = Label.new()
	status_label.text = "Mode: Building"
	column.add_child(status_label)
	_add_mode_button(column, "Jenga", "building")
	_add_mode_button(column, "Barabara", "road")
	_add_mode_button(column, "Futa kitu", "erase")
	var save_button := Button.new()
	save_button.text = "Hifadhi mji"
	save_button.pressed.connect(_save_city)
	column.add_child(save_button)
	var load_button := Button.new()
	load_button.text = "Pakia mji"
	load_button.pressed.connect(_load_city)
	column.add_child(load_button)
	var help := Label.new()
	help.text = "Gusa ardhi kuweka kitu"
	column.add_child(help)

func _add_mode_button(parent: VBoxContainer, caption: String, mode: String) -> void:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(_set_mode.bind(mode))
	parent.add_child(button)

func _set_mode(mode: String) -> void:
	build_mode = mode
	if status_label:
		status_label.text = "Mode: " + mode

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_place_at_screen_position(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_place_at_screen_position(event.position)

func _place_at_screen_position(screen_position: Vector2) -> void:
	var camera := get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		return
	var ray_origin := camera.project_ray_origin(screen_position)
	var ray_direction := camera.project_ray_normal(screen_position)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(ray_origin, ray_direction)
	if hit == null:
		return
	var world_position: Vector3 = hit
	world_position.x = snappedf(world_position.x, GRID_SIZE)
	world_position.z = snappedf(world_position.z, GRID_SIZE)
	if absf(world_position.x) > CITY_LIMIT or absf(world_position.z) > CITY_LIMIT:
		return
	if build_mode == "erase":
		_erase_at(world_position)
	else:
		_add_city_item(build_mode, world_position, true)

func _add_city_item(kind: String, position: Vector3, record: bool) -> void:
	var item := MeshInstance3D.new()
	item.name = kind.capitalize()
	var mesh := BoxMesh.new()
	var material := StandardMaterial3D.new()
	if kind == "road":
		mesh.size = Vector3(GRID_SIZE, 0.12, GRID_SIZE)
		material.albedo_color = Color(0.16, 0.17, 0.19)
		item.position = Vector3(position.x, 0.02, position.z)
	elif kind == "building":
		mesh.size = Vector3(1.65, 2.4, 1.65)
		material.albedo_color = Color(0.78, 0.62, 0.34)
		item.position = Vector3(position.x, 1.2, position.z)
	else:
		return
	item.mesh = mesh
	item.material_override = material
	city_items.add_child(item)
	if record:
		placed_items.append({"kind": kind, "x": position.x, "z": position.z})

func _erase_at(position: Vector3) -> void:
	var best_index: int = -1
	var best_distance: float = 1.2
	for i in range(placed_items.size()):
		var entry: Dictionary = placed_items[i]
		var distance := Vector2(float(entry.x) - position.x, float(entry.z) - position.z).length()
		if distance < best_distance:
			best_distance = distance
			best_index = i
	if best_index >= 0:
		placed_items.remove_at(best_index)
		_rebuild_items()

func _rebuild_items() -> void:
	for child in city_items.get_children():
		child.queue_free()
	for entry in placed_items:
		_add_city_item(str(entry.kind), Vector3(float(entry.x), 0.0, float(entry.z)), false)

func _create_car() -> void:
	car = Node3D.new()
	car.name = "MovingCar"
	add_child(car)
	car.position = Vector3(-17.0, 0.25, 0.0)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.5, 0.5, 0.8)
	body.mesh = body_mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.85, 0.12, 0.08)
	body.material_override = paint
	car.add_child(body)

func _process(delta: float) -> void:
	if is_instance_valid(car):
		car.position.x += car_speed * delta
		if car.position.x > CITY_LIMIT:
			car.position.x = -CITY_LIMIT

func _save_city() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		_set_status("Imeshindikana kuhifadhi")
		return
	file.store_string(JSON.stringify({"items": placed_items}))
	_set_status("Mji umehifadhiwa")

func _load_city() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_set_status("Anza kujenga mji wako")
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		_set_status("Imeshindikana kusoma hifadhi")
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("items"):
		_set_status("Faili la hifadhi si sahihi")
		return
	placed_items.clear()
	for entry in parsed.items:
		if typeof(entry) == TYPE_DICTIONARY and entry.has("kind") and entry.has("x") and entry.has("z"):
			placed_items.append(entry)
	_rebuild_items()
	_set_status("Mji umepakiwa")

func _set_status(message: String) -> void:
	if status_label:
		status_label.text = message
