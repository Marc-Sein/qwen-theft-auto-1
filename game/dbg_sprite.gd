extends SceneTree
## Temp-Debug: speichert building/tree sprites als PNG zur Sichtkontrolle.
const Sprites := preload("res://scripts/sprites.gd")

func _init() -> void:
	Sprites.building_sprite(0).get_image().save_png("res://dbg_building.png")
	Sprites.tree_sprite().get_image().save_png("res://dbg_tree.png")
	quit()