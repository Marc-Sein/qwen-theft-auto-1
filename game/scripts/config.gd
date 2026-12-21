class_name Config

# Spieler
const PLAYER_COLOR := Color("#44aa88")
const PLAYER_SIZE := Vector2(24, 24)
const PLAYER_SPEED := 45.0          # ~6 m/s Walk-Tempo (Original-Naehe).

# Camera-Lookahead
const CAM_LOOKAHEAD := 0.35
const CAM_LOOKAHEAD_MAX := 170.0
const CAM_LOOKAHEAD_SMOOTH := 4.0

# Test-Frames
const TEST_PHYSICS_FRAMES := 120
const TEST_STEER_FRAMES := 60

# Bullets/Kaempfen
const BULLET_SPEED_FRIENDLY := 800.0
const BULLET_SPEED_ENEMY := 400.0
const BULLET_LIFE := 2.0
const BULLET_HIT_POLICE_RADIUS := 20.0
const BULLET_HIT_PLAYER_RADIUS := 16.0
const POLICE_HIT_DAMAGE := 25.0
const PLAYER_HIT_DAMAGE := 5.0

# Score
const SCORE_PED_HIT := 10
const SCORE_POLICE_KILL := 50
const SCORE_OBJECTIVE := 25

# Health/Pickups
const HEALTH_MAX := 100.0
const HEALTH_PICKUP_AMOUNT := 25.0
const PICKUP_RADIUS := 20.0
const PICKUP_SIZE := Vector2(14, 14)
const PICKUP_COUNT := 6

# Wanted/Polizei
const WANTED_MAX := 5
const WANTED_NEAR_RANGE := 600.0
const WANTED_DECAY_TIME := 8.0
const BUST_RANGE := 26.0
const BUST_TIME := 1.0
const RAM_RANGE := 34.0
const RAM_COOLDOWN := 1.0
const POLICE_SPAWN_MIN_DIST := 400.0
const POLICE_SPAWN_MAX_DIST := 800.0

# Auto-Zugang
const CAR_ENTER_RANGE := 70.0

# Schritt 3 (PLAN3 D7/D8): Massstab & Kamera-Fundament
const PX_PER_M := 7.5                 # 1 m = 7.5 px (Welt-Skalierung)
const VIEW_WIDTH_M := 40.0            # Ziel-Sichtbreite Meter (Original-Fuehlgang)
const CAR_SIZE := Vector2(33.0, 15.0) # 4.4 x 2 m
const PED_SIZE := Vector2(13.0, 13.0) # ~1.7 m
const NIGHT_MODE := false             # Tag-Standard (D7); true = Nacht-Variante
const DAY_TINT := Color("#fff6e5")    # warmer Tages-Tint (CanvasModulate)
const NIGHT_TINT := Color("#9aa4c0")  # Nacht-Tint (ART.md-D2)

# ART.md v2 (D7): Tag-Standard-Palette + Nacht-Variante. Alle
# Stadt-/Sprite-Farben laufen durch pal(); Entities bleiben identisch.
const PAL_DAY := {
	"asphalt": "#7a7f92", "sidewalk": "#c9c3a4", "mark": "#e6c353",
	"cross": "#efead8", "edge": "#8d8768",
	"bld_a": "#9aa8b8", "bld_b": "#8b9aac", "bld_c": "#a8b4c2",
	"win_dark": "#2c3a4a", "win_lit": "#ffd23f", "win_cold": "#35e0e0",
	"roof": "#6c7a8c", "grass": "#6aa04c", "ground": "#6b6552",
}
const PAL_NIGHT := {
	"asphalt": "#1a2030", "sidewalk": "#2a3040", "mark": "#c8b060",
	"cross": "#d8d8c8", "edge": "#3a4456",
	"bld_a": "#232c3d", "bld_b": "#263042", "bld_c": "#1f2736",
	"win_dark": "#141a26", "win_lit": "#ffd23f", "win_cold": "#35e0e0",
	"roof": "#313d52", "grass": "#2f5a3a", "ground": "#26221a",
}

static func pal(key: String) -> Color:
	var src: Dictionary = PAL_NIGHT if NIGHT_MODE else PAL_DAY
	return Color(String(src[key]))
