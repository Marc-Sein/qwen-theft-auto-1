extends Node2D
## Phase 1 — Spieler-Bewegung: 8-Wege + Kollision mit Wänden.
## Verifikations-Modi: QTA_TEST=1 (Kollisions-Check) und QTA_DEBUG_SHOT=1 (Screenshot).

const PLAYER_COLOR := Color("#44aa88")
const PLAYER_SIZE := Vector2(24, 24)
const PLAYER_SPEED := 200.0

var player: CharacterBody2D
var camera: Camera2D
var debug_label: Label

var _fps_time := 0.0
var _fps_frames := 0
var _test_drive := false
var _test_frames := 0
const TEST_PHYSICS_FRAMES := 120  # ~2 s bei 60 Hz Physik — unabhängig von Realzeit


func _ready() -> void:
	_build_walls()
	_build_player()
	_build_camera_and_label()

	if OS.get_environment("QTA_TEST") == "1":
		print("TEST: Kollisions-Verifikation startet...")
		_test_drive = true
		player.velocity = Vector2(PLAYER_SPEED, 0.0)
	elif OS.get_environment("QTA_DEBUG_SHOT") == "1":
		get_tree().create_timer(1.5).timeout.connect(_auto_screenshot_and_quit)


func _build_walls() -> void:
	# Offener Innenbereich 800x600; Wände mit Innenkante bei ±400 / ±300.
	var wall_specs := [
		[Vector2(0, -310), Vector2(840, 20)],  # oben
		[Vector2(0, 310), Vector2(840, 20)],   # unten
		[Vector2(-410, 0), Vector2(20, 620)],  # links
		[Vector2(410, 0), Vector2(20, 620)],   # rechts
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


func _process(delta: float) -> void:
	# Game-Loop: Kamera-Follow + FPS-Messung.
	camera.position = player.position
	_update_fps(delta)


func _physics_process(_delta: float) -> void:
	# Game-Loop-Physik: 8-Wege-Bewegung; im Test-Modus läuft die Test-Velocity.
	if _test_drive:
		player.move_and_slide()
		_test_frames += 1
		if _test_frames >= TEST_PHYSICS_FRAMES:
			_evaluate_collision_test()
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	player.velocity = dir * PLAYER_SPEED
	player.move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F12:
				_take_debug_screenshot()
			KEY_ESCAPE:
				get_tree().quit()


func _update_fps(delta: float) -> void:
	_fps_time += delta
	_fps_frames += 1
	if _fps_time >= 1.0:
		debug_label.text = "FPS: %d" % _fps_frames
		_fps_time = 0.0
		_fps_frames = 0


func _evaluate_collision_test() -> void:
	# Rechte-Wand-Innenkante bei x=400; Spieler-Halbbreite 12 → Stop bei ~388.
	var x := player.position.x
	var limit := 392.0
	var result := "PASS" if (x > 0.0 and x < limit) else "FAIL"
	print("TEST: player_pos=", player.position, " result=", result)
	get_tree().quit()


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