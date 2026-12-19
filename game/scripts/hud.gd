extends Node
## Phase 2.2 — HUD-Modul: Debug-Label, Game-Over-Overlay, FxLayer (Flash),
## FPS-Zaehler. Reiner Umbau aus main.gd — kein Verhaltenswechsel.

var game: Node2D
var debug_label: Label
var game_over_label: Label
var flash: ColorRect

var _fps_time := 0.0
var _fps_frames := 0


func setup(g: Node2D) -> void:
	game = g
	_build()


func _build() -> void:
	debug_label = Label.new()
	debug_label.name = "DebugLabel"
	debug_label.position = Vector2(8, 8)
	game.add_child(debug_label)

	var fx := CanvasLayer.new()
	fx.name = "FxLayer"
	game.add_child(fx)

	flash = ColorRect.new()
	flash.name = "Flash"
	flash.color = Color("#ff2222")
	flash.modulate.a = 0.0
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(flash)

	game_over_label = Label.new()
	game_over_label.name = "GameOverLabel"
	game_over_label.text = "GAME OVER — R = Neustart"
	game_over_label.visible = false
	game_over_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game_over_label.add_theme_font_size_override("font_size", 48)
	fx.add_child(game_over_label)


## Pro Frame: FPS-Label aktualisieren + Flash abbauen.
func tick(delta: float) -> void:
	_fps_time += delta
	_fps_frames += 1
	if _fps_time >= 1.0:
		var stars := ""
		for i in range(game.wanted):
			stars += "★"
		debug_label.text = "FPS: %d  WANTED: %s  HP: %d  SCORE: %d%s" % [
			_fps_frames, stars, int(game.health), game.score,
			"  ARMED" if game.weapon > 0 else ""
		]
		_fps_time = 0.0
		_fps_frames = 0
	if flash.modulate.a > 0.0:
		flash.modulate.a = max(0.0, flash.modulate.a - delta * 1.5)


func show_game_over() -> void:
	game_over_label.visible = true


func do_flash(alpha: float) -> void:
	flash.modulate.a = alpha