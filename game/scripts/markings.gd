extends Node2D
## Phase 2.3 — Straßen-Details: Mittelstreifen-Striche, Zebrastreifen an
## Kreuzungen, Gehweg-Ränder (ART.md-Palette). Reines _draw, keine Nodes.

const PITCH := 260.0
const ROAD_W := 60.0
const BLOCKS := 8
# Farben via Cfg.pal (Tag-Standard / Nacht-Variante, ART.md v2).
const Cfg := preload("res://scripts/config.gd")


func _draw() -> void:
	var dash_color := Cfg.pal("mark")
	var walk_color := Cfg.pal("cross")
	var edge_color := Cfg.pal("edge")
	var half := BLOCKS * PITCH / 2.0

	# Gehweg-Ränder.
	for k in range(-BLOCKS / 2, BLOCKS / 2):
		for j in range(-BLOCKS / 2, BLOCKS / 2):
			var center := Vector2((k + 0.5) * PITCH, (j + 0.5) * PITCH)
			var s := PITCH - ROAD_W
			draw_rect(Rect2(center - Vector2(s, s) / 2.0, Vector2(s, s)), edge_color, false, 1.0)

	# Mittelstreifen-Striche entlang jeder Straßenlinie (beide Achsen).
	for k in range(-BLOCKS / 2, BLOCKS / 2 + 1):
		var line := k * PITCH
		for x in range(int(-half), int(half), 48):
			draw_rect(Rect2(Vector2(float(x), line - 1.5), Vector2(24.0, 3.0)), dash_color)
			draw_rect(Rect2(Vector2(line - 1.5, float(x)), Vector2(3.0, 24.0)), dash_color)

	# Zebrastreifen an jeder Kreuzung.
	for k in range(-BLOCKS / 2, BLOCKS / 2 + 1):
		for j in range(-BLOCKS / 2, BLOCKS / 2 + 1):
			var c := Vector2(k * PITCH, j * PITCH)
			for t in range(4):
				var off := -22.0 + float(t) * 12.0
				draw_rect(Rect2(c + Vector2(off, -ROAD_W / 2.0 - 10.0), Vector2(7.0, 8.0)), walk_color)
				draw_rect(Rect2(c + Vector2(off, ROAD_W / 2.0 + 2.0), Vector2(7.0, 8.0)), walk_color)
				draw_rect(Rect2(c + Vector2(-ROAD_W / 2.0 - 10.0, off), Vector2(8.0, 7.0)), walk_color)
				draw_rect(Rect2(c + Vector2(ROAD_W / 2.0 + 2.0, off), Vector2(8.0, 7.0)), walk_color)