extends Node

const Config := preload("res://scripts/config.gd")
const Sprites := preload("res://scripts/sprites.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Fx := preload("res://scripts/fx.gd")

## Phase 2.2 — Combat-Modul: Bullets, Pickups, Schiessen, Objectives,
## Score, Game-Over. Reiner Umbau aus main.gd — kein Verhaltenswechsel.

var game: Node2D

var _test_hp_ok := false
var _test_score_ok := false


func setup(g: Node2D) -> void:
	game = g


## Pro Frame: Bullets, Pickups, Objectives.
func tick(delta: float) -> void:
	_update_bullets(delta)
	_update_pickups()
	_update_objectives()


func _update_bullets(delta: float) -> void:
	for b in get_tree().get_nodes_in_group("bullets"):
		var friendly: bool = b.get_meta("friendly", false)
		var speed := Config.BULLET_SPEED_FRIENDLY if friendly else Config.BULLET_SPEED_ENEMY
		var dir: Vector2 = b.get_meta("dir")
		b.position += dir * speed * delta
		var t: float = b.get_meta("t") + delta
		b.set_meta("t", t)
		if t > Config.BULLET_LIFE:
			b.queue_free()
			continue
		if friendly:
			for c in game.wanted_mod._police:
				if c.position.distance_to(b.position) < Config.BULLET_HIT_POLICE_RADIUS:
					c.hp -= Config.POLICE_HIT_DAMAGE
					if c.hp <= 0.0:
						game.score += Config.SCORE_POLICE_KILL
						game.wanted_mod._police.erase(c)
						Fx.spawn_explosion(get_tree().root, c.position)
						c.queue_free()
					b.queue_free()
					break
		else:
			# Feindliche Kugeln treffen das Auto (T3.6.3).
			if game.car != null and game.active_object == game.car \
					and game.car.position.distance_to(b.position) < 30.0:
				game.car.damage(Config.PLAYER_HIT_DAMAGE)
				game.shake = 0.2
				b.queue_free()
				continue
			if game.active_object.position.distance_to(b.position) < Config.BULLET_HIT_PLAYER_RADIUS:
				game.health = max(0.0, game.health - Config.PLAYER_HIT_DAMAGE)
				game.shake = 0.25
				game.hud.do_flash(0.2)
				play_hit(b.position)
				if game.health <= 0.0 and not game.game_over:
					game_over()
				b.queue_free()


func player_shoot() -> void:
	if game.weapon <= 0:
		return
	var dir: Vector2 = game.facing
	var b := Node2D.new()
	b.name = "PlayerBullet"
	b.position = game.active_object.position + dir * 20.0
	var vb := Sprite2D.new()
	vb.texture = Sprites.bullet_sprite()
	b.add_child(vb)
	b.set_meta("dir", dir)
	b.set_meta("t", 0.0)
	b.set_meta("friendly", true)
	b.add_to_group("bullets")
	get_tree().root.add_child(b)
	Fx.spawn_muzzle(get_tree().root, b.position)
	_play_one_shot(Sounds.shot_sound(), b.position)


## Einmaliger Sound am Weltpunkt; Player wird nach finished entfernt.
func _play_one_shot(stream: AudioStreamWAV, pos: Vector2) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.global_position = pos
	p.finished.connect(p.queue_free)
	get_tree().root.add_child(p)
	p.play()


## Treffer-Sound (Bust/Hit, T2.4.2).
func play_hit(pos: Vector2) -> void:
	_play_one_shot(Sounds.hit_sound(), pos)


func build_pickups() -> void:
	for i in range(Config.PICKUP_COUNT):
		spawn_pickup("health", Vector2.ZERO)
	for i in range(Config.PICKUP_COUNT):
		spawn_pickup("weapon", Vector2.ZERO)


func spawn_pickup(ptype: String, pos: Vector2, forced := false) -> void:
	var p := Node2D.new()
	p.add_to_group("pickups")
	p.set_meta("ptype", ptype)
	var vis := Sprite2D.new()
	vis.texture = Sprites.pickup_sprite(ptype)
	p.add_child(vis)
	if forced:
		p.position = pos
	else:
		p.position = Vector2(randf_range(-900.0, 900.0), randf_range(-900.0, 900.0))
		for tries in range(20):
			if not _point_in_building(p.position):
				break
			p.position = Vector2(randf_range(-900.0, 900.0), randf_range(-900.0, 900.0))
	game.add_child(p)
	game.pickups.append(p)


func _point_in_building(pt: Vector2) -> bool:
	var c := Vector2(
		floor((pt.x - 130.0) / 260.0) * 260.0 + 130.0,
		floor((pt.y - 130.0) / 260.0) * 260.0 + 130.0
	)
	return abs(pt.x - c.x) < 100.0 and abs(pt.y - c.y) < 100.0


func _update_pickups() -> void:
	for p in game.pickups:
		if not is_instance_valid(p):
			continue
		if game.active_object.position.distance_to(p.position) < Config.PICKUP_RADIUS:
			if p.get_meta("ptype") == "health":
				game.health = min(Config.HEALTH_MAX, game.health + Config.HEALTH_PICKUP_AMOUNT)
			else:
				game.weapon = 1
			game.pickups.erase(p)
			p.queue_free()


func spawn_objective() -> void:
	if game.objectives.size() >= 3:
		return
	var o := Node2D.new()
	o.name = "Objective"
	var vis := Sprite2D.new()
	vis.texture = Sprites.objective_sprite()
	vis.modulate.a = 0.8
	o.add_child(vis)
	var pos := Vector2.ZERO
	for tries in range(20):
		pos = Vector2((randi() % 9 - 4) * 260.0, (randi() % 9 - 4) * 260.0)
		if pos.distance_to(game.player.position) > 300.0:
			break
	o.position = pos
	game.add_child(o)
	game.objectives.append(o)


func _update_objectives() -> void:
	if game.game_over or game.objectives.is_empty():
		return
	var o: Node2D = game.objectives[0]
	if game.active_object.position.distance_to(o.position) < 30.0:
		game.score += Config.SCORE_OBJECTIVE
		game.objectives.pop_front()
		o.queue_free()
		if game.objectives.is_empty():
			print("ALL OBJECTIVES DONE, score=", game.score)
		spawn_objective()


func game_over() -> void:
	game.game_over = true
	print("GAME OVER, score=", game.score)
	game.hud.show_game_over()
	if game._in_car:
		game.car.throttle = 0.0
		game.car.steer = 0.0
	game.player.velocity = Vector2.ZERO


## SCORTEST-Modus: Ped-Treffer -> Score, dann gegnerischer Schuss -> Game-Over.
func score_test_tick() -> void:
	game._test_frames += 1
	if game._test_frames == 10:
		var p: Node2D = game.peds[0]
		p.position = game.car.position
	elif game._test_frames == 40:
		_test_score_ok = game.score >= 10
		game.health = 5.0
		# Feind-Kugeln treffen jetzt das Auto (T3.6.3): Auto fast
		# kaputt setzen, damit der Schuss Brand->Explosion->Game-Over
		# ausloest (Explosion ~3s spaeter).
		if game.car != null:
			game.car.hp = 4.0
		var b := Node2D.new()
		b.position = game.active_object.position + Vector2(100.0, 0.0)
		var vb := Sprite2D.new()
		vb.texture = Sprites.bullet_sprite()
		vb.modulate = Color(1.0, 0.9, 0.6)
		b.add_child(vb)
		b.set_meta("dir", Vector2.LEFT)
		b.set_meta("t", 0.0)
		b.add_to_group("bullets")
		get_tree().root.add_child(b)
	if game._test_frames >= 280:
		var result := "PASS" if (_test_score_ok and game.game_over) else "FAIL"
		print("SCORTEST: score_ok=", _test_score_ok, " game_over=", game.game_over, " result=", result)
		get_tree().quit()


## SHOOTTEST-Modus: Schiessen auf Polizei + Heil-Pickup.
func shoot_test_tick() -> void:
	game._test_frames += 1
	if game._test_frames % 10 == 0:
		player_shoot()
	if game._test_frames == 20:
		_test_hp_ok = game.health == 75.0
	if game._test_frames >= 240:
		var police_gone: bool = game.wanted_mod._police.is_empty()
		var result := "PASS" if (police_gone and _test_hp_ok) else "FAIL"
		print("SHOOTTEST: hp_ok=", _test_hp_ok, " police_gone=", police_gone, " result=", result)
		get_tree().quit()