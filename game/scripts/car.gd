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

const Sprites := preload("res://scripts/sprites.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Fx := preload("res://scripts/fx.gd")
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
var _skid_t := 0.0

var car_vis: Sprite2D
var _engine: AudioStreamPlayer2D
var hp := 100.0               # T3.6.3: Damage -> Brand -> Explosion.
var _burning := false
var _burn_t := 0.0

const BURN_TIME := 3.0


func damage(d: float) -> void:
	if _burning:
		return
	hp -= d
	if hp <= 0.0:
		_burning = true
		Fx.spawn_fire(get_tree().root, global_position, BURN_TIME)


func _explode() -> void:
	_burning = false
	Fx.spawn_explosion(get_tree().root, global_position)
	var parent := get_parent()
	if parent != null and parent.has_method("_on_car_explode"):
		parent._on_car_explode(self)
	queue_free()


func _ready() -> void:
	_setup()


## Vis+Engine lazily: set_script() auf einem Node im Tree triggert
## kein _ready -> Carjacking muss _setup() explizit ausloesen.
func _setup() -> void:
	if car_vis == null:
		car_vis = Sprite2D.new()
		car_vis.name = "CarVisual"
		car_vis.texture = Sprites.car_sprite()
		add_child(car_vis)
	# Motor-Ton: Pitch ∝ Speed (T2.4.2).
	_engine = AudioStreamPlayer2D.new()
	_engine.name = "Engine"
	_engine.stream = Sounds.engine_loop()
	# Keine Distanz-Dämpfung (Pixels sind riesige "Meter" für die
	# Default-Attenuation) — Peg muss im Raum ankommen.
	# max_distance verlangt > 0 (Godot-Setter lehnt 0 ab) → großes Limit.
	_engine.max_distance = 100000.0
	_engine.attenuation = 0.0
	_engine.volume_db = -8.0
	# Loop ist auf dieser Engine-Version unzuverlaessig → Restart bei Ende
	# garantiert Kontinuität.
	_engine.finished.connect(_engine_restart)
	add_child(_engine)
	_engine.playing = true


func _engine_restart() -> void:
	_engine.playing = true


func _physics_process(delta: float) -> void:
	if car_vis == null or _engine == null:
		_setup()
	# Brand countdown (delta-basiert, deterministisch fuer Tests).
	if _burning:
		_burn_t += delta
		if _burn_t >= BURN_TIME:
			_explode()
			return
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

	# Skid-Marks bei hartem Drift (T3.5.2): Decal am Heck, gedrosselt.
	if _drifting and lat_len > DRIFT_LAT * 1.2 and abs(speed) > 150.0:
		_skid_t -= delta
		if _skid_t <= 0.0:
			_skid_t = 0.09
			Fx.spawn_skid(get_tree().root,
				global_position - forward * 12.0, heading)
	else:
		_skid_t = 0.0

	car_vis.rotation = heading
	_engine.pitch_scale = 0.8 + minf(abs(speed) / MAX_SPEED, 1.0) * 1.4
	_engine.volume_db = -8.0 + minf(abs(speed) / MAX_SPEED, 1.0) * 8.0
	move_and_slide()