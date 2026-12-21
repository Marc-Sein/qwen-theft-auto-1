extends RefCounted
## Schritt 3 (T3.5.1): Prozedurale Effekte (PLAN3 D6, keine Assets).
## Explosions-Frames (expandierender Blob + Smoke), Auto-Brand-Flicker,
## Skid-Marks, Muzzle-Flash; Smoke-Burst via CPUParticles2D. Alle
## Spawn-Funktionen self-freeen (Timer-Ketten), headless-testbar via
## QTA_FXTEST.

const Cfg := preload("res://scripts/config.gd")

const EXPLOSION_FRAMES := 8


## Frame f (0..7): expandierender Feuer-Blob + dunkler Smoke-Ring.
static func explosion_sprite(frame: int) -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var t := clampf(float(frame) / float(EXPLOSION_FRAMES - 1), 0.0, 1.0)
	var radius := 10.0 + t * 20.0
	var center := Vector2(32.0, 32.0)
	for y in range(size):
		for x in range(size):
			var d := (Vector2(float(x), float(y)) - center).length()
			if d <= radius * 0.45:
				# Kern: heiss -> rot mit fallender Alpha.
				img.set_pixel(x, y, Color(
					1.0, clampf(0.9 - t * 0.55, 0.0, 1.0),
					clampf(0.25 - t * 0.2, 0.0, 1.0),
					clampf(1.0 - t * 0.6, 0.0, 1.0)))
			elif d <= radius:
				# Smoke-Ring: dunkelgrau, wachsend, verblasst.
				img.set_pixel(x, y, Color(
					0.30, 0.28, 0.26, clampf(0.75 - t * 0.65, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Brand-Frame f: kleiner flackernder Blob (orange/gelb).
static func fire_sprite(frame: int) -> ImageTexture:
	var size := 20
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(10.0, 12.0)
	var h := 6.0 + float(frame % 3) * 3.0
	for y in range(size):
		for x in range(size):
			var d := (Vector2(float(x), float(y)) - center).length()
			if d <= h * 0.5:
				img.set_pixel(x, y, Color(1.0, 0.85, 0.25, 0.9))
			elif d <= h:
				img.set_pixel(x, y, Color(0.9, 0.35, 0.1, 0.6))
	return ImageTexture.create_from_image(img)


## Skid-Mark: dunkler transparenter Strich mit Alpha-Rand.
static func skid_mark_sprite() -> ImageTexture:
	var img := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	for y in range(8):
		for x in range(16):
			var edge := y == 0 or y == 7 or x == 0 or x == 15
			var a := 0.25 if edge else 0.45
			img.set_pixel(x, y, Color(0.08, 0.08, 0.09, a))
	return ImageTexture.create_from_image(img)


## Muzzle-Flash: gelber Kern + Strahlen-Kurzblitz.
static func muzzle_flash_sprite() -> ImageTexture:
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	var center := Vector2(6.0, 6.0)
	for y in range(12):
		for x in range(12):
			var d := (Vector2(float(x), float(y)) - center).length()
			if d <= 3.0:
				img.set_pixel(x, y, Color(1.0, 0.95, 0.6, 0.95))
			elif d <= 5.5:
				img.set_pixel(x, y, Color(1.0, 0.75, 0.25, 0.6))
	return ImageTexture.create_from_image(img)


## Explosion: Frame-Animation ueber Timer-Kette + Smoke-Burst; self-free.
static func spawn_explosion(parent: Node, pos: Vector2) -> Node2D:
	var n := Node2D.new()
	n.name = "FxExplosion"
	n.position = pos
	var vis := Sprite2D.new()
	vis.texture = explosion_sprite(0)
	n.add_child(vis)
	parent.add_child(n)
	_smoke_burst(n)
	for i in range(EXPLOSION_FRAMES - 1):
		var tm := n.get_tree().create_timer(0.07 * float(i + 1))
		tm.timeout.connect(_frame_cb.bind(vis, i + 1))
	n.get_tree().create_timer(0.7).timeout.connect(n.queue_free)
	return n


static func _frame_cb(vis: Sprite2D, frame: int) -> void:
	if not is_instance_valid(vis):
		return
	vis.texture = explosion_sprite(frame)
	vis.scale = Vector2.ONE * (1.0 + 0.18 * float(frame))


## Smoke-Burst: CPUParticles2D one_shot, self-free nach 1.2s.
static func _smoke_burst(n: Node2D) -> void:
	var p := CPUParticles2D.new()
	p.amount = 14
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.8
	p.direction = Vector2.ZERO
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 50.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.modulate = Color(0.35, 0.33, 0.31, 0.7)
	n.add_child(p)
	p.emitting = true
	var tm := n.get_tree().create_timer(1.2)
	tm.timeout.connect(p.queue_free)


## Brand: flackernde flame-Sprites ueber `duration`, dann self-free.
## (Sequentielle Timer-Kette, damit Frames echt flickern.)
static func spawn_fire(parent: Node, pos: Vector2, duration: float) -> Node2D:
	var n := Node2D.new()
	n.name = "FxFire"
	n.position = pos
	var vis := Sprite2D.new()
	vis.texture = fire_sprite(0)
	n.add_child(vis)
	parent.add_child(n)
	_fire_chain(n.get_tree(), vis, 0.0, duration)
	n.get_tree().create_timer(duration).timeout.connect(n.queue_free)
	return n


static func _fire_chain(tree: SceneTree, vis: Sprite2D,
		e: float, duration: float) -> void:
	if not is_instance_valid(vis) or e >= duration:
		return
	vis.texture = fire_sprite(int(e * 10.0))
	var tm := tree.create_timer(0.1)
	tm.timeout.connect(func() -> void:
		_fire_chain(tree, vis, e + 0.1, duration))


## Skid-Mark: dunkler Decal, self-free nach `life` Sekunden.
static func spawn_skid(parent: Node, pos: Vector2, rot: float,
		life: float = 8.0) -> Node2D:
	var n := Node2D.new()
	n.name = "FxSkid"
	n.position = pos
	n.rotation = rot
	var vis := Sprite2D.new()
	vis.texture = skid_mark_sprite()
	n.add_child(vis)
	parent.add_child(n)
	var tm := n.get_tree().create_timer(life)
	tm.timeout.connect(n.queue_free)
	return n


## Muzzle-Flash: Kurzblitz, self-free nach 0.08s.
static func spawn_muzzle(parent: Node, pos: Vector2) -> Node2D:
	var n := Node2D.new()
	n.name = "FxMuzzle"
	n.position = pos
	var vis := Sprite2D.new()
	vis.texture = muzzle_flash_sprite()
	n.add_child(vis)
	parent.add_child(n)
	n.get_tree().create_timer(0.08).timeout.connect(n.queue_free)
	return n