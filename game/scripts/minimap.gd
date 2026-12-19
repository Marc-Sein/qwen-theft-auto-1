extends Node2D
## Phase 3 — Mini-Map (als Kind eines CanvasLayer): Straßen, Gebäude, Punkte.

const SCALE := 0.06
const PITCH := 260.0
const BUILDING_SIZE := 200.0
const MAP_SIZE := Vector2(160, 160)

var player: Node2D
var car: Node2D


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("#000000"))
	var center := MAP_SIZE / 2.0
	var focus: Vector2 = player.position if player != null else Vector2.ZERO

	# Straßenlinien ( relativ zum Fokus, skaliert).
	for k in range(-4, 5):
		var x := (k * PITCH - focus.x) * SCALE + center.x
		draw_line(Vector2(x, 0), Vector2(x, MAP_SIZE.y), Color("#333333"), 1.0)
		var y := (k * PITCH - focus.y) * SCALE + center.y
		draw_line(Vector2(0, y), Vector2(MAP_SIZE.x, y), Color("#333333"), 1.0)

	# Gebäude-Blöcke.
	for k in range(-4, 4):
		for j in range(-4, 4):
			var c := Vector2((k + 0.5) * PITCH, (j + 0.5) * PITCH)
			var half_b := Vector2(BUILDING_SIZE * SCALE / 2.0, BUILDING_SIZE * SCALE / 2.0)
			draw_rect(Rect2((c - focus) * SCALE + center - half_b, Vector2(BUILDING_SIZE * SCALE, BUILDING_SIZE * SCALE)), Color("#3a414d"))

	if player != null:
		draw_circle(center, 3.0, Color("#00ff00"))
	if car != null:
		draw_circle((car.position - focus) * SCALE + center, 3.0, Color("#ff0000"))
	for c in get_tree().get_nodes_in_group("police"):
		draw_circle((c.position - focus) * SCALE + center, 3.0, Color("#ffffff"))