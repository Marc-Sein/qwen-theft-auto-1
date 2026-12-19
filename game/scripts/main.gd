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

# Phase 5 — Wanted-System.
var wanted := 0
var health := 100.0
var _police: Array = []
var _bust_t := 0.0
var _wanted_decay_t := 0.0
var _ram_cd := 0.0
var _test_chase_d0 := 0.0
var _test_chase_d1 := 0.0

# Phase 6 — Waffen & Pickups.
var weapon := 0
var facing := Vector2.RIGHT
var pickups: Array = []
var _test_hp_ok := false
var _test_score_ok := false

# Phase 7 — Score, Objectives, Game-Over.
var score := 0
var game_over := false
var objectives: Array = []
var game_over_label: Label
var shake := 0.0
var flash: ColorRect

var active_object: Node2D
var _in_car := false

var _fps_time := 0.0
var _fps_frames := 0

# Phase 2.1 — Camera-Lookahead: Kamera führt in Fahrtrichtung.
const CAM_LOOKAHEAD := 0.35    # Sekunden Vorlauf (velocity-basiert)
const CAM_LOOKAHEAD_MAX := 170.0  # px-Cap
const CAM_LOOKAHEAD_SMOOTH := 4.0  # Interpolations-Rate
var _cam_look := Vector2.ZERO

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
	_build_pickups()
	_spawn_objective()
	minimap.player = player
	minimap.car = car
	active_object = player

	if OS.get_environment("QTA_CARTEST") == "1":
		_test_mode = "car"
		_test_car_pos_start = car.position
		car.throttle = 1.0
		active_object = car  # Kamera folgt dem Auto (Fahrtest/Speed-Shot).
		player.visible = false
		if OS.get_environment("QTA_DEBUG_SHOT") == "1":
			get_tree().create_timer(1.5).timeout.connect(_auto_screenshot_and_quit)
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
	elif OS.get_environment("QTA_WANTEDTEST") == "1":
		_test_mode = "wanted"
		wanted = 2
		_spawn_police_for_wanted()
	elif OS.get_environment("QTA_SHOOTTEST") == "1":
		_test_mode = "shoot"
		weapon = 1
		health = 50.0
		var c := CharacterBody2D.new()
		c.set_script(load("res://scripts/police.gd"))
		c.position = Vector2(200.0, 0.0)
		c.add_to_group("police")
		add_child(c)
		_police.append(c)
		_spawn_pickup("health", Vector2.ZERO, true)
	elif OS.get_environment("QTA_SCORTEST") == "1":
		_test_mode = "score"
		_in_car = true
		player.position = car.position
		player.visible = false
		active_object = car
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
	var fx := CanvasLayer.new()
	fx.name = "FxLayer"
	add_child(fx)
	flash = ColorRect.new()
	flash.name = "Flash"
	flash.color = Color("#ff2222")
	flash.modulate.a = 0.0
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(flash)
	game_over_label = Label.new()
	game_over_label.name = "GameOverLabel"
	game_over_label.text = "GAME OVER — R = Neustart"
	game_over_label.visible = false
	game_over_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game_over_label.add_theme_font_size_override("font_size", 48)
	fx.add_child(game_over_label)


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
	_update_camera(delta)
	_update_fps(delta)
	_update_wanted(delta)
	_update_bullets(delta)
	_update_pickups()
	_update_objectives()


func _update_camera(delta: float) -> void:
	var off := Vector2.ZERO
	if shake > 0.0:
		shake = max(0.0, shake - delta)
		off = Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)) * (shake / 0.5)
	# Lookahead: Vorlauf in Richtung der aktuellen Velocity, sanft
	# interpoliert (exponentielle Annäherung), gecappt.
	var vel: Vector2 = active_object.velocity if active_object is CharacterBody2D else Vector2.ZERO
	var look_target := vel * CAM_LOOKAHEAD
	look_target = look_target.limit_length(CAM_LOOKAHEAD_MAX)
	_cam_look = _cam_look.lerp(look_target, min(delta * CAM_LOOKAHEAD_SMOOTH, 1.0))
	camera.position = active_object.position + off + _cam_look
	if flash.modulate.a > 0.0:
		flash.modulate.a = max(0.0, flash.modulate.a - delta * 1.5)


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
		"wanted":
			_wanted_test_tick()
			return
		"shoot":
			_shoot_test_tick()
			return
		"score":
			_score_test_tick()
			return

	if game_over:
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
		facing = Vector2.RIGHT.rotated(car.heading)
	else:
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		player.velocity = dir * PLAYER_SPEED
		player.move_and_slide()
		if dir != Vector2.ZERO:
			facing = dir.normalized()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				_toggle_car()
			KEY_F12:
				_take_debug_screenshot()
			KEY_ESCAPE:
				get_tree().quit()
			KEY_SPACE:
				_player_shoot()
			KEY_R:
				if game_over:
					get_tree().reload_current_scene()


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
		if car.is_in_group("traffic"):
			_add_wanted(1)  # Verbrechen: Auto geklaut.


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
		c.add_to_group("traffic")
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
		var stars := ""
		for i in range(wanted):
			stars += "★"
		debug_label.text = "FPS: %d  WANTED: %s  HP: %d  SCORE: %d%s" % [_fps_frames, stars, int(health), score, "  ARMED" if weapon > 0 else ""]
		_fps_time = 0.0
		_fps_frames = 0


func _update_wanted(delta: float) -> void:
	_ram_cd -= delta

	# Verbrechen: Fußgänger überfahren.
	if _in_car:
		for p in peds:
			if not p.get_meta("hit", false) and active_object.position.distance_to(p.position) < 20.0:
				p.set_meta("hit", true)
				p.visible = false
				score += 10
				print("HIT score=", score, " frame=", _test_frames)
				_add_wanted(1)

	# Verbrechen: Polizei rammen.
	if _in_car:
		for c in _police:
			if active_object.position.distance_to(c.position) < 34.0 and _ram_cd <= 0.0:
				_ram_cd = 1.0
				_add_wanted(1)

	# Bust-Check: Polizei >1s nah an aktivem Objekt.
	var closest := false
	for c in _police:
		if active_object.position.distance_to(c.position) < 26.0:
			closest = true
	if closest:
		_bust_t += delta
		if _bust_t > 1.0:
			_bust()
	else:
		_bust_t = 0.0

	# Decay: wenn keine Polizei in 600px → nach 8s ein Stern weniger.
	var any_near := false
	for c in _police:
		if active_object.position.distance_to(c.position) < 600.0:
			any_near = true
	if any_near:
		_wanted_decay_t = 0.0
	else:
		_wanted_decay_t += delta
		if _wanted_decay_t > 8.0:
			_wanted_decay_t = 0.0
			if wanted > 0:
				wanted -= 1
				_despawn_police()


func _update_bullets(delta: float) -> void:
	for b in get_tree().get_nodes_in_group("bullets"):
		var friendly: bool = b.get_meta("friendly", false)
		var speed := 800.0 if friendly else 400.0
		var dir: Vector2 = b.get_meta("dir")
		b.position += dir * speed * delta
		var t: float = b.get_meta("t") + delta
		b.set_meta("t", t)
		if t > 2.0:
			b.queue_free()
			continue
		if friendly:
			for c in _police:
				if c.position.distance_to(b.position) < 20.0:
					c.hp -= 25.0
					if c.hp <= 0.0:
						score += 50
						_police.erase(c)
						c.queue_free()
					b.queue_free()
					break
		else:
			if active_object.position.distance_to(b.position) < 16.0:
				health = max(0.0, health - 5.0)
				shake = 0.25
				flash.modulate.a = 0.2
				if health <= 0.0 and not game_over:
					_game_over()
				b.queue_free()


func _player_shoot() -> void:
	if weapon <= 0:
		return
	var dir := facing
	var b := Node2D.new()
	b.name = "PlayerBullet"
	b.position = active_object.position + dir * 20.0
	var vb := ColorRect.new()
	vb.size = Vector2(6, 6)
	vb.position = Vector2(-3, -3)
	vb.color = Color("#aaffaa")
	b.add_child(vb)
	b.set_meta("dir", dir)
	b.set_meta("t", 0.0)
	b.set_meta("friendly", true)
	b.add_to_group("bullets")
	get_tree().root.add_child(b)


func _build_pickups() -> void:
	for i in range(6):
		_spawn_pickup("health", Vector2.ZERO)
	for i in range(6):
		_spawn_pickup("weapon", Vector2.ZERO)


func _spawn_pickup(ptype: String, pos: Vector2, forced := false) -> void:
	var p := Node2D.new()
	p.add_to_group("pickups")
	p.set_meta("ptype", ptype)
	var vis := ColorRect.new()
	vis.size = Vector2(14, 14)
	vis.position = Vector2(-7, -7)
	vis.color = Color("#44cc66") if ptype == "health" else Color("#ffcc33")
	p.add_child(vis)
	if forced:
		p.position = pos
	else:
		p.position = Vector2(randf_range(-900.0, 900.0), randf_range(-900.0, 900.0))
		for tries in range(20):
			if not _point_in_building(p.position):
				break
			p.position = Vector2(randf_range(-900.0, 900.0), randf_range(-900.0, 900.0))
	add_child(p)
	pickups.append(p)


func _point_in_building(pt: Vector2) -> bool:
	var c := Vector2(
		floor((pt.x - 130.0) / 260.0) * 260.0 + 130.0,
		floor((pt.y - 130.0) / 260.0) * 260.0 + 130.0
	)
	return abs(pt.x - c.x) < 100.0 and abs(pt.y - c.y) < 100.0


func _update_pickups() -> void:
	for p in pickups:
		if not is_instance_valid(p):
			continue
		if active_object.position.distance_to(p.position) < 20.0:
			if p.get_meta("ptype") == "health":
				health = min(100.0, health + 25.0)
			else:
				weapon = 1
			pickups.erase(p)
			p.queue_free()


func _spawn_objective() -> void:
	if objectives.size() >= 3:
		return
	var o := Node2D.new()
	o.name = "Objective"
	var vis := ColorRect.new()
	vis.size = Vector2(28, 28)
	vis.position = Vector2(-14, -14)
	vis.color = Color("#ffdd44")
	vis.modulate.a = 0.8
	o.add_child(vis)
	var pos := Vector2.ZERO
	for tries in range(20):
		pos = Vector2((randi() % 9 - 4) * 260.0, (randi() % 9 - 4) * 260.0)
		if pos.distance_to(player.position) > 300.0:
			break
	o.position = pos
	add_child(o)
	objectives.append(o)


func _update_objectives() -> void:
	if game_over or objectives.is_empty():
		return
	var o: Node2D = objectives[0]
	if active_object.position.distance_to(o.position) < 30.0:
		score += 25
		objectives.pop_front()
		o.queue_free()
		if objectives.is_empty():
			print("ALL OBJECTIVES DONE, score=", score)
		_spawn_objective()


func _game_over() -> void:
	game_over = true
	print("GAME OVER, score=", score)
	game_over_label.visible = true
	if _in_car:
		car.throttle = 0.0
		car.steer = 0.0
	player.velocity = Vector2.ZERO


func _score_test_tick() -> void:
	_test_frames += 1
	if _test_frames == 10:
		var p: Node2D = peds[0]
		p.position = car.position
	elif _test_frames == 40:
		_test_score_ok = score >= 10
		health = 5.0
		var b := Node2D.new()
		b.position = active_object.position + Vector2(100.0, 0.0)
		var vb := ColorRect.new()
		vb.size = Vector2(6, 6)
		vb.position = Vector2(-3, -3)
		vb.color = Color("#ffffaa")
		b.add_child(vb)
		b.set_meta("dir", Vector2.LEFT)
		b.set_meta("t", 0.0)
		b.add_to_group("bullets")
		get_tree().root.add_child(b)
	elif _test_frames >= 90:
		var result := "PASS" if (_test_score_ok and game_over) else "FAIL"
		print("SCORTEST: score_ok=", _test_score_ok, " game_over=", game_over, " result=", result)
		get_tree().quit()


func _shoot_test_tick() -> void:
	_test_frames += 1
	if _test_frames % 10 == 0:
		_player_shoot()
	if _test_frames == 20:
		_test_hp_ok = health == 75.0
	if _test_frames >= 240:
		var police_gone := _police.is_empty()
		var result := "PASS" if (police_gone and _test_hp_ok) else "FAIL"
		print("SHOOTTEST: hp_ok=", _test_hp_ok, " police_gone=", police_gone, " result=", result)
		get_tree().quit()


func _add_wanted(n: int) -> void:
	wanted = clampi(wanted + n, 0, 5)
	_wanted_decay_t = 0.0
	_despawn_police()
	_spawn_police_for_wanted()


func _spawn_police_for_wanted() -> void:
	for i in range(wanted):
		var c := CharacterBody2D.new()
		c.set_script(load("res://scripts/police.gd"))
		c.target = player
		c.wanted = wanted
		var pos := Vector2.ZERO
		for tries in range(20):
			pos = Vector2((randi() % 9 - 4) * 260.0, (randi() % 9 - 4) * 260.0)
			var d := pos.distance_to(player.position)
			if d > 400.0 and d < 800.0:
				break
		c.position = pos
		c.add_to_group("police")
		add_child(c)
		_police.append(c)


func _despawn_police() -> void:
	for c in _police:
		c.queue_free()
	_police.clear()


func _bust() -> void:
	print("BUSTED: wanted=", wanted)
	wanted = 0
	health = 100.0
	_bust_t = 0.0
	_wanted_decay_t = 0.0
	shake = 0.5
	flash.modulate.a = 0.35
	_despawn_police()
	if _in_car:
		_in_car = false
		player.visible = true
		car.throttle = 0.0
		car.steer = 0.0
	player.position = Vector2(0.0, 0.0)
	active_object = player


func _wanted_test_tick() -> void:
	_test_frames += 1
	if _test_frames == 60:
		var c: CharacterBody2D = _police[0]
		_test_chase_d0 = c.position.distance_to(player.position)
	elif _test_frames == 130:
		var c: CharacterBody2D = _police[0]
		_test_chase_d1 = c.position.distance_to(player.position)
	elif _test_frames == 140:
		for c in _police:
			c.position = player.position + Vector2(10.0, 0.0)
	elif _test_frames >= 220:
		var chased_ok: bool = _test_chase_d1 < _test_chase_d0
		var busted_ok: bool = wanted == 0 and player.position == Vector2(0.0, 0.0)
		var result := "PASS" if (chased_ok and busted_ok) else "FAIL"
		print("WANTEDTEST: chase d0=", _test_chase_d0, " d1=", _test_chase_d1, " busted=", busted_ok, " result=", result)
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