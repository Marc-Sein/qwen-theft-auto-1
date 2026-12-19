extends CharacterBody2D
## Phase 5 — Polizei: verfolgt den Spieler (wanted>=1), rammt,
## schießt ab wanted>=2. Sirene blinkt.

const SPEED := 260.0
const CHASE_RANGE := 1200.0
const SHOOT_RANGE := 500.0

var target: Node2D
var wanted := 0
var hp := 50.0
var shoot_cd := 0.0
var vis: ColorRect
var siren: ColorRect


func _ready() -> void:
	vis = ColorRect.new()
	vis.name = "PoliceVis"
	vis.size = Vector2(44, 22)
	vis.position = -vis.size / 2.0
	vis.color = Color("#2244cc")
	add_child(vis)
	siren = ColorRect.new()
	siren.name = "Siren"
	siren.size = Vector2(12, 8)
	siren.position = Vector2(-6, -4)
	siren.color = Color("#ff2244")
	vis.add_child(siren)


func _physics_process(delta: float) -> void:
	shoot_cd -= delta
	siren.color = Color("#ff2244") if fmod(Time.get_ticks_msec(), 600.0) < 300.0 else Color("#2244ff")

	if target == null:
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
	var vb := ColorRect.new()
	vb.size = Vector2(6, 6)
	vb.position = Vector2(-3, -3)
	vb.color = Color("#ffffaa")
	b.add_child(vb)
	b.set_meta("dir", dir)
	b.set_meta("t", 0.0)
	b.add_to_group("bullets")
	get_tree().root.add_child(b)