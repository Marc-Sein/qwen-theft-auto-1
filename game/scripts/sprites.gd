extends RefCounted
## Phase 2.3 — Prozedurale Sprites (ART.md-Palette). Rein funktional:
## statische Funktionen, liefern ImageTexture. Keine Scene-Abhaengigkeit.
## Fix-Runde 1 nach qwen2.5-Draft: Color8 statt Color(0x..), Outline
## zuletzt gezeichnet, deterministische lit-Fenster, korrekte Glow-Alpha.


## Direct-Preload statt class_name: class_name-Register ist bei
## preload-Ketten (car.gd -> sprites.gd) nicht rechtzeitig da.
const Cfg := preload("res://scripts/config.gd")


static func _c(hex: int) -> Color:
	return Color8((hex >> 16) & 0xff, (hex >> 8) & 0xff, hex & 0xff)


static func _rect(img: Image, x0: int, y0: int, w: int, h: int, color: Color) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			img.set_pixel(x, y, color)


static func _outline(img: Image, x0: int, y0: int, w: int, h: int, color: Color) -> void:
	for y in range(y0, y0 + h):
		img.set_pixel(x0, y, color)
		img.set_pixel(x0 + w - 1, y, color)
	for x in range(x0, x0 + w):
		img.set_pixel(x, y0, color)
		img.set_pixel(x, y0 + h - 1, color)


static func player_sprite() -> ImageTexture:
	# Schritt 3 (T3.4): On-Foot-Sprite wie im Original: Schultern/
	# Torso + Kopf (Draft) + Arme, Draufsicht, 24x24.
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	var shirt: Color = _c(0x2266cc)
	var skin: Color = _c(0xe8c090)
	var dark: Color = _c(0x0d1a16)
	_rect(img, 6, 8, 12, 12, shirt)          # Torso/Schultern.
	_rect(img, 8, 6, 8, 8, skin)             # Kopf ( Draufsicht ).
	_rect(img, 4, 9, 3, 8, skin)             # linker Arm.
	_rect(img, 17, 9, 3, 8, skin)            # rechter Arm.
	_rect(img, 8, 18, 8, 4, _c(0x223044))    # Hose/Beine.
	_outline(img, 0, 0, 24, 24, dark)
	return ImageTexture.create_from_image(img)


static func car_sprite() -> ImageTexture:
	# Schritt 3 (T3.4): Draufsicht-Auto wie im Original: Karosserie,
	# Windschutz (hell), Dach, Schlussleuchten, Scheinwerfer.
	var img := Image.create(48, 24, false, Image.FORMAT_RGBA8)
	var body: Color = _c(0xcc2233)
	var body_dark: Color = _c(0x8a1622)
	var glass: Color = _c(0x9fd8e8)
	_rect(img, 0, 0, 48, 24, body)
	_rect(img, 0, 16, 48, 8, body_dark)      # Seitenschatten.
	_rect(img, 30, 5, 10, 14, glass)         # Windschutzscheibe.
	_rect(img, 12, 6, 16, 12, body_dark)     # Dach/Motorhaube-Kanten.
	_rect(img, 18, 9, 6, 6, _c(0xe8c090))    # Fahrer-Kopf (Draufsicht).
	_rect(img, 18, 14, 6, 2, _c(0x223044))   # Fahrer-Schultern.
	_rect(img, 44, 3, 3, 4, _c(0xffe9a0))    # Scheinwerfer front.
	_rect(img, 44, 17, 3, 4, _c(0xffe9a0))
	_rect(img, 1, 3, 3, 4, _c(0xff6644))     # Schlussleuchten.
	_rect(img, 1, 17, 3, 4, _c(0xff6644))
	_outline(img, 0, 0, 48, 24, _c(0x200a0a))
	return ImageTexture.create_from_image(img)


static func traffic_sprite(variant: int = 0) -> ImageTexture:
	# Schritt 3 (T3.4): Traffic in Original-Listen-Farben (rot/blau/
	# gruen/gelb), gleiche Draufsicht-Detailstruktur wie car_sprite.
	var img := Image.create(40, 20, false, Image.FORMAT_RGBA8)
	var bodies := [
		_c(0xcc4444), _c(0x2266cc), _c(0x33aa55), _c(0xccaa22),
	]
	var body: Color = bodies[variant % 4]
	var dark: Color = body.darkened(0.35)
	var glass: Color = _c(0x9fd8e8)
	_rect(img, 1, 1, 38, 18, body)
	_rect(img, 1, 13, 38, 6, dark)
	_rect(img, 25, 4, 8, 12, glass)
	_rect(img, 10, 5, 12, 10, dark)
	_rect(img, 14, 7, 5, 5, _c(0xe8c090))    # Fahrer-Kopf.
	_outline(img, 0, 0, 40, 20, _c(0x1a1030))
	return ImageTexture.create_from_image(img)


static func police_sprite() -> ImageTexture:
	var img := Image.create(44, 22, false, Image.FORMAT_RGBA8)
	_rect(img, 1, 1, 42, 20, _c(0x2244cc))
	# Weisser Streifen quer + Windschutz, Outline zuletzt.
	_rect(img, 1, 8, 42, 5, _c(0xdde4ff))
	_rect(img, 28, 4, 10, 14, _c(0x16255c))
	_outline(img, 0, 0, 44, 22, _c(0x0a1030))
	return ImageTexture.create_from_image(img)


static func police_siren_sprite() -> ImageTexture:
	var img := Image.create(12, 8, false, Image.FORMAT_RGBA8)
	_rect(img, 0, 0, 6, 8, _c(0xff2244))
	_rect(img, 6, 0, 6, 8, _c(0x2244ff))
	return ImageTexture.create_from_image(img)


static func ped_sprite(variant: int = 0, frame: int = 0) -> ImageTexture:
	# Schritt 3 (T3.4/T3.4.3): Ped-Draufsicht: Kopf + Shirt,
	# varyierende Shirt-Farbe; frame=1 wackelt (Bob) fuer Walk-Anim.
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var shirts := [
		_c(0xddcc55), _c(0xcc5533), _c(0x44aa88), _c(0x8866cc),
	]
	var shirt: Color = shirts[variant % 4]
	var bob := -1 if frame % 2 == 1 else 0
	_rect(img, 1, 3 + bob, 6, 5, shirt)       # Schultern/Torso.
	_rect(img, 2, 1 + bob, 4, 4, _c(0xe8c090))  # Kopf.
	_rect(img, 2, 6, 4, 2, _c(0x223044))      # Hose (steht still).
	_outline(img, 0, 0, 8, 8, _c(0x2a2410))
	return ImageTexture.create_from_image(img)


static func building_sprite(variant: int) -> ImageTexture:
	var img := Image.create(200, 200, false, Image.FORMAT_RGBA8)
	var base: Color = Cfg.pal(["bld_a", "bld_b", "bld_c"][variant % 3])
	_rect(img, 0, 0, 200, 200, base)
	# Farbband (Akzentstreifen) unten wie im Original.
	_rect(img, 0, 178, 200, 8, Cfg.pal("roof"))
	# Fenster-Raster 4x4 mit hellem Rahmen + dunklem Glas (hoher
	# Kontrast, damit Fassaden auch bei Zoom lesbar sind).
	var frame: Color = base.lightened(0.25)
	for y in range(4):
		for x in range(4):
			var fx := 16 + x * 46
			var fy := 16 + y * 40
			_rect(img, fx - 2, fy - 2, 40, 34, frame)
			var lit := (x * 3 + y * 7 + variant * 2) % 5 == 0
			var wc: Color = Cfg.pal("win_lit") if lit else Cfg.pal("win_dark")
			_rect(img, fx, fy, 36, 30, wc)
			if (x + y + variant) % 4 == 3:
				_rect(img, fx + 10, fy + 30, 16, 6, Cfg.pal("roof"))
	# Dachkante oben.
	_rect(img, 0, 0, 200, 4, Cfg.pal("roof"))
	_outline(img, 0, 0, 200, 200, _c(0x10141c))
	return ImageTexture.create_from_image(img)


static func pickup_sprite(kind: String) -> ImageTexture:
	var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	if kind == "health":
		_rect(img, 0, 0, 14, 14, _c(0x44cc66))
		_rect(img, 5, 2, 4, 10, _c(0x0d2416))  # Kreuz vertikal.
		_rect(img, 2, 5, 10, 4, _c(0x0d2416))  # Kreuz horizontal.
		_outline(img, 0, 0, 14, 14, _c(0x0d2416))
	else:
		_rect(img, 0, 0, 14, 14, _c(0xffd23f))
		_rect(img, 3, 4, 8, 2, _c(0x3a2c00))
		_rect(img, 3, 8, 8, 2, _c(0x3a2c00))
		_outline(img, 0, 0, 14, 14, _c(0x3a2c00))
	return ImageTexture.create_from_image(img)


static func bullet_sprite() -> ImageTexture:
	var img := Image.create(6, 6, false, Image.FORMAT_RGBA8)
	_rect(img, 0, 0, 6, 6, _c(0xaaffaa))
	_rect(img, 1, 1, 4, 4, _c(0x55cc77))
	_outline(img, 0, 0, 6, 6, _c(0x16321c))
	return ImageTexture.create_from_image(img)


static func objective_sprite() -> ImageTexture:
	# Raute (Ziel-Marker), gelb, dunkle Outline — 28x28.
	var img := Image.create(28, 28, false, Image.FORMAT_RGBA8)
	for y in range(28):
		for x in range(28):
			var d := absi(x - 14) + absi(y - 14)
			if d <= 11:
				img.set_pixel(x, y, _c(0xffdd44))
			elif d <= 12:
				img.set_pixel(x, y, _c(0x8a6a10))
	return ImageTexture.create_from_image(img)


static func tree_sprite() -> ImageTexture:
	# Schritt 3: Baum fuer Parks (Kronen-Kreis + Stamm + Highlight).
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	_rect(img, 21, 34, 6, 12, _c(0x6a4a2a))  # Stamm.
	var center := Vector2(24, 22)
	for y in range(48):
		for x in range(48):
			var d := (Vector2(x, y) - center).length()
			if d <= 18.0:
				img.set_pixel(x, y, _c(0x3f8a3a))
			elif d <= 20.0:
				img.set_pixel(x, y, _c(0x2a5a26))
	_rect(img, 15, 12, 7, 5, _c(0x5aa04c))  # Licht-Kante.
	return ImageTexture.create_from_image(img)


static func lamp_glow_sprite() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var center := Vector2(32, 32)
	for y in range(64):
		for x in range(64):
			var dist := (center - Vector2(x, y)).length()
			var alpha := clampf(1.0 - dist / 32.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.70, 0.28, alpha * alpha))
	return ImageTexture.create_from_image(img)