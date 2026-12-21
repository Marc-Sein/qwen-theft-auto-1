extends Node2D
## Phase 3 — Prozedurale Stadt. Phase 2.3: Sprite-Visuals, Licht-Pool,
## Straßen-Details (markings.gd).

const BLOCKS := 8            # Blöcke pro Achse
const PITCH := 260.0
const ROAD_W := 60.0
const BUILDING_SIZE := 200.0
# Farben via Config.pal (Tag-Standard / Nacht-Variante, ART.md v2).
const LAMP_POOL := 3         # Max aktive PointLight2D (FPS-Gate >=55)
const LAMP_RANGE := 300.0

const Sprites := preload("res://scripts/sprites.gd")
## Direct-Preload: class_name-Register fehlt bei Laufzeit-Load.
const Cfg := preload("res://scripts/config.gd")

var focus: Node2D            # Kamera-Fokus (setzt game.gd)
var _lamps: Array = []
var _lamp_spots: Array = []


func _ready() -> void:
	_build()
	_build_lights()


func _build() -> void:
	var half := BLOCKS * PITCH / 2.0 + ROAD_W / 2.0
	var asphalt := ColorRect.new()
	asphalt.color = Cfg.pal("asphalt")
	asphalt.size = Vector2(half * 2.0, half * 2.0)
	asphalt.position = Vector2(-half, -half)
	add_child(asphalt)

	for k in range(-BLOCKS / 2, BLOCKS / 2):
		for j in range(-BLOCKS / 2, BLOCKS / 2):
			var center := Vector2((k + 0.5) * PITCH, (j + 0.5) * PITCH)

			var sidewalk := ColorRect.new()
			sidewalk.color = Cfg.pal("sidewalk")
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

			var vis := Sprite2D.new()
			vis.texture = Sprites.building_sprite((k + j + 100) % 3)
			# Licht-Pass sparen: Gebäude werden nicht beleuchtet
			# (FPS-Gate), nur Straße + Entities tragen Licht.
			vis.light_mask = 0
			building.add_child(vis)
			add_child(building)

	var markings := Node2D.new()
	markings.name = "Markings"
	markings.set_script(load("res://scripts/markings.gd"))
	markings.light_mask = 0
	add_child(markings)


func _build_lights() -> void:
	for k in range(-BLOCKS / 2, BLOCKS / 2 + 1):
		for j in range(-BLOCKS / 2, BLOCKS / 2 + 1):
			_lamp_spots.append(Vector2(k * PITCH, j * PITCH))
	var tex := Sprites.lamp_glow_sprite()
	for i in range(LAMP_POOL):
		var l := PointLight2D.new()
		l.texture = tex
		l.texture_scale = 1.2
		l.energy = 0.7
		l.enabled = false
		add_child(l)
		_lamps.append(l)


## Light-Pool: die LAMP_POOL nächstgelegenen Laternen aktivieren
## (Distanz-Culling, FPS-Gate).
func update_lights() -> void:
	if focus == null:
		return
	var cam := focus.position
	var order := _lamp_spots.duplicate()
	order.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return cam.distance_squared_to(a) < cam.distance_squared_to(b))
	for i in range(_lamps.size()):
		if i < order.size():
			_lamps[i].enabled = cam.distance_to(order[i]) < LAMP_RANGE
			_lamps[i].position = order[i]
		else:
			_lamps[i].enabled = false