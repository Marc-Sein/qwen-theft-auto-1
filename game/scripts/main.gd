extends Node2D
## Phase 2 — Autos: einsteigen & fahren (Arcade).
## Verifikations-Modi: QTA_TEST=1 (Player-Kollisions-Rückfall),
## QTA_CARTEST=1 (Fahrzeug-Physik), QTA_DEBUG_SHOT=1 (Screenshot).

const PLAYER_COLOR := Color("#44aa88")
const PLAYER_SIZE := Vector2(24, 24)
const PLAYER_SPEED := 200.0

var player: CharacterBody2D
var camera: Camera2D
var debug_label: Label
var car: CharacterBody2D
var city: Node2D
var minimap_layer: CanvasLayer
var minimap: Node2D
var traffic_cars: Array = []
var peds: Array = []
var _traffic_starts: Array = []
var _ped_starts: Array = []

var active_object: Node2D
var _in_car := false

var _fps_time := 0.0
var _fps_frames := 0

# Test-Zustand (frame-basiert, Headless-sicher).
var _test_mode := ""
var _test_phase := 0
var _test_frames := 0
var _test_moved_ok := false
var _test_speed_ok := false
var _test_car_pos_start := Vector2.ZERO
var _test_heading_start := 0.0
const TEST_PHYSICS_FRAMES := 120
const TEST_STEER_FRAMES := 60


func _ready() -> void:
	_build_city()
	_build_player()
	_build_camera_and_label()
	_build_minimap()
	_create_car()
	_spawn_traffic_and_peds()
	minimap.player = player
	minimap.car = car
	active_object = player

	if OS.get_environment("QTA_CARTEST") == "1":
		_test_mode = "car"
		_test_car_pos_start = car.position
		car.throttle = 1.0
	elif OS.get_environment("QTA_TEST") == "1":
		_test_mode = "player"
		player.position = Vector2(130.0, 0.0)
		player.velocity = Vector2(0.0, PLAYER_SPEED)
		car.position = Vector2(650.0, 0.0)  # außer Path
	elif OS.get_environment("QTA_TRAFFICTEST") == "1":
		_test_mode = "traffic"
		for c in traffic_cars:
			_traffic_starts.append(c.position)
		for p in peds:
			_ped_starts.append(p.position)
	elif OS.get_environment("QTA_DEBUG_SHOT") == "1":
		get_tree().create_timer(1.5).timeout.connect(_auto_screenshot_and_quit)


func _build_city() -> void:
	city = Node2D.new()
	city.name = "City"
	city.set_script(load("res://scripts/city.gd"))
	add_child(city)


func _build_minimap() -> void:
	minimap_layer = CanvasLayer.new()
	minimap_layer.name = "MinimapLayer"
	minimap = Node2D.new()
	minimap.name = "Minimap"
	minimap.set_script(load("res://scripts/minimap.gd"))
	minimap.position = Vector2(1112.0, 8.0)
	minimap_layer.add_child(minimap)
	add_child(minimap_layer)


func _build_player() -> void:
	player = CharacterBody2D.new()
	player.name = "Player"
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = PLAYER_SIZE
	shape.shape = rect
	player.add_child(shape)
	var vis := ColorRect.new()
	vis.size = PLAYER_SIZE
	vis.position = -PLAYER_SIZE / 2.0
	vis.color = PLAYER_COLOR
	player.add_child(vis)
	add_child(player)


func _build_camera_and_label() -> void:
	camera = Camera2D.new()
	camera.name = "Camera"
	add_child(camera)
	debug_label = Label.new()
	debug_label.name = "DebugLabel"
	debug_label.position = Vector2(8, 8)
	add_child(debug_label)


func _create_car() -> void:
	car = CharacterBody2D.new()
	car.name = "Car"
	car.set_script(load("res://scripts/car.gd"))
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(48, 24)
	shape.shape = rect
	car.add_child(shape)
	car.position = Vector2(150.0, 0.0)
	add_child(car)


func _process(delta: float) -> void:
	camera.position = active_object.position
	_update_fps(delta)


func _physics_process(_delta: float) -> void:
	match _test_mode:
		"player":
			player.move_and_slide()
			_test_frames += 1
			if _test_frames >= TEST_PHYSICS_FRAMES:
				_finish_player_test()
			return
		"car":
			_car_test_tick()
			return
		"traffic":
			_traffic_test_tick()
			return

	if _in_car:
		car.throttle = (
			1.0 if Input.is_action_pressed("move_up")
			else -1.0 if Input.is_action_pressed("move_down")
			else 0.0
		)
		car.steer = (
			-1.0 if Input.is_action_pressed("move_left")
			else 1.0 if Input.is_action_pressed("move_right")
			else 0.0
		)
	else:
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		player.velocity = dir * PLAYER_SPEED
		player.move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				_toggle_car()
			KEY_F12:
				_take_debug_screenshot()
			KEY_ESCAPE:
				get_tree().quit()


func _toggle_car() -> void:
	if _in_car:
		_in_car = false
		player.visible = true
		player.position = car.position + Vector2(40.0, 0.0)
		car.throttle = 0.0
		car.steer = 0.0
		active_object = player
	elif car != null and player.position.distance_to(car.position) < 70.0:
		_in_car = true
		player.visible = false
		active_object = car


func _car_test_tick() -> void:
	# Phase 1: Gas für TEST_PHYSICS_FRAMES → Bewegung + Speed prüfen.
	if _test_phase == 0:
		_test_frames += 1
		if _test_frames >= TEST_PHYSICS_FRAMES:
			_test_moved_ok = car.position.distance_to(_test_car_pos_start) > 50.0
			_test_speed_ok = car.speed > 50.0
			_test_heading_start = car.heading
			_test_phase = 1
			_test_frames = 0
			car.throttle = 0.0
			car.steer = 1.0
		return
	# Phase 2: Lenken für TEST_STEER_FRAMES → Heading-Änderung prüfen.
	_test_frames += 1
	if _test_frames >= TEST_STEER_FRAMES:
		var steered_ok: bool = abs(car.heading - _test_heading_start) > 0.02
		var result := "PASS" if (_test_moved_ok and _test_speed_ok and steered_ok) else "FAIL"
		print(
			"CARTEST: moved=", _test_moved_ok,
			" speed>50=", _test_speed_ok,
			" steered=", steered_ok,
			" result=", result
		)
		get_tree().quit()


func _spawn_traffic_and_peds() -> void:
	var traffic_specs := [
		[Vector2(260.0, 0.0), Vector2.RIGHT],
		[Vector2(780.0, 0.0), Vector2.LEFT],
		[Vector2(520.0, 260.0), Vector2.DOWN],
		[Vector2(260.0, 780.0), Vector2.UP],
	]
	for spec in traffic_specs:
		var c := CharacterBody2D.new()
		c.set_script(load("res://scripts/traffic.gd"))
		c.position = spec[0]
		c.dir = spec[1]
		add_child(c)
		traffic_cars.append(c)
	for i in range(10):
		var p := Node2D.new()
		p.set_script(load("res://scripts/pedestrian.gd"))
		p.position = Vector2(randf_range(-900.0, 900.0), randf_range(-900.0, 900.0))
		add_child(p)
		peds.append(p)


func _traffic_test_tick() -> void:
	_test_frames += 1
	if _test_frames < 120:
		return
	var ok := true
	for i in traffic_cars.size():
		var d: float = traffic_cars[i].position.distance_to(_traffic_starts[i])
		print("CAR[", i, "] moved=", d)
		if d < 20.0:
			ok = false
	for i in peds.size():
		var d: float = peds[i].position.distance_to(_ped_starts[i])
		print("PED[", i, "] moved=", d)
		if d < 5.0:
			ok = false
	var result := "PASS" if ok else "FAIL"
	print("TRAFFICTEST: cars=", traffic_cars.size(), " peds=", peds.size(), " result=", result)
	get_tree().quit()


func _finish_player_test() -> void:
	# Gebäude-Block (0,0): Oberkante bei y=30; Spieler-Halbbreite 12 → Stop bei ~18.
	var y := player.position.y
	var result := "PASS" if (y > 10.0 and y < 25.0) else "FAIL"
	print("TEST: player_pos=", player.position, " result=", result)
	get_tree().quit()


func _update_fps(delta: float) -> void:
	_fps_time += delta
	_fps_frames += 1
	if _fps_time >= 1.0:
		debug_label.text = "FPS: %d" % _fps_frames
		_fps_time = 0.0
		_fps_frames = 0


func _auto_screenshot_and_quit() -> void:
	_take_debug_screenshot()
	get_tree().quit()


func _take_debug_screenshot() -> void:
	DirAccess.make_dir_recursive_absolute("user://debug_shots")
	var path := "user://debug_shots/screenshot_%d.png" % Time.get_unix_time_from_system()
	var texture := get_viewport().get_texture()
	var img: Image = texture.get_image() if texture != null else null
	if img == null:
		push_warning("Debug-Screenshot nicht möglich (kein Render-Image).")
		return
	img.save_png(path)
	print("DEBUG_SHOT: ", ProjectSettings.globalize_path(path))