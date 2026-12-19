extends CharacterBody2D
## Phase 2 — Auto: Arcade-Physik (Grip/Drift-Gefühl), von main.gd per
## throttle/steer gesteuert. heading in Radianten.

const ACCEL := 300.0
const MAX_SPEED := 500.0
const FRICTION := 20.0
const STEER_RATE := 15.0
const GRIP := 0.4

var throttle := 0.0
var steer := 0.0
var speed := 0.0
var heading := 0.0

var car_vis: ColorRect


func _ready() -> void:
	car_vis = ColorRect.new()
	car_vis.name = "CarVisual"
	car_vis.size = Vector2(48, 24)
	car_vis.position = -car_vis.size / 2.0
	car_vis.color = Color("#cc4444")
	add_child(car_vis)


func _physics_process(delta: float) -> void:
	# Throttle / Reibung.
	if throttle != 0.0:
		speed += throttle * ACCEL * delta
	else:
		speed = move_toward(speed, 0.0, FRICTION * delta)
	speed = clamp(speed, -MAX_SPEED, MAX_SPEED)

	# Lenken nur bei Bewegung, skaliert mit Geschwindigkeit.
	if abs(speed) > 10.0:
		heading += steer * STEER_RATE * delta * sign(speed) * min(abs(speed) / MAX_SPEED, 1.0)

	# Velocity: Vorwärts-Anteil aus `speed`, Seiten-Anteil mit Grip gedämpft (Drift/Grip).
	var forward := Vector2.RIGHT.rotated(heading)
	var lat := velocity - forward * forward.dot(velocity)
	lat *= 1.0 - GRIP
	velocity = forward * speed + lat

	car_vis.rotation = heading
	move_and_slide()