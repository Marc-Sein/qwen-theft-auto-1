extends Node2D
## Phase 4 — Fußgänger: Random-Walk, prallt an Gebäuden und Kartenkante ab.

const SPEED := 40.0
const PITCH := 260.0
const BOUND := 1000.0
const HALF_BLOCK := 85.0

var net: RefCounted          # wird am Spawn gesetzt (city.net)

const Sprites := preload("res://scripts/sprites.gd")

var dir := Vector2.RIGHT
var _t := 0.0
var vis: Sprite2D


func _ready() -> void:
	vis = Sprite2D.new()
	vis.name = "PedVis"
	vis.texture = Sprites.ped_sprite(randi() % 4)
	add_child(vis)
	_pick_dir()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_pick_dir()
		_t = randf_range(1.0, 3.0)
	var np := position + dir * SPEED * delta
	var in_now := _in_building(position)
	if abs(np.x) > BOUND or abs(np.y) > BOUND or (_in_building(np) and not in_now):
		dir = -dir
	else:
		# in_now: Bewegung nach außen erlauben, statt festzufrieren.
		position = np


func _pick_dir() -> void:
	var angles := [0.0, 0.785, 1.57, 2.356, 3.1416, 3.927, 4.712, 5.497]
	dir = Vector2.RIGHT.rotated(angles[randi() % 8])


func _in_building(p: Vector2) -> bool:
	if net == null:
		return false
	for c in net.block_centers():
		if abs(p.x - c.x) < HALF_BLOCK and abs(p.y - c.y) < HALF_BLOCK:
			return true
	return false