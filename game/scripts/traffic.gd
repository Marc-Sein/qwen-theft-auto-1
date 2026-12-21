extends CharacterBody2D
## Phase 3 (T3.2.3): Traffic folgt den Road-Network-Edges (Bezier-
## Pfaende) statt achsenparallel dem Gitter. An Nodes waehlt die
## fortgesetzte Edge, bevorzugt geradeaus (Tangenten-Dot).

const SPEED := 120.0
const STOP_DIST := 40.0

const Sprites := preload("res://scripts/sprites.gd")

var net: RefCounted          # wird am Spawn gesetzt (city.net)
var ai := true               # false = gecarjacked, KI aus
var dir := Vector2.RIGHT     # Legacy-Feld (Tests)


func set_ai(on: bool) -> void:
	ai = on
var vis: Sprite2D
var _edge := -1
var _rev := false            # true = Fahrtrichtung b->a
var _u := 0.0                # Parameter 0..1 entlang a->b


func _ready() -> void:
	vis = Sprite2D.new()
	vis.name = "TrafficVis"
	vis.texture = Sprites.traffic_sprite(randi() % 4)
	add_child(vis)
	if net != null and net.edges.size() > 0:
		_edge = randi() % net.edges.size()
		_rev = randf() < 0.5
		_u = 0.0 if not _rev else 1.0


func _physics_process(delta: float) -> void:
	if not ai:
		return
	if net == null or _edge < 0 or _edge >= net.edges.size():
		return
	var e: Dictionary = net.edges[_edge]
	var len: float = (net.nodes[e.b] - net.nodes[e.a]).length()

	# Raycast-Stop vor Hindernissen.
	var state := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		global_position, global_position + dir * STOP_DIST)
	query.exclude = [get_rid()]
	var blocked := state.intersect_ray(query).size() > 0

	if not blocked:
		var step: float = SPEED * delta / maxf(len, 1.0)
		if _rev:
			_u -= step
			if _u <= 0.0:
				_u = step
				_jump(int(e.a), _edge)
		else:
			_u += step
			if _u >= 1.0:
				_u = 1.0 + (1.0 - _u) * -1.0
				_u = clampf(_u, 0.0, 1.0)
				_jump(int(e.b), _edge)
		e = net.edges[_edge]

	var tt: float = _u
	var pos: Vector2 = net.point_at(e, tt)
	var tan: Vector2 = net.tangent_at(e, tt)
	if _rev:
		tan = -tan
	dir = tan
	velocity = tan * SPEED
	position = pos
	move_and_slide()
	vis.rotation = atan2(tan.y, tan.x)


## An Node `node` weiterfahren: waehlt unter den connected-Edges die
## mit der besten Fortsetzungs-Richtung (Tangenten-Dot).
func _jump(node: int, prev: int) -> void:
	var cand: Array = net.connected_edges(node, prev)
	if cand.is_empty():
		return
	var cur: Dictionary = net.edges[prev]
	var cur_dir: Vector2 = net.tangent_at(cur, 0.0 if _rev else 1.0)
	if _rev:
		cur_dir = -cur_dir
	var best: int = cand[0]
	var best_dot := -2.0
	for idx in cand:
		var ce: Dictionary = net.edges[idx]
		var out_dir: Vector2
		if int(ce.a) == node:
			out_dir = net.tangent_at(ce, 0.0)
		else:
			out_dir = -net.tangent_at(ce, 1.0)
		var dot: float = out_dir.dot(cur_dir)
		if dot > best_dot:
			best_dot = dot
			best = idx
	_edge = best
	_rev = int(net.edges[best].b) == node
	_u = 1.0 if _rev else 0.0