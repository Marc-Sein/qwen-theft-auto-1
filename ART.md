# ART.md — Art-Direction Schritt 2 (T2.3.1)

> Stil: **flache Vektor-Optik, Nacht-Stimmung.** Feste Palette, konsistente
> Outlines (dunkle 1–2 px Kontur), prozedurale Sprites via Godot-Image-API
> (keine Asset-Downloads). Licht als Stimmungsträger, nicht als Effekt-Show.

## Farbpalette (fest, Hex)

| Rolle | Farbe | Hex |
|---|---|---|
| Asphalt (Nacht) | tiefes Blau-Grau | `#1a2030` |
| Gehweg | kühles Grau-Blau | `#2a3040` |
| Straßenmarkierung (Mittelstreifen) | warmes Gelb, gedimmt | `#c8b060` |
| Zebrastreifen | warmes Weiß, gedimmt | `#d8d8c8` |
| Gebäude Basis | dunkles Blau-Grau | `#232c3d` |
| Gebäude Variante B/C | leicht varied | `#263042` / `#1f2736` |
| Dachkante / Outline-Highlight | Blau-Stahl | `#313d52` |
| Fenster dunkel | fast schwarz-blau | `#141a26` |
| Fenster lit (warm) | gedämpftes Gelb | `#ffd23f` |
| Fenster lit (kalt/Neon) | Cyan | `#35e0e0` |
| Straßenlampe (Glow) | warmes Orange | `#ffb347` |
| Neon-Akzent UI/Pickup-Weapon | Gelb | `#ffd23f` |
| Neon-Akzent Pickup-Health | Grün | `#44cc66` |
| Player | Türkis-Grün | `#44aa88` |
| Player-Outline | sehr dunkel | `#0d1a16` |
| Auto (Spieler) | Rot | `#cc4444` |
| Auto-Outline | dunkelrot | `#200a0a` |
| Traffic | Violett | `#7755cc` |
| Polizei | Blau | `#2244cc` |
| Sirene rot/blau | | `#ff2244` / `#2244ff` |
| Fußgänger | Gelb-Beige | `#ddcc55` |
| Bullet freundlich / feindlich | | `#aaffaa` / `#ffffaa` |
| Nacht-Tint (CanvasModulate) | gedämpfte Blau-Stimmung | `#9aa4c0` (Multiplikator) |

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