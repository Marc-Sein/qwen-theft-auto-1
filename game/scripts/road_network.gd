extends RefCounted
## Schritt 3 (T3.2.1): Irregular-Network mit Kurven (PLAN3 D4).
## Jittered Lattice-Nodes + Edges als quadratische Beziers (Bow-Offset,
## abgerundete Ecken) + diagonale Konnektoren fuer Irregularitaet.
## Deterministisch (Seed), headless-testbar via QTA_ROADTEST.

const PITCH := 260.0
const BLOCKS := 8
const JITTER := 24.0
const BOW_MAX := 30.0

var nodes: Array = []      # Vector2, (BLOCKS+1)^2 Lattice, jittered
var edges: Array = []      # Dicts {a: int, b: int, bow: float}
var _index := {}           # node int -> [edge-indices]


func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1997
	var n := BLOCKS + 1
	nodes.clear()
	edges.clear()
	for j in range(n):
		for i in range(n):
			var p := Vector2(
				(float(i) - BLOCKS / 2.0) * PITCH,
				(float(j) - BLOCKS / 2.0) * PITCH)
			p += Vector2(
				rng.randf_range(-JITTER, JITTER),
				rng.randf_range(-JITTER, JITTER))
			nodes.append(p)
	# Ortho-Edges zwischen Nachbarn (Raster-Topologie bleibt als
	# Sicherheitsnetz fuer Konnektivitaet).
	for j in range(n):
		for i in range(n):
			var a := j * n + i
			if i + 1 < n:
				edges.append({"a": a, "b": a + 1,
					"bow": rng.randf_range(-BOW_MAX, BOW_MAX)})
			if j + 1 < n:
				edges.append({"a": a, "b": a + n,
					"bow": rng.randf_range(-BOW_MAX, BOW_MAX)})
	# Diagonal-Konnektoren: Irregularitaet wie im Original.
	for k in range(BLOCKS * 2):
		var a := rng.randi() % (n * n)
		var i := a % n
		var j := a / n
		if i + 1 < n and j + 1 < n and rng.randf() < 0.35:
			edges.append({"a": j * n + i, "b": (j + 1) * n + i + 1,
				"bow": rng.randf_range(-BOW_MAX, BOW_MAX)})
	_index_rebuild()


func _index_rebuild() -> void:
	_index.clear()
	for idx in range(edges.size()):
		var e: Dictionary = edges[idx]
		if not _index.has(e.a):
			_index[e.a] = []
		if not _index.has(e.b):
			_index[e.b] = []
		_index[e.a].append(idx)
		_index[e.b].append(idx)


func edges_at(node: int) -> Array:
	return _index.get(node, [])


## Polyline-Punkte einer Edge (quadratischer Bezier), fuer Render + Pfade.
func edge_points(e: Dictionary, steps: int = 12) -> PackedVector2Array:
	var a: Vector2 = nodes[e.a]
	var b: Vector2 = nodes[e.b]
	var ctrl := _ctrl(e)
	var out := PackedVector2Array()
	for s in range(steps + 1):
		out.append(quad(a, ctrl, b, float(s) / float(steps)))
	return out


func _ctrl(e: Dictionary) -> Vector2:
	var a: Vector2 = nodes[e.a]
	var b: Vector2 = nodes[e.b]
	var dir := b - a
	var perp := Vector2(-dir.y, dir.x).normalized()
	return (a + b) * 0.5 + perp * float(e.bow)


static func quad(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(c, t).lerp(c.lerp(b, t), t)


func point_at(e: Dictionary, t: float) -> Vector2:
	return quad(nodes[e.a], _ctrl(e), nodes[e.b], clampf(t, 0.0, 1.0))


func tangent_at(e: Dictionary, t: float) -> Vector2:
	var a: Vector2 = nodes[e.a]
	var c: Vector2 = _ctrl(e)
	var b: Vector2 = nodes[e.b]
	var d := (c - a) * (1.0 - t) + (b - c) * t
	return d.normalized()


##Edges von Node `from`, ohne die Edge `not_edge` ( fuer KI-Fortsetzung).
func connected_edges(from: int, not_edge: int) -> Array:
	var res := []
	for idx in edges_at(from):
		if idx != not_edge:
			res.append(idx)
	return res


## Block-Mittelpunkte (Durchschnitt der 4 Eck-Nodes) fuer Gebaeude/Parks.
func block_centers() -> Array:
	var n := BLOCKS + 1
	var res := []
	for j in range(BLOCKS):
		for i in range(BLOCKS):
			var c: Vector2 = (nodes[j * n + i] + nodes[j * n + i + 1]
				+ nodes[(j + 1) * n + i] + nodes[(j + 1) * n + i + 1]) / 4.0
			res.append(c)
	return res