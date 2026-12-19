# PLAN 2 — Schritt 2: Von spielfähig zu gut

> Phase 0–8 sind DONE — das Spiel ist spielbar (Action-Kern komplett).
> **Schritt 2 = Qualitätsschritt.** Keine neuen Gameplay-Features (keine Jobs, kein
> Radio). Es geht um die vier offenen Punkte aus dem Schritt-1-Review:
>
> 1. **Gamefeel** — Fahren muss sich gut anfühlen (Iterationssache, im Plan offen).
> 2. **Grafik** — aktuell nur ColorRect-Boxen; Ziel: „grafisch nicht nach Müll"
>    (Stil, Palette, prozedurale Sprites, Beleuchtung/Nacht-Stimmung).
> 3. **Struktur** — `main.gd` ist ein ~18-KB-Monolith; Aufteilen in Module.
> 4. **Housekeeping** — `game/user/config/input.txt` ist eingecheckt (gehört in
>    `.gitignore`); offene Design-Entscheidungen (Stadtgröße, Art-Stil) festhalten.

---

## 0. Akteurs-Modell (FINAL für Schritt 2)

| Rolle | Wer | Macht |
|---|---|---|
| **Hauptakteur** | **Qwen4** | Task-Specs schreiben, Review, **Integration & Refactors selbst**, Verifikation (Headless-Tests, Fenster-Start, Screenshots), Plan & Constraints halten, Commits. |
| **Helfer** | **qwen2.5-coder:7b (Ollama)** | **Kleine, isolierte Einzeltask-Specs im Single-Shot-Modus**: genau EINE Datei, kompletter Dateiinhalt als Codeblock, keine Tool-Calls (bekanntes Limit: Tool-Calls kommen als Plaintext). Qwen4 legt die Datei an und verifiziert. |

**Regeln (aus Phase-0–8-Erfahrung):**
- Ein Task pro Iteration, kleiner Scope, immer verifizieren bevor der nächste startet.
- qwen2.5-Drafts haben Bugs → **1–2 Fix-Runden einplanen** (Erfahrung Phase 3/4).
- Nach JEDER Phase: Voll-Regression (alle 7 QTA-Modi) + Fenster-Screenshot.
- Vor jedem Push: Secret-Check (`.gitignore` auf Keys prüfen, `git diff` grepen).
- qwen2.5-Tasks müssen **selbstcontained & single-file** sein — keine Tasks, die
  mehrere Dateien oder Interface-Änderungen an main.gd brauchen.

**Verifikations-Protokoll (für alle Tasks):**
- Headless: `tools/godot/.../Godot_v4.8-stable_mono_win64.exe --headless --path game --quit-after N`
  mit je Env-Var (`QTA_TEST`, `QTA_CARTEST`, `QTA_TRAFFICTEST`, `QTA_WANTEDTEST`,
  `QTA_SHOOTTEST`, `QTA_SCORTEST`) → erwartete PASS-Zeile, Exit 0.
- Fenster-Start + F12-Debug-Screenshot → PNG lesen (visuelle Änderungen).
- `QTA_SPRITEST` / `QTA_SOUNDTEST`: neue Test-Modi für Schritt 2 (siehe unten).

---

## 1. Phase 2.0 — Housekeeping & Baseline *(1 Iteration, nur Qwen4)*

| ID | Task | Actor | Definition of Done |
|---|---|---|---|
| T2.0.1 | `game/.gitignore`: `user/` ergänzen; `game/user/config/input.txt` aus Tracking nehmen (`git rm --cached`). | Qwen4 | `git status` zeigt nur die .gitignore-Änderung; input.txt untracked. |
| T2.0.2 | **Grüne Baseline**: alle 7 QTA-Modi headless laufen lassen, Ergebnisse + FPS notieren. | Qwen4 | 7/7 PASS protokolliert; FPS-Baseline (aktuell ~61) notiert. |
| T2.0.3 | **Entscheidungen festhalten** (in dieses Dokument oder `DECISIONS.md`): Stadtgröße bleibt **8×8 Blöcke** (Welt ±1070 px — für Schritt 2 größer = nur AI-Fleiß ohne Mehrwert); Art-Stil-Entscheidung als Vorlage für Phase 2.3. | Qwen4 | Entscheidungen schriftlich, mit Begründung. |

---

## 2. Phase 2.1 — Gamefeel: Fahren *(2–3 Iterationen)*

Kern-Gamefeel = Fahren. Aktuell: `car.gd` mit ACCEL=300, MAX_SPEED=500,
FRICTION=20, STEER_RATE=15, GRIP=0.4. Ziel: definiertes Fahrgefühl, nicht Zufall.

| ID | Task | Actor | Definition of Done |
|---|---|---|---|
| T2.1.1 | **FEEL.md schreiben**: Zielwerte — Beschleunigungskurve (Anfahr stärker, Top-End flacher), Lenk-Sensitivität über Speed, Drift-Schwelle, Rückwärts/Reversibilität, Handbrems-Verhalten. Konkrete Zahlen als Targets. | Qwen4 | FEEL.md mit Zieltabelle existiert. |
| T2.1.2 | **car.gd anpassen** an FEEL.md: Kurven statt Linear-Throttle, Grip-Steigerung beim Lenken, sanfter Side-Rebind. | **qwen2.5 (Single-Shot, car.gd komplett)** | Parse sauber, `QTA_CARTEST` PASS. |
| T2.1.3 | Review + Headless-CARTEST + Fenster-Fahrtest (Screenshot bei Speed). Bei FAIL/Gefühls-Problem: T2.1.2 wiederholen (max. 2 Runden). | Qwen4 | CARTEST PASS + Fahrtest-Doku. |
| T2.1.4 | **Camera-Lookahead**: Kamera führt in Fahrtrichtung (Velocity-basiert), sanfted Interpolation. | Qwen4 (main.gd) | Fenster-Screenshot zeigt Lookahead; Regression 7/7 grün. |

---

## 3. Phase 2.2 — Refactor: main.gd zerlegen *(2 Iterationen)*

`main.gd` (~18 KB, ~600 Zeilen) enthält: Stadt-Setup, Player, Camera/FPS, Auto-Wechsel,
Wanted-System, Bullets, Pickups, Objectives, Score, Game-Over, alle Test-Modi.
**Reiner Umbau, keine Verhaltensänderung** — Regression ist das Sicherheitsnetz.

Ziel-Struktur:
```
game/scripts/
  config.gd      ← alle Tunable-Konstanten (Speeds, Farben, Ranges)
  game.gd        ← Orchestration (_ready, Input-Routing, Test-Modi-Dispatch)
  wanted.gd      ← Wanted/Bust/Decay/Polizei-Spawn-Logik
  combat.gd      ← Bullets, Pickups, Schießen, Objectives, Score, Game-Over
  hud.gd         ← Debug-Label, Game-Over-Overlay, FxLayer (Flash)
```

| ID | Task | Actor | Definition of Done |
|---|---|---|---|
| T2.2.1 | **config.gd erzeugen**: alle Konstanten aus main.gd extrahieren (Spieler-Speed, Wanted-Range, Bullet-Speed, Pickup-Werte, Score-Werte …). | **qwen2.5 (Single-Shot, config.gd)** | Parse sauber, keine Logik nur Konstanten. |
| T2.2.2 | Module bauen (game/wanted/combat/hud), main.gd → game.gd umbenennen, Test-Modi-Dispatch bleibt identisch. | Qwen4 | **7/7 Regression PASS = Beweis: Verhalten unverändert.** |
| T2.2.3 | main.tscn anpassen (Main-Skript-Referenz), alten main.gd löschen, Commit pro Modul (Revert-Punkte). | Qwen4 | Fenster-Start läuft, Screenshot identisch zum Baseline-Shot. |

---

## 4. Phase 2.3 — Grafik: von Boxen zu Stil *(3–4 Iterationen)*

Art-Direction (Vorlage aus T2.0.3): **flache Vektor-Optik, Nacht-Stimmung**, feste
Palette, konsistente Outlines. Sprites prozedural via Godot-Image-API (keine
Asset-Downloads).

| ID | Task | Actor | Definition of Done |
|---|---|---|---|
| T2.3.1 | **ART.md**: feste Farbpalette (Nacht: tiefe Blau-Asphalte, warme Straßenlaternen, Neon-Akzente), Sprite-Liste (Spieler, Auto, Traffic, Polizei, Fußgänger, Gebäude-Varianten, Pickups), Stil-Regeln. | Qwen4 | ART.md existiert; Palette als Farbliste in ART.md. |
| T2.3.2 | **sprites.gd**: prozedurale Sprite-Funktionen via Image-API — je 1 Funktion pro Sprite-Typ, gibt `ImageTexture` zurück. Rein funktional, keine Scene-Abhängigkeit. | **qwen2.5 (Single-Shot, sprites.gd)** | Parse sauber; neuer Test-Modus `QTA_SPRITEST=1`: jede Funktion liefert nicht-leere Textur mit erwarteter Größe. |
| T2.3.3 | Sprites integrieren: car.gd, traffic.gd, police.gd, pedestrian.gd, city.gd + Player/Bullet/Pickup-Visuals in main.gd-Modolen. ColorRects → SpriteTextur. | Qwen4 | Regression 7/7 PASS; Screenshot: keine nackten Boxen mehr. |
| T2.3.4 | **Beleuchtung & Stimmung**: `CanvasModulate` (Nacht-Tint), `PointLight2D` für Straßenlaternen — **Light-Pool begrenzt** (nur Laternen im Kamerabereich, max. ~12 aktiv), Fenster-Lichter an Gebäuden. | Qwen4 | Screenshot mit Atmosphäre; FPS ≥ 55 (Light-Cap greift). |
| T2.3.5 | Stadt-Details: Mittelstreifen-Striche, Zebrastreifen an Kreuzungen, Gehweg-Rand, Gebäudedächer mit leichter Textur-Variation. | Qwen4 | Screenshot: erkennbare, varyierte Stadt; Regression grün. |

---

## 5. Phase 2.4 — Sound *(optional, 2 Iterationen)*

| ID | Task | Actor | Definition of Done |
|---|---|---|---|
| T2.4.1 | **sounds.gd**: prozedurale Sound-Generierung via PCM/`AudioStreamWAV` — Motor-Ton (Sägezahn-Rauschen), Schuss (Knall), Sirene (Zwei-Ton-Sweep), Treffer (Thud). Rein funktional. | **qwen2.5 (Single-Shot, sounds.gd)** | Parse sauber; neuer Test-Modus `QTA_SOUNDTEST=1`: jeder Generator liefert nicht-leeren Stream. |
| T2.4.2 | Integration: `AudioStreamPlayer2D` am Auto mit `pitch_scale` ∝ Speed; Schuss-Sound bei `_player_shoot`; Siren-Loop wenn wanted ≥ 1; Treffer-Sound bei Bust/Hit. | Qwen4 | Fenster-Test (Ton abhören/peg-Check); Regression 7/7 grün. |

Radio: bleibt bewusst draußen (nur falls später gewünscht).

---

## 6. Reihenfolge & Abhängigkeiten

```
2.0 Housekeeping  →  2.1 Gamefeel (car.gd, main.gd-Camera)
                  →  2.2 Refactor   (bevor Grafik: Tasks landen in kleinen Modulen)
                  →  2.3 Grafik     (sprites.gd von qwen2.5, Integration Qwen4)
                  →  2.4 Sound      (sounds.gd von qwen2.5, Integration Qwen4)
```

- 2.1 ist unabhängig von 2.2 (car.gd vs. main.gd) — aber sequenziell, damit
  Refactor auf dem aktuellen Stand läuft.
- **2.2 VOR 2.3**, weil Grafik-Integration dann in kleine Module greift statt
  in den Monolithen.
- 2.4 zuletzt (braucht stabile Visuals + Module).

---

## 7. Risiken & Gegenmaßnahmen

| Risiko | Gegenmaßnahme |
|---|---|
| qwen2.5-Drafts fehlerhaft (Erfahrung: Phase 3/4) | Budget: 1–2 Fix-Runden pro Task; Qwen4 reviewt immer; Task-Spec mit explizitem DoD. |
| Refactor bricht Verhalten | Reiner Umbau; 7/7 Regression als Gate; Commit pro Modul = Revert-Punkt. |
| Beleuchtung killt FPS | Light-Pool cap (~12 aktiv, Distanz-Culling); FPS-Counter im HUD als Check. |
| Gamefeel wird nicht „gut" | FEEL.md-Zielwerte messbar machen (CARTEST-Thresholds), User-Fahrtest als Finale Gate. |
| Scope-Creep | Schritt 2 = Qualität ONLY. Neue Features erst nach Abnahme. |

---

## 8. Gesamtdone für Schritt 2

- [ ] Auto fährt sich nach FEEL.md (alle Targets erreicht, CARTEST grün, User-Fahrtest ok).
- [ ] Camera-Lookahead aktiv.
- [ ] main.gd zerlegt in config/game/wanted/combat/hud — 7/7 Regression grün, Baseline-Screenshot identisch.
- [ ] Stadt in Art-Stil: prozedurale Sprites, keine nackten Boxen, Nacht-Beleuchtung, FPS ≥ 55.
- [ ] Sound: Motor/Gun/Sirene aktiv (SOUNDTEST grün).
- [ ] Repo sauber: `.gitignore` ohne `user/`-Mist, input.txt untracked.
- [ ] Alle Commits konventionell; Secret-Check vor Push bestanden.

**Aufwand-Schätzung:** ~12–15 Iterationen (2.0: 1, 2.1: 2–3, 2.2: 2, 2.3: 4, 2.4: 2).
**qwen2.5-Tasks gesamt:** 4 (T2.1.2 car.gd-Feel, T2.2.1 config.gd, T2.3.2 sprites.gd, T2.4.1 sounds.gd) — alle single-file, single-shot.

*— Plan erstellt von Qwen4 (Hauptakteur); Helfer-Route: qwen2.5-coder:7b Single-Shot.*