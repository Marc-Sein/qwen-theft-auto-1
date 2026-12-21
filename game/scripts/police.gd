extends CharacterBody2D
## Phase 5 — Polizei: verfolgt den Spieler (wanted>=1), rammt,
## schießt ab wanted>=2. Sirene blinkt.

const SPEED := 260.0
const CHASE_RANGE := 1200.0
const SHOOT_RANGE := 500.0

const Sprites := preload("res://scripts/sprites.gd")
const Sounds := preload("res://scripts/sounds.gd")

var target: Node2D
var wanted := 0
var hp := 50.0
var shoot_cd := 0.0
var hold := false            # true = Roadblock (steht, chased nicht)


func set_ai(on: bool) -> void:
	hold = not on
var vis: Sprite2D
var siren: Sprite2D


func _ready() -> void:
	vis = Sprite2D.new()
	vis.name = "PoliceVis"
	vis.texture = Sprites.police_sprite()
	add_child(vis)
	siren = Sprite2D.new()
	siren.name = "Siren"
	siren.texture = Sprites.police_siren_sprite()
	vis.add_child(siren)
	# Siren-Loop wenn wanted >= 1 (T2.4.2).
	if wanted >= 1:
		var siren_audio := AudioStreamPlayer2D.new()
		siren_audio.name = "SirenAudio"
		siren_audio.stream = Sounds.siren_loop()
		siren_audio.volume_db = -10.0
		siren_audio.finished.connect(func() -> void: siren_audio.playing = true)
		add_child(siren_audio)
		siren_audio.playing = true


func _physics_process(delta: float) -> void:
	shoot_cd -= delta
	# Sirene blinkt (visible-Toggle, ersetzt den alten Color-Wechsel).
	siren.visible = fmod(Time.get_ticks_msec(), 600.0) < 300.0

	if hold or target == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var to := target.position - position
	var dist := to.length()

	if wanted >= 1 and dist < CHASE_RANGE:
		var dir := to.normalized()
		velocity = dir * SPEED
		move_and_slide()
		vis.rotation = atan2(dir.y, dir.x)
		if wanted >= 2 and shoot_cd <= 0.0 and dist < SHOOT_RANGE:
			shoot_cd = 0.8
			_shoot(dir)
	else:
		velocity = Vector2.ZERO
		move_and_slide()


func _shoot(dir: Vector2) -> void:
	var b := Node2D.new()
	b.name = "Bullet"
	b.position = position + dir * 20.0
	var vb := Sprite2D.new()
	vb.texture = Sprites.bullet_sprite()
	vb.modulate = Color(1.0, 0.9, 0.6)  # feindlicher Ton (ART.md)
	b.add_child(vb)
	b.set_meta("dir", dir)
	b.set_meta("t", 0.0)
	b.add_to_group("bullets")
	get_tree().root.add_child(b)