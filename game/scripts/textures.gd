extends RefCounted
## Schritt 3 (T3.3.1): Prozedurale Tile-Texturen (PLAN3 D6, keine
## Asset-Downloads). Deterministischer Hash-Noise; headless-testbar
## via QTA_TEXTURETEST. Alle Tiles geben ImageTexture zurueck.

const Cfg := preload("res://scripts/config.gd")


static func _hash(x: int, y: int, s: int) -> float:
	var h := x * 374761393 + y * 668265263 + s * 1442695041
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xff) / 255.0


## Asphalt: Basis-Farbe + feines Rauschen + groeberes Muster.
static func asphalt_tile(size: int = 64) -> ImageTexture:
	var base: Color = Cfg.pal("asphalt")
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var n := _hash(x, y, 7) * 0.10 + _hash(x / 2, y / 2, 3) * 0.08
			var f := 0.92 + n
			img.set_pixel(x, y, Color(
				clampf(base.r * f, 0.0, 1.0),
				clampf(base.g * f, 0.0, 1.0),
				clampf(base.b * f, 0.0, 1.0), 1.0))
	return ImageTexture.create_from_image(img)


## Gehweg: Kachelraster (16px) mit Faenge + per-Tile-Variation.
static func sidewalk_tile(size: int = 64) -> ImageTexture:
	var base: Color = Cfg.pal("sidewalk")
	var grout: Color = Cfg.pal("edge")
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var t := 16
	for y in range(size):
		for x in range(size):
			var tx := x / t
			var ty := y / t
			var on_grout := (x % t) == 0 or (y % t) == 0
			var v := _hash(tx, ty, 11) * 0.10
			var f := 0.94 + v
			var c := grout if on_grout else Color(
				clampf(base.r * f, 0.0, 1.0),
				clampf(base.g * f, 0.0, 1.0),
				clampf(base.b * f, 0.0, 1.0), 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Gras: Noise + dunklere Buerschthalme.
static func grass_tile(size: int = 64) -> ImageTexture:
	var base: Color = Cfg.pal("grass")
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var n := _hash(x, y, 5) * 0.14
			var f := 0.90 + n
			img.set_pixel(x, y, Color(
				clampf(base.r * f, 0.0, 1.0),
				clampf(base.g * f, 0.0, 1.0),
				clampf(base.b * f, 0.0, 1.0), 1.0))
	return ImageTexture.create_from_image(img)