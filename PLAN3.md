# PLAN 3 — Schritt 3: Original-Look (GTA-1-Remake)

> **User-Feedback (21.12.2026), wörtlich:** „das qwen theft auto erinnert eher an
> ein pacman als an ein 2026er remake von dem 1997 klassischen. im orig sieht man
> halt nicht die ganze stadt auf einmal sondern nur 10m straße mit gehweg und
> häusern. und grafisch sieht es sehr nach frühem entwicklungsstand aus."
>
> **Gap-Analyse Qwen4:** fehlend gegenüber dem Original sind (a) Kurven-Geometrie
> der Straßen, (b) texturierte Tiles (Asphalt/Gehweg/Gras), (c) Sprite-Detail
> (Autos mit Fahrer/Windschutz/Schatten, Bäume, Fußgänger, Fassaden), (d)
> Feuer/Explosionen, (e) Stadt-Vielfalt (Gehwegstreifen, Parks, Props), (f)
> enger Kamera-Maßstab, (g) Gameplay-Kern: Zu-Fuss-Modus + Carjacking.
>
> **Schritt 3 = Original-Look + GTA-1-Kern.** Look zuerst, dann On-Foot (D5).

---

## 1. Entscheidungen (D4–D8) — aus User-Q&A 21.12.2026

- **D4 — Straßennetz irregular mit Kurven** (User): kurvige Straßenzüge,
  abgerundete Ecken, varied Blocks; kein reines Ortho-Raster mehr.
- **D5 — Reihenfolge: Look zuerst, dann On-Foot** (User).
- **D6 — Grafik prozedural** (User): Texturen/Sprites per Godot-Image-API, keine
  Asset-Downloads (wie ART.md/D2).
- **D7 — Palette: künstlerische Entscheidung Qwen4 → TAG als Standard** (User
  delegated: „ist egal, künstlerische qwen4 variante erwünscht"). Ziel-Screenshot
  ist Tag; Tages-Lesbarkeit trägt die Textur-Dichte. **Nacht bleibt als
  Variant** (CanvasModulate-Toggle), D2 wird damit zur Variant-Begründung.
- **D8 — Maßstab & Kamera:** 1 m = 7,5 px deklariert (ROAD_W 60 px = 8 m,
  PITCH 260 px ≈ 34 m Block). Sichtbreite ~22 m (Original zeigt ~10–25 m).
  **Physik bleibt unverändert** — nur Visual-Skalierung + Zoom, damit CARTEST/
  FEEL.md gültig bleiben.

## 2. Akteurs-Modell (unverändert zu PLAN2)

| Rolle | Wer | Macht |
|---|---|---|
| Hauptakteur | Qwen4 | Specs, Review, Integration/Refactors, Verifikation, Commits. |
| Helfer | qwen2.5-coder:7b (Ollama) | Selbstcontained Single-File-Single-Shot-Drafts, 1–2 Fix-Runden. |

## 3. Fundament: Maßstab & Kamera (Zielwerte, als Tunables in `config.gd`)

| Größe | Ziel | Aktuell |
|---|---|---|
| Skala | `PX_PER_M := 7.5` (8-m-Straße, 34-m-Block) | undeclared |
| Auto-Sprite | 4,4×2 m = 33×15 px | 48×24 |
| Fußgänger | 1,7 m ≈ 13 px | 8×8 |
| Gehwegstreifen | 2 m = 15 px zwischen Straße+Gebäude | ganzer Block = Gehweg |
| Kamera | `VIEW_WIDTH_M := 22` → Zoom ≈ viewport/(22·7.5) (~6× enger) | ~136 m sichtbar |

## 4. Phase 3.0 — Housekeeping & Baseline *(1 Iteration, nur Qwen4)*

| ID | Task | Actor | DoD |
|---|---|---|---|
| T3.0.1 | Offene Arbeit committen (9 modified + `ART.md`, `assets/`, `markings.gd`, `sounds.gd`, `sprites.gd`, `probe.gd`) als Baseline. | Qwen4 | `git status` clean, konventioneller Commit. |
| T3.0.2 | Audio-Bug fixen: `car.gd:43` `max_distance ≤ 0` clampen. | Qwen4 | stderr ohne `set_max_distance`-Fehler beim Start. |
| T3.0.3 | Baseline: Regression 7/7 + Fenster-Screenshot als `baseline-3.png`. | Qwen4 | 7/7 PASS protokolliert. |

## 5. Phase 3.1 — Fundament: Zoom & Tag-Palette *(2 Iterationen)*

| ID | Task | Actor | DoD |
|---|---|---|---|
| T3.1.1 | `config.gd`: `PX_PER_M`, `VIEW_WIDTH_M`, Sprite-Größen-Konstanten; Kamera-Zoom + Lookahead nachziehen. | Qwen4 | Fenster-Shot: ~22 m Sichtbreite, keine ganze Stadt. |
| T3.1.2 | **ART.md v2 — Tag-Palette Standard** (gesättigt, warm, Original-Nähe) + Nacht als Toggle-Variante; CanvasModulate je Modus. | Qwen4 | Tag-Screenshot mit Textur-Kontrast; Nacht-Variant per Toggle grün. |
| T3.1.3 | Regression + CARTEST-Gate (Physik unverändert ⇒ muss PASS bleiben). | Qwen4 | 7/7 PASS. |

## 6. Phase 3.2 — Irregular-Network mit Kurven *(3–4 Iterationen)*

| ID | Task | Actor | DoD |
|---|---|---|---|
| T3.2.1 | `road_network.gd`: jittered Lattice-Nodes, Edges als rounded Polylines (Arc an Ecken) + diagonale Konnektoren; Garantie: alle Nodes erreichbar. | **qwen2.5 (Single-Shot) + Qwen4-Review** | `QTA_ROADTEST` PASS: Connectivity + keine Degenerat-Edges. |
| T3.2.2 | Ribbon-Renderer: texturierter Asphalt + **weiße Randlinien** + gelbe Mittelstriche + runde Ecken; Straßen-Geometrie als Polyline-Ribbons statt ColorRect-Gitter. | Qwen4 | Shot: kurvrige Straßen mit Randlinien. |
| T3.2.3 | Blocks: Gehwegstreifen, Gebäude in Blocks einpassen, **Park-/Platz-Varianten** (Gras+Bäume), Props (Laternen, Schilder). | Qwen4 | Shot: varied Blocks, keine uniformen Blöcke. |

## 7. Phase 3.3 — Tiles & Texturen *(2 Iterationen)*

| ID | Task | Actor | DoD |
|---|---|---|---|
| T3.3.1 | `textures.gd`: prozedurale Value-Noise-Asphalt, Gehweg-Kacheln mit per-Tile-Variation, Gras-Textur; gecachte ImageTextures. | **qwen2.5 (Single-Shot)** | `QTA_TEXTURETEST` PASS (nicht-leer, erwartete Größe). |
| T3.3.2 | Fassaden v2: Fensterreihen, Farbbänder, AC-Units, Dachkante, 3–5 Varianten. | **qwen2.5 (Single-Shot)** | QTA_SPRITEST v2 PASS; Shot: varyierte Häuser. |

## 8. Phase 3.4 — Sprites v2 *(2 Iterationen)*

| ID | Task | Actor | DoD |
|---|---|---|---|
| T3.4.1 | `sprites.gd` v2: Auto 33×15 mit Windschutz/**Fahrer sichtbar**/Schatten, Damage-Stufen (Kratzer→Brand), saubere Rotation. | **qwen2.5 (Single-Shot)** | QTA_SPRITEST v2 PASS. |
| T3.4.2 | Bäume/Büschel (Krone+Highlight+Schatten), Ped-Walk-2-Frame, Props, Crate-Pickups (weiß/blau wie Orig). | **qwen2.5 (Single-Shot)** | QTA_SPRITEST v2 PASS. |
| T3.4.3 | Integration (car/traffic/police/ped/city) + Screenshot. | Qwen4 | Shot: keine nackten Boxen, Auto mit Fahrer erkennbar. |

## 9. Phase 3.5 — Effekte *(2 Iterationen)*

| ID | Task | Actor | DoD |
|---|---|---|---|
| T3.5.1 | `fx.gd`: prozedurale Explosions-Frames (expandierender Blob+Smoke), Auto-Brand, Skid-Marks bei Drift, Muzzle-Flash; Smoke via CPUParticles2D. | Qwen4 | `QTA_FXTEST` PASS. |
| T3.5.2 | Integration combat/car/traffic; FPS-Gate ≥ 55. | Qwen4 | Shot mit Explosion; Regression grün. |

## 10. Phase 3.6 — On-Foot & Carjacking (GTA-1-Kern) *(2–3 Iterationen)*

| ID | Task | Actor | DoD |
|---|---|---|---|
| T3.6.1 | Player zu-Fuss-Modus: Walk-Input (~40 px/s ≈ 5,3 m/s), Kamera-Follow, On-Foot-Shoot via combat.gd. | Qwen4 | `QTA_ONFOOTTEST` PASS. |
| T3.6.2 | Ein-/Aussteigen + Carjacking: E-Taste klaut nahes Auto (Traffic/Police), Einsteigen in eigenes. | Qwen4 | On-Foot-Test: enter/exit ok, geklautes Auto fährt. |
| T3.6.3 | Konsequenzen: Police-Roadblocks ab wanted ≥ 3; Auto-Damage→Brand→Explosion (tötet Player). | Qwen4 | Fenster-Test Doku. |

## 11. Phase 3.7 — Regression & Polish *(1–2 Iterationen)*

| ID | Task | Actor | DoD |
|---|---|---|---|
| T3.7.1 | `regression.ps1` um `QTA_ROADTEST/QTA_TEXTURETEST/QTA_ONFOOTTEST/QTA_FXTEST` erweitern; Volle Regression. | Qwen4 | alle Modi PASS. |
| T3.7.2 | Vergleich-Shots gegen `baseline-3.png` + User-Abnahme (Original-Gefühl). | Qwen4+User | User ok. |

## 12. Reihenfolge & Abhängigkeiten

```
3.0 Housekeeping → 3.1 Fundament (Zoom/Tag-Palette)
                 → 3.2 Road-Network  (braucht 3.1-Skala)
                 → 3.3 Tiles/Texturen (braucht 3.1-Palette, 3.2-Geometrie)
                 → 3.4 Sprites v2     (braucht 3.3-Texturen)
                 → 3.5 Effekte        (braucht 3.4-Sprites)
                 → 3.6 On-Foot        (Look stabil)
                 → 3.7 Regression/Polish
```

## 13. Risiken & Gegenmaßnahmen

| Risiko | Gegenmaßnahme |
|---|---|
| Kurven-Netz bricht Kollisions-/AI-Logik | 3.2 nur Geometrie+Render zuerst; AI-Pfade nach; ROADTEST als Gate. |
| Zoom macht Pixel-artig matschig | Pixel-harte Sprites (keine AA), Sprite-Größen in config.gd tunable. |
| qwen2.5-Drafts fehlerhaft | 1–2 Fix-Runden, Qwen4-Review, Single-File-Scope. |
| Scope-Creep | Schritt 3 = Look + On-Foot-Kern; keine Radio/Mission-Story extra. |

## 14. Gesamtdone für Schritt 3

- [x] Kamera zeigt 40 m (40*7.5px; kein Pac-Man-Ganzstadt-Blick, ~1.5 Blocks) (kein Pac-Man-Ganzstadt-Blick).
- [x] Kurvrige Streets + Randlinien + Gehwegstreifen + varied Blocks/Parks.
- [x] Texturierte Tiles + Fassaden, keine nackten ColorRects.
- [x] Autos mit Fahrer/Damage, B�ume, Ped-Animation, Crates/Schatten/Damage, Bäume, Ped-Animation, Crates.
- [x] Explosionen/Brand/Skid-Marks aktiv.
- [x] Tag-Standard-Palette (Original-Nähe), Nacht-Variant.
- [x] On-Foot + Carjacking + Roadblocks + Auto-Explosion.
- [x] Regression 12/12 PASS; Secret-Check clean alle Modi PASS; konventionelle Commits; Secret-Check.

**Aufwand:** ~18–22 Iterationen. **qwen2.5-Tasks:** T3.2.1, T3.3.1, T3.3.2, T3.4.1, T3.4.2 — alle single-file single-shot.

*— Plan erstellt von Qwen4 (Hauptakteur); Helfer-Route: qwen2.5-coder:7b Single-Shot.*