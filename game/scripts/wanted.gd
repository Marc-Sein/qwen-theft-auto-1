extends Node

const Config := preload("res://scripts/config.gd")

## Phase 2.2 — Wanted-Modul: Wanted-Level, Bust, Decay, Polizei-Spawn.
## Reiner Umbau aus main.gd — kein Verhaltenswechsel.

var game: Node2D

var _police: Array = []
var _bust_t := 0.0
var _wanted_decay_t := 0.0
var _ram_cd := 0.0
var _test_chase_d0 := 0.0
var _test_chase_d1 := 0.0


func setup(g: Node2D) -> void:
	game = g


## Pro Frame: Verbrechen erkennen, Bust-Check, Decay.
func tick(delta: float) -> void:
	_ram_cd -= delta

	# Verbrechen: Fussgaenger ueberfahren.
	if game._in_car:
		for p in game.peds:
			if not p.get_meta("hit", false) and game.active_object.position.distance_to(p.position) < 20.0:
				p.set_meta("hit", true)
				p.visible = false
				game.score += Config.SCORE_PED_HIT
				print("HIT score=", game.score, " frame=", game._test_frames)
				add_wanted(1)

	# Verbrechen: Polizei rammen.
	if game._in_car:
		for c in _police:
			if game.active_object.position.distance_to(c.position) < Config.RAM_RANGE and _ram_cd <= 0.0:
				_ram_cd = Config.RAM_COOLDOWN
				add_wanted(1)

	# Bust-Check: Polizei >1s nah an aktivem Objekt.
	var closest := false
	for c in _police:
		if game.active_object.position.distance_to(c.position) < Config.BUST_RANGE:
			closest = true
	if closest:
		_bust_t += delta
		if _bust_t > Config.BUST_TIME:
			bust()
	else:
		_bust_t = 0.0

	# Decay: wenn keine Polizei in Range -> nach Decay-Zeit ein Stern weniger.
	var any_near := false
	for c in _police:
		if game.active_object.position.distance_to(c.position) < Config.WANTED_NEAR_RANGE:
			any_near = true
	if any_near:
		_wanted_decay_t = 0.0
	else:
		_wanted_decay_t += delta
		if _wanted_decay_t > Config.WANTED_DECAY_TIME:
			_wanted_decay_t = 0.0
			if game.wanted > 0:
				game.wanted -= 1
				despawn()


func add_wanted(n: int) -> void:
	game.wanted = clampi(game.wanted + n, 0, Config.WANTED_MAX)
	_wanted_decay_t = 0.0
	despawn()
	spawn_for_wanted()


func spawn_for_wanted() -> void:
	# Roadblocks ab wanted >= 3 (T3.6.3): zwei stehende Polizei-Autos
	# vor dem Spieler quer zur Fahrtrichtung.
	if game.wanted >= 3:
		var dirv: Vector2 = game.facing if game.facing != Vector2.ZERO else Vector2.RIGHT
		var perp := Vector2(-dirv.y, dirv.x)
		for k in range(2):
			var rb := CharacterBody2D.new()
			rb.set_script(load("res://scripts/police.gd"))
			rb.target = game.player
			rb.wanted = game.wanted
			rb.hold = true
			rb.position = game.player.position + dirv * 220.0 \
				+ perp * (60.0 if k == 0 else -60.0)
			rb.add_to_group("police")
			game.add_child(rb)
			_police.append(rb)
	for i in range(game.wanted):
		var c := CharacterBody2D.new()
		c.set_script(load("res://scripts/police.gd"))
		c.target = game.player
		c.wanted = game.wanted
		var pos := Vector2.ZERO
		for tries in range(20):
			pos = Vector2((randi() % 9 - 4) * 260.0, (randi() % 9 - 4) * 260.0)
			var d := pos.distance_to(game.player.position)
			if d > Config.POLICE_SPAWN_MIN_DIST and d < Config.POLICE_SPAWN_MAX_DIST:
				break
		c.position = pos
		c.add_to_group("police")
		game.add_child(c)
		_police.append(c)


func despawn() -> void:
	for c in _police:
		c.queue_free()
	_police.clear()


func bust() -> void:
	print("BUSTED: wanted=", game.wanted)
	game.wanted = 0
	game.health = Config.HEALTH_MAX
	_bust_t = 0.0
	_wanted_decay_t = 0.0
	game.shake = 0.5
	game.hud.do_flash(0.35)
	game.combat_mod.play_hit(game.player.position)
	despawn()
	if game._in_car and game.car != null:
		game._in_car = false
		game.player.visible = true
		game.car.throttle = 0.0
		game.car.steer = 0.0
	game.player.position = Vector2(0.0, 0.0)
	game.active_object = game.player


## WANTEDTEST-Modus: Chase-Verdichtung + Bust.
func test_tick() -> void:
	game._test_frames += 1
	if game._test_frames == 60:
		var c: CharacterBody2D = _police[0]
		_test_chase_d0 = c.position.distance_to(game.player.position)
	elif game._test_frames == 130:
		var c: CharacterBody2D = _police[0]
		_test_chase_d1 = c.position.distance_to(game.player.position)
	elif game._test_frames == 140:
		for c in _police:
			c.position = game.player.position + Vector2(10.0, 0.0)
	elif game._test_frames >= 220:
		var chased_ok: bool = _test_chase_d1 < _test_chase_d0
		var busted_ok: bool = game.wanted == 0 and game.player.position == Vector2(0.0, 0.0)
		var result := "PASS" if (chased_ok and busted_ok) else "FAIL"
		print("WANTEDTEST: chase d0=", _test_chase_d0, " d1=", _test_chase_d1, " busted=", busted_ok, " result=", result)
		get_tree().quit()