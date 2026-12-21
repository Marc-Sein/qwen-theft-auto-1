# ART.md — Art-Direction Schritt 2 (T2.3.1)

> Stil: **flache Vektor-Optik, Nacht-Stimmung.** Feste Palette, konsistente
> Outlines (dunkle 1–2 px Kontur), prozedurale Sprites via Godot-Image-API
> (keine Asset-Downloads). Licht als Stimmungsträger, nicht als Effekt-Show.

## Farbpalette v2 (Schritt 3, D7): TAG-Standard + Nacht-Variante

> **Entscheidung D7 (Qwen4, User delegiert):** Tag ist der Standard-Look,
> weil Tages-Lesbarkeit die Textur-Dichte trägt (Original-Nähe). Nacht bleibt
> als Variante (`Config.NIGHT_MODE`). Alle Stadt-/Sprite-Farben laufen zentral
> über `Config.pal(key)`; Entities (Player/Auto/Polizei/…) bleiben identisch.

| Rolle (key) | TAG (Standard) | NACHT (Variante) |
|---|---|---|
| Asphalt | `#7a7f92` | `#1a2030` |
| Gehweg | `#c9c3a4` | `#2a3040` |
| Mittelstreifen | `#e6c353` | `#c8b060` |
| Zebrastreifen | `#efead8` | `#d8d8c8` |
| Gehweg-Rand | `#8d8768` | `#3a4456` |
| Gebäude A/B/C | `#9aa8b8` / `#8b9aac` / `#a8b4c2` | `#232c3d` / `#263042` / `#1f2736` |
| Dachkante | `#6c7a8c` | `#313d52` |
| Fenster dunkel | `#2c3a4a` | `#141a26` |
| Fenster lit (warm/kalt) | `#ffd23f` / `#35e0e0` | wie Tag |
| CanvasModulate-Tint | `#fff6e5` (warm) | `#9aa4c0` |

Entities (unverändert): Player `#44aa88`, Auto `#cc4444`, Traffic `#7755cc`,
Polizei `#2244cc`, Fußgänger `#ddcc55`, Pickups/Neon `#ffd23f`/`#44cc66`,
Bullet `#aaffaa`/`#ffffaa`, Lamp-Glow `#ffb347`.

## Sprite-Liste (je 1 Funktion in sprites.gd, gibt ImageTexture zurück)

1. `player_sprite()` — 24×24, türkis, dunkle Outline, leichter Rundung.
2. `car_sprite()` — 48×24, rot, Windschutzscheibe dunkler, Outline.
3. `traffic_sprite()` — 40×20, violett, Outline.
4. `police_sprite()` — 44×22, blau, weiße Streifen andeutend, Outline.
5. `police_siren_sprite()` — 12×8, rot/blau-Zweiteilung (blinkt via modulate).
6. `ped_sprite()` — 8×8, gelb-beige, Outline.
7. `building_sprite(variant: int)` — 200×200; 3 Varianten (Basis + 2 varied);
   Fenster-Raster mit gelegentlichen lit-Fenstern (warm/cyan), Dachkante.
8. `pickup_sprite(kind: String)` — 14×14; "health" grün mit Kreuz,
   "weapon" gelb mit Strich-Muster.
9. `bullet_sprite()` — 6×6, hell (weißlich-grün), Glow-Kern.
10. `lamp_glow_sprite()` — 64×64, radialer warm-Orange-Glow (für PointLight2D).

## Stil-Regeln

- Flache Füllung, keine Verläufe außer beim Lamp-Glow.
- Jede Sprite hat eine dunkle Outline (1 px, Palette-Outline-Farbe).
- Keine Antialiasing-Kanten außerhalb der Outline-Form (pixel-hart, GTA-1-Look).
- Fenster-Raster: gleichmäßig, lit-Fenster ≤ 20 % der Fenster (Nacht).
- Keine neuen Gameplay-Features — nur Visual-Austausch ColorRect → Sprite.