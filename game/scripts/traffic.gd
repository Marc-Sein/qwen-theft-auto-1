extends CharacterBody2D
## Phase 4 — Traffic-KI: fährt achsenparallel auf Straßen, wählt an Kreuzungen
## eine Richtung, Raycast-Stop vor Hindernissen.

const SPEED := 120.0
const STOP_DIST := 40.0
const PITCH := 260.0

var dir := Vector2.RIGHT
var vis: ColorRect


func _ready() -> void:
	vis = ColorRect.new()
	vis.name = "TrafficVis"
	vis.size = Vector2(40, 20)
	vis.position = -vis.size / 2.0
	vis.color = Color("#7755cc")
	add_child(vis)


func _physics_process(_delta: float) -> void:
	var blocked := false
	var state := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + dir * STOP_DIST)
	query.exclude = [get_rid()]
	if state.intersect_ray(query).size() > 0:
		blocked = true

	if blocked:
		velocity = Vector2.ZERO
	else:
		velocity = dir * SPEED
		_maybe_turn()

	move_and_slide()
	vis.rotation = atan2(dir.y, dir.x)


func _maybe_turn() -> void:
	if randf() >= 0.02:
		return
	var on_x_line: bool = abs(fmod(global_position.x, PITCH)) < 5.0
	var on_y_line: bool = abs(fmod(global_position.y, PITCH)) < 5.0
	var new_dir := Vector2.ZERO
	if dir.x != 0.0 and on_x_line:
		# Horizontale Fahrt an x-Linie = Kreuzung → senkrechte Straße wählen.
		new_dir = Vector2.UP if randf() < 0.5 else Vector2.DOWN
	elif dir.y != 0.0 and on_y_line:
		new_dir = Vector2.LEFT if randf() < 0.5 else Vector2.RIGHT
	if new_dir != Vector2.ZERO and new_dir != -dir:
		dir = new_dir