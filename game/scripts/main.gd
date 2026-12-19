extends Node2D
## Phase 0 — Skeleton: Spieler-Platzhalter, Follow-Camera, Game-Loop-Hooks,
## FPS-Counter und Debug-Screenshot (F12 oder Env QTA_DEBUG_SHOT=1).

const PLAYER_COLOR := Color("#44aa88")
const PLAYER_SIZE := Vector2(24, 24)

var player: ColorRect
var camera: Camera2D
var debug_label: Label

var _fps_time := 0.0
var _fps_frames := 0


func _ready() -> void:
	# Spieler-Platzhalter (in Phase 1 bewegt er sich und kollidiert).
	player = ColorRect.new()
	player.name = "Player"
	player.size = PLAYER_SIZE
	player.position = -PLAYER_SIZE / 2.0
	player.color = PLAYER_COLOR
	add_child(player)

	# Kamera folgt dem Spieler.
	camera = Camera2D.new()
	camera.name = "Camera"
	add_child(camera)

	# Debug-Label: FPS-Counter oben links.
	debug_label = Label.new()
	debug_label.name = "DebugLabel"
	debug_label.position = Vector2(8, 8)
	add_child(debug_label)

	# Verifikations-Modus: automatischer Screenshot nach 1,5 s, dann Exit.
	if OS.get_environment("QTA_DEBUG_SHOT") == "1":
		get_tree().create_timer(1.5).timeout.connect(_auto_screenshot_and_quit)


func _process(delta: float) -> void:
	# Game-Loop (Phase 0): Kamera-Follow + FPS-Messung.
	camera.position = player.position
	_update_fps(delta)


func _physics_process(_delta: float) -> void:
	# Game-Loop-Hook für Physik (ab Phase 1: Spieler-Bewegung).
	pass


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