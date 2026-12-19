# FEEL.md — Ziel-Fahrgefühl (T2.1.1)

> Zielwerte für `car.gd` (T2.1.2). Arcade-Physik, GTA-1-Gefühl: direkt,
> verzeihend, mit Drift-Fenster bei高 Speed. Alle Werte messbar über CARTEST
> und Fenster-Fahrtest.

## Ist-Zustand (Phase 2, aktuell)

| Parameter | Wert | Problem |
|---|---|---|
| ACCEL | 300 (linear) | Anfahren gleich schwach wie Top-End → träge, flach |
| MAX_SPEED | 500 | ok |
| FRICTION | 20 | Rollwiderstand ok |
| STEER_RATE | 15, linear mit speed/MAX | Lenkung wird bei Top-Speed nicht entschärft → zappelig; bei niedriger Speed zu träge |
| GRIP | 0.4 (konstant) | Seit-Slide bleibt konstant driffig, kein Grip-Feedback beim Lenken |

## Soll-Zielwerte

### 1. Beschleunigungskurve (stärker an, flacher oben)

Quadratic-fallende Kurve statt Linear:

| Speed-Anteil (v/MAX) | Ziel-Beschleunigung |
|---|---|
| 0 % (Stand) | **480 px/s²** (starker Launch) |
| 25 % | **390 px/s²** |
| 50 % | **300 px/s²** |
| 75 % | **210 px/s²** |
| 100 % | **120 px/s²** (Top-End flacht ab) |

Formel: `accel = ACCEL_LOW + (ACCEL_HIGH - ACCEL_LOW) * (1 - t)^2` mit
`ACCEL_LOW = 120`, `ACCEL_HIGH = 480`, `t = clamp(|speed|/MAX_SPEED, 0, 1)`.
Messziel: 0→250 px/s in **≤ 1,0 s** (aktuell ~0,9 s bei 300 linear → muss
früher erreichen, weil Launch stärker).

### 2. Lenk-Sensitivität über Speed

Lenkrate skaliert mit einer abfallenden Kurve: bei niedriger/mittlerer
Speed wendiger, bei Top-Speed entschärft:

| Speed | Ziel-Lenkrate (rad/s bei vollem Lenkeinschlag) |
|---|---|
| 0–20 % | **2.6** (wenig Wendigkeit im Stand, realistisch) |
| 50 % | **2.2** |
| 100 % | **1.3** (kein Zappeln im Top-End) |

Formel: `steer_rate = STEER_LOW + (STEER_HIGH - STEER_LOW) * t` mit
`STEER_HIGH = 2.6`, `STEER_LOW = 1.3`, `t = |speed|/MAX_SPEED`. Vorzeichen
bleibt `sign(speed)` (Rückwärts lenkt invertiert, wie im Ist-Zustand).

### 3. Grip & Drift-Schwelle

- **Grip-Steigerung beim Lenken:** Bei Lenkeinschlag (`|steer| > 0`) und
  Speed > 60 % MAX steigt die Grip-Halzierung von 0.6 auf **0.45**
  (strafferer Slide-Winkel in Kurven → „haftet").
- **Drift-Schwelle:** Seit-Komponente `|lat| > 140 px/s` ⇒ Drift-Zustand:
  Grip-Halzierung steigt auf **0.75** (Auto rutscht weiter, sichtbarer
  Slide-Winkel), bis `|lat| < 80 px/s` (Hysterese → kein Flackern).
- **Side-Rebind sanft:** Nach Drift wird die Seiten-Komponente nicht hart
  gekappt, sondern pro Tick um Faktor `0.85` abgebaut (smooth rebind statt
  Snap) — kein instant velocity-reset.

### 4. Rückwärts / Reversibilität

- Max Reverse-Speed: **200 px/s** (`MAX_REVERSE`, clamp unten).
- Übergang Vorwärts→Rückwärts: Bremseffekt `BRAKE = 600 px/s²` wenn
  Throttle dem current speed-Vorzeichen widerspricht (echtes Bremsgefühl,
  nicht sofort Reverse).
- Rückwärts-Lenkrate wie Soll-Kurve (Abschnitt 2), invertiert.

### 5. Handbrems-Verhalten

Kein eigener Key (Scope: keine neuen Features). Definition: **Throttle = -1
bei Vorwärts-Speed** ist Brake-then-Reverse (Abschnitt 4). Das ersetzt die
Handbremse funktional und bleibt CARTEST-kompatibel.

## CARTEST-Thresholds (müssen remain PASS)

- Nach 120 Frames throttle=1: `moved > 50 px`, `speed > 50` — mit Launch 480
  easily erreicht (~2 s ⇒ speed ≈ 480+).
- Nach 60 Frames steer=1: `|Δheading| > 0.02` — bei speed≈480 (t≈0.96) ist
  steer_rate≈1.35 ⇒ Δheading ≈ 1.35·(1/60)·0.96 ≈ 0.022 > 0.02 ✔ (eng, aber
  PASS; Drift-Grip greift zusätzlich).
- Kein Test darf durch die neuen Kurven FAILen; `QTA_CARTEST` bleibt Gate.

## Fenster-Fahrtest-Checkliste (T2.1.3)

1. Launch: 0→Tempo in < 1 s spürbar stark.
2. Top-Speed-Kurve: Lenken bei Max-Speed stabil, nicht zappelig.
3. Drift: schnelle Kehre bei > 60 % Speed ⇒ sichtbarer Slide, dann sauberes
   Rebind ohne Snap.
4. Brems-Reverse: S-Taste bei Fahrt bremst durch 0 in Reverse.
5. Screenshot bei Speed (QTA_DEBUG_SHOT nach Fahrmanöver) als Doku.