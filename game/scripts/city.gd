extends Node2D
## Phase 3 — Prozedurale Stadt: Straßen-Grid, Gehsteige, Gebäude mit Kollision.
## Straßenmitten bei k*PITCH; Blöcke dazwischen; Spawn-Kreuzung (0,0) ist Straße.

const BLOCKS := 8            # Blöcke pro Achse
const PITCH := 260.0
const ROAD_W := 60.0
const BUILDING_SIZE := 200.0
const ROAD_COLOR := Color("#202020")
const SIDEWALK_COLOR := Color("#4a4a4a")
const BUILDING_COLOR := Color("#3a414d")


func _ready() -> void:
	_build()


func _build() -> void:
	var half := BLOCKS * PITCH / 2.0 + ROAD_W / 2.0
	var asphalt := ColorRect.new()
	asphalt.color = ROAD_COLOR
	asphalt.size = Vector2(half * 2.0, half * 2.0)
	asphalt.position = Vector2(-half, -half)
	add_child(asphalt)

	for k in range(-BLOCKS / 2, BLOCKS / 2):
		for j in range(-BLOCKS / 2, BLOCKS / 2):
			var center := Vector2((k + 0.5) * PITCH, (j + 0.5) * PITCH)

			var sidewalk := ColorRect.new()
			sidewalk.color = SIDEWALK_COLOR
			sidewalk.size = Vector2(PITCH - ROAD_W, PITCH - ROAD_W)
			sidewalk.position = center - sidewalk.size / 2.0
			add_child(sidewalk)

			var building := StaticBody2D.new()
			building.position = center
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(BUILDING_SIZE, BUILDING_SIZE)
			shape.shape = rect
			building.add_child(shape)

			var vis := ColorRect.new()
			vis.color = BUILDING_COLOR
			vis.size = Vector2(BUILDING_SIZE, BUILDING_SIZE)
			vis.position = -vis.size / 2.0
			building.add_child(vis)
			add_child(building)