# DECISIONS.md — Festgehaltene Entscheidungen (Schritt 2)

> Begleitdokument zu PLAN2.md. Alle Entscheidungen mit Begründung.

## D1 — Stadtgröße bleibt 8×8 Blöcke (T2.0.3)

**Entscheidung:** Welt bleibt 8×8 Blöcke, PITCH 260 px, Straßenmitte bei k·260,
Welt-Radius ±1070 px (`BLOCKS/2*PITCH + ROAD_W/2`). Keine Vergrößerung in Schritt 2.

**Begründung:**
- Die offenen Punkte in Schritt 2 sind Gamefeel, Grafik, Struktur, Housekeeping —
  nicht Welt-Umfang.
- Größere Stadt = nur AI-Fleiß (mehr Traffic/Pedestreibermechik, mehr Kollisions-
 检查) ohne spürbaren Mehrwert bei 4 Traffic-Autos und 10 Fußgängern.
- Police-Spawn-Range (400–800 px) und Chase-Range (1200 px) sind auf diese
  Weltgröße abgestimmt; Vergrößerung würde Balancing erzwingen.
- Wenn später gewünscht: Erhöhung von `BLOCKS` in `config.gd` ist der einzige
  Hebel (Stadt-Geometrie ist daraus abgeleitet).

## D2 — Art-Stil-Vorlage für Phase 2.3 (T2.0.3)

**Entscheidung:** „Flache Vektor-Optik, Nacht-Stimmung" mit fester Palette:
- Asphalt: tiefes Blau-Grau (Nacht), keine reinen Grautöne.
- Straßenlaternen: warmes Orange/Gelb als Lichtakzente.
- Neon-Akzente (cyan/magenta/gelb) für Pickup- und UI-Glows.
- Konsistente Outlines (dunkle 1–2 px Kontur) auf allen Sprites.
- Sprites prozedural via Godot-Image-API — keine Asset-Downloads, keine
  Lizenzfragen, volle Kontrollierbarkeit.

**Begründung:** ColorRect-Boxen sind der Hauptgrund für „sieht nach Müll aus".
Feste Palette + Outlines + Nacht-Lighting geben Kohärenz ohne Kunstdisziplin;
prozedurale Generierung bleibt headless-testbar (QTA_SPRITEST).

Details (exakte Palette, Sprite-Liste) in `ART.md` (Phase 2.3).

## D3 — Test-Modi als Verifikations-Vertrag

Bestehende Konvention beibehalten: jeder Feature-Block bekommt einen
`QTA_*`-Env-Testmodus mit PASS/FAIL-Zeile + `get_tree().quit()`. Schritt 2
ergänzt `QTA_SPRITEST` und `QTA_SOUNDTEST`. Regression = `regression.ps1`
(7 Modi, seit Phase-2-Baseline grün).