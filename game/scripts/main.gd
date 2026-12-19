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
	_build_walls()
	_build_player()
	_build_camera_and_label()
	_create_car()
	active_object = player

	if OS.get_environment("QTA_CARTEST") == "1":
		_test_mode = "car"
		_test_car_pos_start = car.position
		car.throttle = 1.0
	elif OS.get_environment("QTA_TEST") == "1":
		_test_mode = "player"
		car.position = Vector2(0.0, 250.0)  # außer Path, damit nur Wand getestet wird
		player.velocity = Vector2(PLAYER_SPEED, 0.0)
	elif OS.get_environment("QTA_DEBUG_SHOT") == "1":
		get_tree().create_timer(1.5).timeout.connect(_auto_screenshot_and_quit)


func _build_walls() -> void:
	var wall_specs := [
		[Vector2(0, -310), Vector2(840, 20)],
		[Vector2(0, 310), Vector2(840, 20)],
		[Vector2(-410, 0), Vector2(20, 620)],
		[Vector2(410, 0), Vector2(20, 620)],
	]
	for spec in wall_specs:
		var wall := StaticBody2D.new()
		wall.position = spec[0]
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = spec[1]
		shape.shape = rect
		wall.add_child(shape)
		var vis := ColorRect.new()
		vis.size = spec[1]
		vis.position = -spec[1] / 2.0
		vis.color = Color("#666666")
		wall.add_child(vis)
		add_child(wall)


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


func _finish_player_test() -> void:
	# Rechte-Wand-Innenkante bei x=400; Spieler-Halbbreite 12 → Stop bei ~388.
	var x := player.position.x
	var result := "PASS" if (x > 0.0 and x < 392.0) else "FAIL"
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