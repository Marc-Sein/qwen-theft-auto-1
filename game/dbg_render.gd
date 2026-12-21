extends SceneTree
## Isolierter Render-Test (T3.3 Debug): A) Sprite2D-Fassade bei
## festem Zoom, B) ganze City bei festem Zoom ohne game.gd/
## CanvasModulate. Screenshot jeweils -> klaert ob Flat-Rendering
## an der City oder am Modulate/Game liegt.

const Sprites := preload("res://scripts/sprites.gd")
const CityS := preload("res://scripts/city.gd")

var _frames := 0
var _mode := ""


func _init() -> void:
	_mode = OS.get_environment("QTA_RENDER")


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 6 and _mode == "city":
		for c in root.get_children():
			if c.has_method("_build_blocks"):
				for ch in c.get_children():
					if ch is Polygon2D or ch.get_class() == "Node2D":
						ch.visible = false
	if _frames == 3:
		if _mode == "city":
			var city: Node2D = CityS.new()
			root.add_child(city)
			var cam := Camera2D.new()
			cam.position = Vector2(0.0, 0.0)
			cam.zoom = Vector2(1280.0 / 165.0, 1280.0 / 165.0)
			root.add_child(cam)
		else:
			var n := Node2D.new()
			var cam := Camera2D.new()
			cam.zoom = Vector2(4.0, 4.0)
			var s := Sprite2D.new()
			s.texture = Sprites.building_sprite(0)
			n.add_child(s)
			n.add_child(cam)
			root.add_child(n)
	if _frames == 10:
		if _mode == "city":
			for c in root.get_children():
				if c.has_method("_build_blocks") or c.get_class() == "Node2D":
					for ch in c.get_children():
						if ch is StaticBody2D:
							var sp: Vector2 = c.get_canvas_transform() \
								* ch.global_position
							print("BLD world=", ch.global_position,
								" screen=", sp)
							for gc in ch.get_children():
								if gc is Sprite2D:
									var s2: Sprite2D = gc
									print("  tex=", s2.texture.get_size(),
										" scale=", s2.scale,
										" vis=", s2.visible,
										" mod=", s2.modulate,
										" z=", s2.z_index)
							break
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("res://dbg_render.png")
		print("DBG_RENDER saved mode=", _mode)
		return true
	return false