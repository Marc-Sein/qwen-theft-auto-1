extends Node2D
## Phase 3 (T3.2.2): Irregular-Stadt auf dem Road-Network: kurvrige
## Straßen-Ribbons (Gehweg, Asphalt, weiße Randlinien, gelbe Mittel-
## Striche), Gebaeude in Blocks, Parks mit Baeumen. Light-Pool bleibt.

const ROAD_W := 60.0
const SW := 15.0                  # Gehweg-Streifen pro Seite
const BUILDING_SIZE := 170.0
const DASH_STEP := 48.0
const DASH_LEN := 24.0
const LAMP_POOL := 3              # Max aktive PointLight2D (FPS-Gate)
const LAMP_RANGE := 300.0

const Sprites := preload("res://scripts/sprites.gd")
const Cfg := preload("res://scripts/config.gd")
const Tex := preload("res://scripts/textures.gd")
const RoadNet := preload("res://scripts/road_network.gd")

var focus: Node2D                 # Kamera-Fokus (setzt game.gd)
var net := RoadNet.new()
var _lamps: Array = []
var _lamp_spots: Array = []


func _ready() -> void:
	net.build()
	_build_grounds()
	_build_road_textures()
	var ribbon := Ribbon.new()
	ribbon.net = net
	ribbon.name = "Roads"
	add_child(ribbon)
	_build_blocks()
	_build_lights()


## Texturierte Stragen-Streifen als Polygon2D (UV = Welt-Koordinaten /
## Tile-Groesse): Gehwegbreites Streifenband + Asphaltband pro Edge.
func _build_road_textures() -> void:
	var tex_side := Tex.sidewalk_tile(64)
	var tex_asp := Tex.asphalt_tile(64)
	for ei in range(net.edges.size()):
		var e: Dictionary = net.edges[ei]
		var pts: PackedVector2Array = net.edge_points(e, 24)
		var l_side := PackedVector2Array()
		var r_side := PackedVector2Array()
		var l_asp := PackedVector2Array()
		var r_asp := PackedVector2Array()
		for i in range(pts.size()):
			var t := float(i) / float(pts.size() - 1)
			var tan: Vector2 = net.tangent_at(e, t)
			var perp := Vector2(-tan.y, tan.x)
			l_side.append(pts[i] + perp * (ROAD_W / 2.0 + SW))
			r_side.append(pts[i] - perp * (ROAD_W / 2.0 + SW))
			l_asp.append(pts[i] + perp * (ROAD_W / 2.0))
			r_asp.append(pts[i] - perp * (ROAD_W / 2.0))
		_add_strip(l_side, r_side, tex_side, 64.0)
		_add_strip(l_asp, r_asp, tex_asp, 64.0)


func _add_strip(left: PackedVector2Array, right: PackedVector2Array,
		tex: ImageTexture, tile: float) -> void:
	var poly := PackedVector2Array()
	var uv := PackedVector2Array()
	for p in left:
		poly.append(p)
		uv.append(Vector2(p.x / tile, p.y / tile))
	for i in range(right.size() - 1, -1, -1):
		var p: Vector2 = right[i]
		poly.append(p)
		uv.append(Vector2(p.x / tile, p.y / tile))
	var pg := Polygon2D.new()
	pg.polygon = poly
	pg.uv = uv
	pg.texture = tex
	pg.light_mask = 0
	add_child(pg)


## Erd-Basis pro Block (unten, unter Gehweg-Strips), damit keine
## Default-Clear-Farbe zwischen Strassen und Gebaeuden sichtbar ist.
func _build_grounds() -> void:
	for c in net.block_centers():
		var ground := ColorRect.new()
		ground.color = Cfg.pal("ground")
		ground.size = Vector2(230.0, 230.0)
		ground.position = c - ground.size / 2.0
		ground.pivot_offset = ground.size / 2.0
		ground.rotation = _street_angle(c)
		ground.light_mask = 0
		add_child(ground)


## Winkel der nächstgelegenen Straße zum Block-Zentrum: Häuser
## folgen der Street-Richtung statt starr achsenparallel (User-
## Feedback: "Strassen schief, houses gerade = crazy").
func _street_angle(c: Vector2) -> float:
	var best_d := 1e18
	var best_e: Dictionary = {}
	var best_t := 0.0
	for ei in range(net.edges.size()):
		var e: Dictionary = net.edges[ei]
		var pts: PackedVector2Array = net.edge_points(e, 12)
		for i in range(pts.size()):
			var d: float = c.distance_squared_to(pts[i])
			if d < best_d:
				best_d = d
				best_e = e
				best_t = float(i) / float(pts.size() - 1)
	if best_e.is_empty():
		return 0.0
	var tan: Vector2 = net.tangent_at(best_e, best_t)
	return atan2(tan.y, tan.x)


func _build_blocks() -> void:
	if OS.get_environment("QTA_NOBLD") == "1":
		return
	var centers := net.block_centers()
	var idx := 0
	for j in range(RoadNet.BLOCKS):
		for i in range(RoadNet.BLOCKS):
			var c: Vector2 = centers[idx]
			idx += 1
			var park := (i * 7 + j * 3) % 7 == 0
			if park:
				_build_park(c)
			else:
				_build_building(c)


func _build_building(c: Vector2) -> void:
	var building := StaticBody2D.new()
	building.position = c
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(BUILDING_SIZE, BUILDING_SIZE)
	shape.shape = rect
	building.add_child(shape)
	var vis := Sprite2D.new()
	vis.texture = Sprites.building_sprite(int(abs(c.x / RoadNet.PITCH)) % 3)
	# Häuser folgen der Street-Richtung (User-Feedback); Collision
	# bleibt achsenparallel fuer stabile Player-Stopps.
	vis.rotation = _street_angle(c)
	# Licht-Pass sparen: Gebäude werden nicht beleuchtet (FPS-Gate).
	vis.light_mask = 0
	building.add_child(vis)
	add_child(building)


func _build_park(c: Vector2) -> void:
	# Park-Wrapper rotiert mit der Street: Gras + Bäume folgen.
	var wrap := Node2D.new()
	wrap.position = c
	wrap.rotation = _street_angle(c)
	add_child(wrap)
	var grass := TextureRect.new()
	grass.texture = Tex.grass_tile(64)
	grass.stretch_mode = TextureRect.STRETCH_TILE
	grass.size = Vector2(220.0, 220.0)
	grass.position = -grass.size / 2.0
	grass.light_mask = 0
	wrap.add_child(grass)
	for k in range(4):
		var tree := Sprite2D.new()
		tree.texture = Sprites.tree_sprite()
		tree.position = Vector2(-70.0 + float(k) * 45.0,
			-40.0 + float(k % 2) * 80.0)
		tree.light_mask = 0
		wrap.add_child(tree)


func _build_lights() -> void:
	for p in net.nodes:
		_lamp_spots.append(p)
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


## Kurvrige Straßen-Ribbons: Gehweg, Asphalt, weiße Randlinien,
## gelbe Mittel-Striche. Bezier-Polylines, keine nackten Boxen.
class Ribbon extends Node2D:
	const ROAD_W := 60.0
	const SW := 15.0
	const DASH_STEP := 48.0
	const DASH_LEN := 24.0
	const Cfg := preload("res://scripts/config.gd")

	var net: RefCounted

	func _draw() -> void:
		# Asph/Gehweg kommen als texturierte Polygon2D-Strips (Kinder
		# dieses Nodes hier nicht: sie sind Geschwister). Hier nur noch
		# Randlinien + Mittelstriche obendrauf.
		for ei in range(net.edges.size()):
			var e: Dictionary = net.edges[ei]
			var pts: PackedVector2Array = net.edge_points(e)
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for i in range(pts.size()):
				var t := float(i) / float(pts.size() - 1)
				var tan: Vector2 = net.tangent_at(e, t)
				var perp := Vector2(-tan.y, tan.x)
				left.append(pts[i] + perp * (ROAD_W / 2.0 - 1.5))
				right.append(pts[i] - perp * (ROAD_W / 2.0 - 1.5))
			draw_polyline(left, Cfg.pal("cross"), 2.0)
			draw_polyline(right, Cfg.pal("cross"), 2.0)
			var len: float = (net.nodes[e.b] - net.nodes[e.a]).length()
			var steps := int(len / DASH_STEP)
			for s in range(steps):
				var t0 := float(s) * DASH_STEP / len
				var t1 := minf(t0 + DASH_LEN / len, 1.0)
				draw_polyline(PackedVector2Array([
					net.point_at(e, t0), net.point_at(e, (t0 + t1) * 0.5),
					net.point_at(e, t1)]), Cfg.pal("mark"), 3.0)