extends SceneTree
const Tex := preload("res://scripts/textures.gd")
var _f := 0
func _process(_d: float) -> bool:
	_f += 1
	if _f == 2:
		Tex.asphalt_tile(64).get_image().save_png("res://dbg_asphalt.png")
		Tex.sidewalk_tile(64).get_image().save_png("res://dbg_sidewalk.png")
		Tex.grass_tile(64).get_image().save_png("res://dbg_grass.png")
		print("TILES saved")
		return true
	return false
