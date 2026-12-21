extends SceneTree
## Temp-Debug: dumpt Szenenbaum nach erstem Tick mit Typ/Pos/Textur/Größen.
var _t := 0.0
var _done := false

func _init() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	root.add_child(scene.instantiate())

func _process(delta: float) -> bool:
	_t += delta
	if _t < 0.3 or _done:
		return false
	_done = true
	_dump(root, 0)
	quit()
	return true

func _dump(n: Node, d: int) -> void:
	if d > 4:
		return
	var info := " ".repeat(d) + n.name + " [" + n.get_class() + "]"
	if n is Sprite2D:
		var s: Sprite2D = n
		var t := "null"
		if s.texture != null:
			t = str(s.texture.get_width()) + "x" + str(s.texture.get_height())
		info += " tex=" + t + " scale=" + str(s.scale)
	if n is Node2D:
		info += " pos=" + str((n as Node2D).position)
	if n is ColorRect:
		var c: ColorRect = n
		info += " col=" + str(c.color) + " size=" + str(c.size)
	print(info)
	for ch in n.get_children():
		_dump(ch, d + 1)