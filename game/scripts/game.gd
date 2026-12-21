extends Node2D

const Config := preload("res://scripts/config.gd")
const Sprites := preload("res://scripts/sprites.gd")
const Sounds := preload("res://scripts/sounds.gd")
const RoadNet := preload("res://scripts/road_network.gd")
const Tex := preload("res://scripts/textures.gd")
const Fx := preload("res://scripts/fx.gd")

## Phase 2.2 — Orchestration: _ready, Input-Routing, Test-Modi-Dispatch.
## Fach-Module: hud.gd / wanted.gd / combat.gd. Tunables: config.gd.
## Verifikations-Modi: QTA_TEST, QTA_CARTEST, QTA_TRAFFICTEST, QTA_WANTEDTEST,
## QTA_SHOOTTEST, QTA_SCORTEST, QTA_DEBUG_SHOT.

var player: CharacterBody2D
var camera: Camera2D
var hud: Node
var wanted_mod: Node
var combat_mod: Node
var car: CharacterBody2D
var city: Node2D
var minimap_layer: CanvasLayer
var minimap: Node2D
var traffic_cars: Array = []
var peds: Array = []
var _traffic_starts: Array = []
var _ped_starts: Array = []

# Geteilter Zustand (Module greifen via `game`).
var wanted := 0
var health := 100.0
var weapon := 0
var facing := Vector2.RIGHT
var score := 0
var game_over := false
var shake := 0.0
var active_object: Node2D
var _in_car := false
var pickups: Array = []
var objectives: Array = []

# Test-Zustand (frame-basiert, Headless-sicher).
var _test_mode := ""
var _test_phase := 0
var _test_frames := 0
var _test_moved_ok := false
var _test_speed_ok := false
var _test_car_pos_start := Vector2.ZERO
var _test_heading_start := 0.0

# Camera-Lookahead: Kamera führt in Fahrtrichtung.
var _cam_look := Vector2.ZERO


func _ready() -> void:
	_build_city()
	_build_player()
	_build_camera()
	_build_minimap()
	_create_car()
	_spawn_traffic_and_peds()
	_build_modules()
	city.focus = camera
	combat_mod.build_pickups()
	combat_mod.spawn_objective()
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
		player.velocity = Vector2(0.0, Config.PLAYER_SPEED)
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
		wanted_mod.spawn_for_wanted()
	elif OS.get_environment("QTA_SHOOTTEST") == "1":
		_test_mode = "shoot"
		weapon = 1
		health = 50.0
		var c := CharacterBody2D.new()
		c.set_script(load("res://scripts/police.gd"))
		c.position = Vector2(200.0, 0.0)
		c.add_to_group("police")
		add_child(c)
		wanted_mod._police.append(c)
		combat_mod.spawn_pickup("health", Vector2.ZERO, true)
	elif OS.get_environment("QTA_SCORTEST") == "1":
		_test_mode = "score"
		_in_car = true
		player.position = car.position
		player.visible = false
		active_object = car
	elif OS.get_environment("QTA_SPRITEST") == "1":
		_test_mode = "sprite"
		_sprite_test()
	elif OS.get_environment("QTA_SOUNDTEST") == "1":
		_test_mode = "sound"
		_sound_test()
	elif OS.get_environment("QTA_ROADTEST") == "1":
		_road_test()
	elif OS.get_environment("QTA_TEXTURETEST") == "1":
		_texture_test()
	elif OS.get_environment("QTA_FXTEST") == "1":
		_fx_test()
	elif OS.get_environment("QTA_ONFOOTTEST") == "1":
		_test_mode = "onfoot"
		_onfoot_test_init()
	elif OS.get_environment("QTA_DEBUG_SHOT") == "1":
		# Explosion kurz vor dem Shot (1.0s), damit der Shot aktiv
		# Effekte zeigt (Explosion dauert 0.7s + Smoke).
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			Fx.spawn_explosion(self, player.position + Vector2(70.0, 0.0)))
		get_tree().create_timer(1.5).timeout.connect(_auto_screenshot_and_quit)
		get_tree().create_timer(0.8).timeout.connect(_audio_cue)


## Guaranteed Cue + Diagnostik im Fenster-Test-Mode (Sound-Peg-Verify).
## Motor-Idling 4 s kontinuierlich (nicht-positional) — für den Menschen
## als Motorgeräusch identifizierbar; Diagnostik-Prints im Log.
func _audio_cue() -> void:
	var p := AudioStreamPlayer.new()  # nicht-positional: pegt garantiert.
	p.stream = Sounds.engine_idle()   # 4 s kontinuierlich, kein Loop-Risiko.
	p.volume_db = -8.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	get_tree().create_timer(4.0).timeout.connect(p.stop)
	print(
		"AUDIO_CUE: engine idle 4s | engine_playing=", car._engine.playing,
		" engine_bytes=", car._engine.stream.data.size(),
		" bus_db=", AudioServer.get_bus_volume_db(0),
		" devices=", AudioServer.get_output_device_list()
	)


## SPRITEST-Modus: jede Sprite-Funktion liefert nicht-leere Textur
## mit erwarteter Größe.
func _sprite_test() -> void:
	var checks := [
		["player", Sprites.player_sprite(), 24, 24],
		["car", Sprites.car_sprite(), 48, 24],
		["traffic", Sprites.traffic_sprite(), 40, 20],
		["police", Sprites.police_sprite(), 44, 22],
		["siren", Sprites.police_siren_sprite(), 12, 8],
		["ped", Sprites.ped_sprite(), 8, 8],
		["building0", Sprites.building_sprite(0), 200, 200],
		["building1", Sprites.building_sprite(1), 200, 200],
		["building2", Sprites.building_sprite(2), 200, 200],
		["pickup_health", Sprites.pickup_sprite("health"), 14, 14],
		["pickup_weapon", Sprites.pickup_sprite("weapon"), 14, 14],
		["bullet", Sprites.bullet_sprite(), 6, 6],
		["objective", Sprites.objective_sprite(), 28, 28],
		["lamp", Sprites.lamp_glow_sprite(), 64, 64],
	]
	var ok := true
	for c in checks:
		var tex: ImageTexture = c[1]
		var valid := tex != null and tex.get_width() == int(c[2]) and tex.get_height() == int(c[3])
		if not valid:
			ok = false
		print("SPRITE[", c[0], "] ok=", valid)
	var result := "PASS" if ok else "FAIL"
	print("SPRITEST: result=", result)
	get_tree().quit()


## SOUNDTEST-Modus: jeder Generator liefert nicht-leeren Stream.
func _sound_test() -> void:
	var checks := [
		["engine", Sounds.engine_loop()],
		["shot", Sounds.shot_sound()],
		["siren", Sounds.siren_loop()],
		["hit", Sounds.hit_sound()],
	]
	var ok := true
	for c in checks:
		var wav: AudioStreamWAV = c[1]
		var valid := wav != null and wav.data.size() > 0 and wav.mix_rate > 0
		if not valid:
			ok = false
		print("SOUND[", c[0], "] bytes=", wav.data.size() if wav else 0, " ok=", valid)
	var result := "PASS" if ok else "FAIL"
	print("SOUNDTEST: result=", result)
	get_tree().quit()


## FXTEST-Modus (T3.5.1): Effakt-Texturen korrekt + Explosion self-free.
## ONFOOTTEST-Modus (T3.6): Walk + Enter/Exit + Carjack + Fahren.
var _own_car: Node2D
var _walk_ok := false
var _enter_ok := false
var _exit_ok := false
var _jack_ok := false
var _drive_ok := false
var _jack_start := Vector2.ZERO


func _onfoot_test_init() -> void:
	_own_car = car
	_in_car = false
	player.visible = true
	active_object = player
	player.position = car.position + Vector2(60.0, 0.0)
	player.velocity = Vector2.ZERO


func _onfoot_tick(delta: float) -> void:
	_test_frames += 1
	match _test_frames:
		5:
			player.velocity = Vector2(40.0, 0.0)
		25:
			_walk_ok = player.position.x > _own_car.position.x + 60.0
			player.velocity = Vector2.ZERO
			player.position = _own_car.position + Vector2(40.0, 0.0)
		30:
			_toggle_car()
			_enter_ok = _in_car and car == _own_car
		40:
			_toggle_car()
			_exit_ok = not _in_car and player.visible
		50:
			player.position = traffic_cars[0].position + Vector2(40.0, 0.0)
		55:
			_toggle_car()
			_jack_ok = _in_car and car != _own_car
			_jack_start = car.position
		100:
			_drive_ok = car != null and car.position.distance_to(_jack_start) > 60.0
			var ok := _walk_ok and _enter_ok and _exit_ok and _jack_ok and _drive_ok
			print("ONFOOTTEST: walk=", _walk_ok, " enter=", _enter_ok,
				" exit=", _exit_ok, " jack=", _jack_ok, " drive=", _drive_ok,
				" result=", "PASS" if ok else "FAIL")
			get_tree().quit()
			return
	if not _in_car and _test_frames >= 5 and _test_frames <= 25:
		player.move_and_slide()
	if _in_car and car != null and _test_frames >= 55:
		car.throttle = 1.0
		car._physics_process(delta)


func _fx_test() -> void:
	var ok := true
	for f in range(Fx.EXPLOSION_FRAMES):
		var t: ImageTexture = Fx.explosion_sprite(f)
		if t == null or t.get_width() != 64:
			ok = false
	var fs: ImageTexture = Fx.fire_sprite(1)
	if fs == null or fs.get_height() != 20:
		ok = false
	var sk: ImageTexture = Fx.skid_mark_sprite()
	if sk == null or sk.get_width() != 16:
		ok = false
	var mf: ImageTexture = Fx.muzzle_flash_sprite()
	if mf == null or mf.get_width() != 12:
		ok = false
	var ex := Fx.spawn_explosion(self, Vector2(0.0, 0.0))
	var spawn_ok := ex != null and is_instance_valid(ex)
	print("FXTEST: textures_ok=", ok, " spawn_ok=", spawn_ok)
	var tm := get_tree().create_timer(1.0)
	tm.timeout.connect(func() -> void:
		var gone := not is_instance_valid(ex)
		print("FXTEST: autofree_ok=", gone)
		print("FXTEST: result=",
			"PASS" if (ok and spawn_ok and gone) else "FAIL")
		get_tree().quit())


## TEXTURETEST-Modus (T3.3.1): Tiles nicht-leer + erwartete Groesse.
func _texture_test() -> void:
	var checks := [
		["asphalt", Tex.asphalt_tile(64), 64],
		["sidewalk", Tex.sidewalk_tile(64), 64],
		["grass", Tex.grass_tile(64), 64],
	]
	var ok := true
	for c in checks:
		var img: Image = c[1].get_image()
		var valid := img != null and img.get_width() == int(c[2])
		if not valid:
			ok = false
		print("TEXTURE[", c[0], "] ok=", valid)
	print("TEXTURETEST: result=", "PASS" if ok else "FAIL")
	get_tree().quit()


## ROADTEST-Modus (T3.2.1): Network konnektiv + keine Degenerat-Edges.
func _road_test() -> void:
	var net := RoadNet.new()
	net.build()
	var n: int = net.nodes.size()
	var seen := {}
	seen[0] = true
	var stack := [0]
	while not stack.is_empty():
		var cur: int = stack.pop_back()
		for idx in net.edges_at(cur):
			var e: Dictionary = net.edges[idx]
			var other: int = e.b if e.a == cur else e.a
			if not seen.has(other):
				seen[other] = true
				stack.append(other)
	var ok := seen.size() == n
	var degen := 0
	for e in net.edges:
		if (net.nodes[e.b] - net.nodes[e.a]).length() < 100.0:
			degen += 1
	if degen > 0:
		ok = false
	var result := "PASS" if ok else "FAIL"
	print("ROADTEST: nodes=", n, " edges=", net.edges.size(),
		" connected=", seen.size(), " degen=", degen, " result=", result)
	get_tree().quit()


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
	rect.size = Config.PLAYER_SIZE
	shape.shape = rect
	player.add_child(shape)
	var vis := Sprite2D.new()
	vis.texture = Sprites.player_sprite()
	player.add_child(vis)
	add_child(player)

	# Tag-Standard / Nacht-Variante (PLAN3 D7): globaler Tint.
	var night := CanvasModulate.new()
	night.name = "NightModulate"
	night.color = Config.NIGHT_TINT if Config.NIGHT_MODE else Config.DAY_TINT
	add_child(night)


func _build_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.zoom = _target_zoom()
	add_child(camera)


## Schritt 3 (T3.1.1): Zoom setzt VIEW_WIDTH_M Meter als Sichtbreite
## (Original zeigt ~10-25 m, kein Ganzstadt-Pac-Man-Blick).
func _target_zoom() -> Vector2:
	var vp: float = get_viewport().get_visible_rect().size.x
	var z: float = vp / (Config.VIEW_WIDTH_M * Config.PX_PER_M)
	return Vector2(z, z)


func _build_modules() -> void:
	hud = Node.new()
	hud.name = "Hud"
	hud.set_script(load("res://scripts/hud.gd"))
	add_child(hud)
	hud.setup(self)

	wanted_mod = Node.new()
	wanted_mod.name = "Wanted"
	wanted_mod.set_script(load("res://scripts/wanted.gd"))
	add_child(wanted_mod)
	wanted_mod.setup(self)

	combat_mod = Node.new()
	combat_mod.name = "Combat"
	combat_mod.set_script(load("res://scripts/combat.gd"))
	add_child(combat_mod)
	combat_mod.setup(self)


func _create_car() -> void:
	car = CharacterBody2D.new()
	car.name = "Car"
	car.set_script(load("res://scripts/car.gd"))
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Config.CAR_SIZE
	shape.shape = rect
	car.add_child(shape)
	car.position = Vector2(150.0, 0.0)
	add_child(car)


func _process(delta: float) -> void:
	_update_camera(delta)
	hud.tick(delta)
	wanted_mod.tick(delta)
	combat_mod.tick(delta)
	if city != null and city.has_method("update_lights"):
		city.update_lights()


func _update_camera(delta: float) -> void:
	var off := Vector2.ZERO
	if shake > 0.0:
		shake = max(0.0, shake - delta)
		off = Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)) * (shake / 0.5)
	# Lookahead: Vorlauf in Richtung der aktuellen Velocity, sanft
	# interpoliert (exponentielle Annäherung), gecappt.
	var vel: Vector2 = active_object.velocity if active_object is CharacterBody2D else Vector2.ZERO
	var look_target := vel * Config.CAM_LOOKAHEAD
	look_target = look_target.limit_length(Config.CAM_LOOKAHEAD_MAX)
	_cam_look = _cam_look.lerp(look_target, min(delta * Config.CAM_LOOKAHEAD_SMOOTH, 1.0))
	camera.position = active_object.position + off + _cam_look


func _physics_process(_delta: float) -> void:
	match _test_mode:
		"player":
			player.move_and_slide()
			_test_frames += 1
			if _test_frames >= Config.TEST_PHYSICS_FRAMES:
				_finish_player_test()
			return
		"car":
			_car_test_tick()
			return
		"traffic":
			_traffic_test_tick()
			return
		"wanted":
			wanted_mod.test_tick()
			return
		"shoot":
			combat_mod.shoot_test_tick()
			return
		"score":
			combat_mod.score_test_tick()
			return
		"onfoot":
			_onfoot_tick(_delta)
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
		player.velocity = dir * Config.PLAYER_SPEED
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
				combat_mod.player_shoot()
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
		if car.has_method("set_ai"):
			car.set_ai(true)
		active_object = player
	else:
		# Carjacking (T3.6.2): naechstes Fahrzeug (eigenes Auto,
		# Traffic oder Polizei) within Range; fremde Autos werden
		# geklaut (KI aus, Script -> car.gd), Wanted +1.
		var target: Node2D = _nearest_vehicle()
		if target == null:
			return
		_in_car = true
		player.visible = false
		if target != car:
			wanted_mod.add_wanted(1)
			target.set_script(load("res://scripts/car.gd"))
			car = target
		if car.has_method("set_ai"):
			car.set_ai(false)
		active_object = car


## Naechstes Fahrzeug within CAR_ENTER_RANGE (eigenes + Traffic + Police).
func _nearest_vehicle() -> Node2D:
	var best: Node2D = null
	var best_d := Config.CAR_ENTER_RANGE
	var cands: Array = []
	if car != null:
		cands.append(car)
	for t in traffic_cars:
		cands.append(t)
	for p in wanted_mod._police:
		cands.append(p)
	for c in cands:
		if not is_instance_valid(c):
			continue
		var d := player.position.distance_to(c.position)
		if d < best_d:
			best_d = d
			best = c
	return best


## Car-Explosion (T3.6.3): Player raus, Health-Strich, Flash.
func _on_car_explode(c: Node2D) -> void:
	if car == c:
		car = null
		if _in_car:
			_in_car = false
			player.visible = true
			player.position = c.position
			active_object = player
			health = maxf(0.0, health - 50.0)
			hud.do_flash(0.3)
			shake = 0.4
			if health <= 0.0 and not game_over:
				combat_mod.game_over()


func _car_test_tick() -> void:
	# Phase 1: Gas für TEST_PHYSICS_FRAMES → Bewegung + Speed prüfen.
	if _test_phase == 0:
		_test_frames += 1
		if _test_frames >= Config.TEST_PHYSICS_FRAMES:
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
	if _test_frames >= Config.TEST_STEER_FRAMES:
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
		c.net = city.net
		c.add_to_group("traffic")
		add_child(c)
		traffic_cars.append(c)
	for i in range(10):
		var p := Node2D.new()
		p.set_script(load("res://scripts/pedestrian.gd"))
		p.position = Vector2(randf_range(-900.0, 900.0), randf_range(-900.0, 900.0))
		p.net = city.net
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
	# Gebäude-Block (0,0): Oberkante bei y=45 (BUILDING_SIZE 170);
	# Spieler-Halbbreite 12 → Stop bei ~33.
	var y := player.position.y
	var result := "PASS" if (y > 25.0 and y < 40.0) else "FAIL"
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