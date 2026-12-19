extends CharacterBody2D
## Phase 2 — Auto: Arcade-Physik (Grip/Drift-Gefühl), von main.gd per
## throttle/steer gesteuert. heading in Radianten.
## Step 2 (T2.1.2): Kurven-basierte Beschleunigung, Speed-abhaengige
## Lenkrate, Grip-Steigerung beim Lenken, Drift mit Hysterese + sanftem
## Side-Rebind, Brake-then-Reverse (siehe FEEL.md).

const ACCEL := 120.0            # Basis-Beschleunigung bei Top-Speed.
const ACCEL_TOP := 480.0        # Beschleunigung im Stand (starker Launch).
const MAX_SPEED := 500.0
const MAX_REVERSE := 200.0      # Ruewaertslimit.
const FRICTION := 20.0
const STEER_HIGH := 2.6         # Lenkrate bei niedriger Speed (wendig).
const STEER_LOW := 1.3          # Lenkrate bei Top-Speed (entschaerft).
const BRAKE := 600.0            # Bremsung bei Gegengeraden-Eingang.
const DRIFT_LAT := 140.0        # Drift-Schwelle (Seit-Komponente).
const DRIFT_EXIT := 80.0        # Hysterese: Drift-Ende.

var throttle := 0.0
var steer := 0.0
var speed := 0.0
var heading := 0.0
var _drifting := false

var car_vis: ColorRect


func _ready() -> void:
	car_vis = ColorRect.new()
	car_vis.name = "CarVisual"
	car_vis.size = Vector2(48, 24)
	car_vis.position = -car_vis.size / 2.0
	car_vis.color = Color("#cc4444")
	add_child(car_vis)


func _physics_process(delta: float) -> void:
	var t := clampf(abs(speed) / MAX_SPEED, 0.0, 1.0)

	# Beschleunigung: quadratfellende Kurve (stark an, flach oben);
	# Bremse (600) bei Gegengerade-Input, danach Reverse bis -MAX_REVERSE.
	if throttle != 0.0:
		var accel := BRAKE if throttle * speed < 0.0 \
			else ACCEL + (ACCEL_TOP - ACCEL) * (1.0 - t) * (1.0 - t)
		speed += accel * throttle * delta
	else:
		speed = move_toward(speed, 0.0, FRICTION * delta)
	speed = clampf(speed, -MAX_REVERSE, MAX_SPEED)

	# Lenken nur bei Bewegung; Rate faellt linear mit Speed (wendig unten,
	# stabil oben). Vorzeichen sign(speed): Ruewaertssignatur invertiert.
	if abs(speed) > 10.0:
		var steer_rate := STEER_HIGH + (STEER_LOW - STEER_HIGH) * t
		heading += steer * steer_rate * delta * sign(speed)

	# Velocity: Vorwaerts-Anteil aus `speed`, Seiten-Anteil gedaempft.
	# Grip-Steigerung beim Lenken bei hoher Speed; Drift mit Hysterese;
	# sanfter Side-Rebind (kein Snap).
	var forward := Vector2.RIGHT.rotated(heading)
	var lat := velocity - forward * forward.dot(velocity)
	var hold := 0.6
	var lat_len := lat.length()
	if abs(steer) > 0.0 and abs(speed) > 0.6 * MAX_SPEED:
		hold = 0.45
	if _drifting:
		hold = 0.75
		if lat_len < DRIFT_EXIT:
			_drifting = false
			lat *= 0.85
	elif lat_len > DRIFT_LAT:
		_drifting = true
	lat *= hold
	velocity = forward * speed + lat

	car_vis.rotation = heading
	move_and_slide()