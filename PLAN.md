# Qwen Theft Auto 1 — Bauplan

> Ziel: Ein spielbares **GTA-1-Gefühl** von Grund auf bauen. Top-Down, eine Stadt,
> Autos, Traffic, Fußgänger, Polizei, Wanted-Level, Waffen. **Keine Story — nur reine
> Aktion und Chaos.** Es geht nicht um Original-Treue, sondern um das Gefühl:
> reinfahren, durch die Stadt ballsern, Polizei, Wanted-Level hoch, Chaos.

---

## 0. Machbarkeit (ehrliche Einschätzung)

| Aspekt | Realistisch? | Anmerkung |
|---|---|---|
| Top-Down-Spiel von 0 in Code | ✅ ja | GTA 1 war 2D-Top-Down — das ist der einfachste Einstieg |
| Stadt + Autos + Traffic + Polizei | ✅ ja | klassisches Spiel-Loop-Problem, gut machbar |
| Komplettes GTA-1-Feature-Set | ⚠️ teilweise | Radio, alle Jobs, komplette Karte = viel Asset-/Zeit-Arbeit |
| Vorgehen "von 0" | ✅ ja | **Korrektur (User 2026-12-19):** Nicht "von 0 ohne Engine" als Ziel — Engine ist erlaubt und im Einsatz (Godot 4.8). Plus jede Technik, die beschleunigt: prozedurale Sprites, Headless-Verifikation, Helper-Coder. |

**Fazit:** Ja, machbar — als **schlankes Sandbox-Spiel** (Stadt + Fahren + Chaos +
Polizei + Wanted). Nicht als 1:1-Klon mit allen 8 Jobs und kompletter Karte.

**Beschleunigungs-Regel:** Gibt es Techniken, die das Bauen beschleunigen, werden sie
genutzt — Engine, prozedurale Assets, Helper-LLMs, automatisierte Tests. Kein hand-
geschriebener Unterweg, wo eine Technik/Engine/Bibliothek den Weg abkürzt.

---

## 1. Engine-Entscheidung — FINAL: Godot 4.8 (Desktop, keine Web-App)

**Klarstellung des Users (2026-12-19):** Engine-Installation ist erlaubt (Godot 4.8 ✓).
Ziel: **GTA1-Gefühl neu bauen** — die Original-GTA1-Dateien/Assets werden NICHT verwendet.
**Wie** nachgebaut wird, ist frei (Entscheidung liegt beim Architekten).

**Entschieden: Godot 4.8-stable (mono, win64) mit GDScript.** Keine Web-App.

Gründe:
- **Native Desktop-App**, exportierbar als .exe — keine Browser-Abhängigkeit.
- Godot 4 hat echte 2D-Beleuchtung, Normal-Maps, Shader & Partikel → sieht
  nicht nach Placeholder-Boxen aus (Anforderung: "grafisch nicht nach Müll").
- GDScript ist LLM-freundlich und einfach zu generieren/zu reviewen.
- Verifikation ohne Web: Spiel im Fenster starten + Debug-Screenshot-Taste
  (speichert PNG, wird gelesen); `--headless` für Parse-/Smoke-Tests.
- installiert unter `tools/godot/` (Version 4.8.stable.mono.official verifiziert).

Warum nicht Web/Canvas: User-Wunsch nach nativer App + Godot kann mehr
(Beleuchtung/Export). Warum nicht Pygame: schwächere Grafik-Pipeline, mehr Handarbeit.

**Art-Direction (gegen "Müll-Grafik"):**
- Konsistenter Stil: sauberes Pixel-Art ODER flache Vektor-Optik, eine feste
  Farbpalette (Nachts-Stimmung passt zum GTA-Vibe).
- Godot-2D-Lights + Schatten für Atmosphäre, keine nackten Rechtecke.
- Sprites prozedural generierbar (Godot Image-API) → keine Asset-Downloads nötig.

---

## 2. Arbeitsmodell: Qwen4 (Architekt) + qwen2.5-coder:7b (Helfer-Coder)

Zwei-Rollen-Setup, das den 12h-Claude-Ansatz nachbaut:

- **Qwen4 (ich) = Architekt & Reviewer.**
  Zerlegt jede Phase in kleine, klar abgegrenzte Tasks. Schreibt die Task-Specs.
  Reviewt den Code des Helfers, hält den Plan & die Constraints. Testet/verifiziert.
- **Helfer-Coder = qwen2.5-coder:7b (Ollama, lokal) = Implementierer (Präferenz).**
  Bekimmt **genau einen** Task mit klarem Definition-of-Done. Schreibt Code.
  - **Reparatur-Status (2026-12-19):** Routes laufen; `contextMax=262144/maxOutput=32768`
    in der Provider-Konfig gesetzt (Harness-Limit war die Ursache für
    "ran out of room"). qwen2.5-coder:7b gibt auf diesem Ollama-Build (0.40.22)
    Tool-Calls als **Plaintext** statt `tool_calls`-Feld zurück (per Direkt-Probe
    belegt) → der Harness kann sie nicht ausführen. **Betriebsmodus für
    qwen2.5-coder: Single-Shot** — Task-Spec asking für den kompletten Datei-
    inhalt als Codeblock, Architekt legt Dateien an + verifiziert (Smoke-Test
    bestanden: Parse-Check Exit 0). qwen3.5:4b liefert saubere `tool_calls`
    → Tool-Loop-Route für Tasks, die echte Tool-Runs brauchen.
  - Modell-Entscheidungs-Begründung: qwen2.5-coder:7b ist code-spezialisiert und
    passt mit Reserve in die freien VRAM; qwen2.5-coder:14b (~9 GB) und qwen3:8b
    würden zu knapp werden, qwen3:4b ist für Code zu schwach.

Der Loop pro Task:
```
Task-Spec (Qwen4)  →  Code schreiben (Qwen3)  →  laufen/Screenshot (verify)
      ↑                                                        ↓
   Feedback/Review  ←  Fehler gefunden  ←  Ergebnis prüfen  ←┘
```

Wichtig: **Ein Task pro Iteration**, kleiner Scope, immer verifizieren, bevor
der nächste Task startet. Das ist der Grund, warum der Claude-Lauf in 12h funktioniert
hat — nicht Rohepower, sondern diszipliniertes Iterieren.

---

## 3. Phasen & Etappen

### Phase 0 — Setup & Skeleton *(klein, ~1 Iteration)* — ✅ DONE (2026-12-19)
- Godot-Projekt-Grundgerüst (project.godot, Hauptszene), im Fenster startbar. ✅
- Game-Loop via `_process`/`_physics_process`, fester Framepacing-Check. ✅ (FPS-Counter)
- Kamera, die einem Spieler folgt. ✅
- Verifikation: `--headless` Parse-Check + Fenster-Start + Debug-Screenshot. ✅
  - Headless-Smoketest: Exit 0, keine Fehler (nach .NET-SDK-10-Installation).
  - Fenster-Start: RTX 3090 / OpenGL 3.3, Debug-Screenshot zeigt Spieler-Box + Follow-Camera + "FPS: 61".
- Subagent-Route des Helfer-Coders: **teilweise** — qwen2.5-coder:7b startet als Subagent,
  aber sein Modell gibt Tool-Calls als Text aus statt sie auszuführen lassen (2 Versuche, je 1
  Tool-Call dann Stopp). Ergebnis: Phase-0-Code direkt vom Architekt geschrieben. Fallback
  qwen3.5:4b-Route noch ungetestet.
- **Done wenn:** leere Szene mit follow-camera sichtbar ist. ✅ (Screenshot verifiziert)
- Zusatz-Erledigt: .NET SDK 10.0.405 installiert (Godot-mono braucht das .NET-Runtime).

### Phase 1 — Spieler zu Fuß *(klein–mittel)* — ✅ DONE (2026-12-19)
- Spieler-Sprite (farbige Box reicht erstmal), Bewegung 8-Wege, Kollision mit Wänden. ✅
  (CharacterBody2D + move_and_slide, WASD/Pfeile via Input-Actions in project.godot.)
- **Done wenn:** Figur läuft durch eine Testszene und kollidiert korrekt. ✅
  Verifikation: Headless-Smoketest Exit 0; `QTA_TEST=1` → "TEST: player_pos=(387.995, 0.0)
  result=PASS" (Stop exakt vor Wand-Innenkante); Fenster-Start mit Screenshot (Wände sichtbar).
  Helfer-Route qwen3.5:4b: Task-Anlauf ok, lief vor Verifikation aus dem Kontext — Code vom
  Architekt übernommen/gerettet.

### Phase 2 — Autos: einsteigen & fahren *(mittel, Herzstück)* — ✅ DONE (2026-12-19)
- Autos als Objekte; Spieler kann einsteigen/aussteigen (E-Taste). ✅
- Fahrzeug-Physik: Beschleunigen, Lenken, Drift/Grip (arcade, nicht simulativ). ✅
  (car.gd: Throttle/Friction, geschwindigkeitsabhängiges Lenken, Grip-dämpfter Seitenanteil.)
- **Done wenn:** Auto fahren fühlt sich "spaßig" an (das ist der GTA-Kern-Gamefeel). ✅
  Verifikation: Headless Exit 0; `QTA_TEST=1` → PASS (387.995, Wand-Stop); `QTA_CARTEST=1`
  → "moved=true speed>50=true steered=true result=PASS"; Fenster-Screenshot zeigt Auto.
  Helfer-Route qwen3.5:4b: 2 Versuche, lief jeweils vor den Fixes aus dem Kontext
  (num_ctx=256k helpft nicht im Subagent-Harness) — Fixes vom Architekten.
  Gamefeel-Feintuning folgt in Phase 3+, Iterationssache.

### Phase 3 — Stadt *(mittel, viel Fleißarbeit)* — ✅ DONE (2026-12-19)
- Stadt-Generator oder handgebaute Karte: Straßen-Grid, Blöcke, Gebäude, Gehsteige. ✅
  (city.gd: prozedural, 8x8 Blöcke, Straßenmitten bei k*260, Spawn-Kreuzung (0,0).)
- Kollisions-Map (was ist befahrbar, was nicht). ✅ (Kollision nur auf Gebäude; Straßen frei.)
- Mini-Map / HUD. ✅ (minimap.gd als CanvasLayer: Straßen, Blöcke, Spieler-/Auto-Punkte, FPS-HUD.)
- **Done wenn:** man kann durch eine erkennbare Stadt fahren. ✅
  Verifikation: Headless Exit 0; `QTA_TEST=1` → PASS (Stop bei Gebäude-Fläche y=18);
  `QTA_CARTEST=1` → PASS; Fenster-Screenshot zeigt erkennbare Stadt + Mini-Map.
  qwen2.5-coder Single-Shot: Draft mit Bugs (Asphalt nicht zentriert, `extents`-Property,
  Visual-Offset, undefinierte Konstanten) → vom Architekten gefixt/übernommen.

### Phase 4 — Traffic & Fußgänger *(mittel)* — ✅ DONE (2026-12-19)
- Traffic-AI: KI-Autos folgen Straßen, stoppen an Kollisionen. ✅
  (traffic.gd: achsenparallel, Raycast-Stop vor Hindernissen, an Kreuzungen Richtungswechsel.)
- Fußgänger: random walk, ausweichen. ✅ (pedestrian.gd: 8-Richtungen, Prall an Gebäuden/Kante,
  Escape-Logik damit Inside-Spawns nicht festfrieren.)
- **Done wenn:** Straße lebt, Stadt wirkt bewohnt. ✅
  Verifikation: Headless Exit 0; QTA_TEST/QTA_CARTEST/QTA_TRAFFICTEST alle PASS
  (4 Autos 238px bewegt, 10 Fußgänger laufen); Screenshot zeigt lebende Stadt.
  qwen2.5-coder Single-Shot: nur 1 von 2 Dateien, Bugs → Architekt komplett neu geschrieben.

### Phase 5 — Chaos-Systeme: Polizei + Wanted *(mittel, der "GTA-Teil")* — ✅ DONE (2026-12-19)
- Verbrechen (Auto klauen, RAM-Bumpler, etc.) → **Wanted-Level** steigt. ✅
  (Auto klauen = Traffic-Auto einsteigen +1★; Fußgänger überfahren +1★; Polizei rammen +1★.)
- Polizei-AI: verfolgt, rammt, schießt. Escalation (1★ → mehr Streifen → Helicopter/SWAT). ✅
  (police.gd: Chase ab 1★, Schuss ab 2★, Anzahl = Wanted-Level; Sirene blinkt;
  Helicopter/SWAT als eigene Stufe offen für später.)
- Wanted-Level sinkt bei Entkommen. ✅ (Decay nach 8s ohne Polizei in 600px; Bust setzt zurück.)
- **Done wenn:** Auto klauen → Polizei jagt → entkommen oder kassieren. ✅
  Verifikation: QTA_WANTEDTEST PASS (Verfolgung 325→22px, Bust, Reset am Spawn);
  HUD zeigt "WANTED: ★… HP"; alle Regressionstests PASS.

### Phase 6 — Waffen & Pickups *(klein–mittel)* — ✅ DONE (2026-12-19)
- Pickups (Waffen, Gesundheit), einfache Schuss-Logik, Gegner reagieren. ✅
  (health/weapon-Pickups mit Kontakt-Check; SPACE schießt friendly-Bullets;
  Polizei hat HP 50, -25 pro Treffer, stirbt; HUD "ARMED".)
- **Done wenn:** man kann schießen und reagiert werden. ✅
  Verifikation: QTA_SHOOTTEST PASS (Pickup 50→75 HP, Polizei erledigt).

### Phase 7 — Zielsystem statt Story *(optional, small)* — ✅ DONE (2026-12-19)
- Score/Objective-System: Score +10 Fussgänger, +50 Polizei-Kill, +25 Objective;
  3 Objective-Marker; Game-Over bei HP 0 + R-Neustart. ✅
- **Done wenn:** es gibt ein Ziel + Score + Game-Over/Neustart. ✅
  Verifikation: QTA_SCORTEST PASS (score_ok + game_over); Voll-Regression 7/7.

### Phase 8 — Polish *(fortlaufend)* — ✅ DONE (2026-12-19)
- Camera-Shake bei Bust/Treffer, roter Treffer-Flash (FxLayer), zentriertes
  Game-Over-Overlay; Sirene blinkt bereits. Sound/Radio bleibt optionale Ausbaustufe.
- **Done wenn:** Spiel fühlt sich an (Shake/Flash/Overlay), alles läuft stabil. ✅

---

## 4. Risiken / offene Punkte (echte Zweifel)

1. ~~Engine-Entscheidung~~ → **Gelöst: Godot 4.8 (Desktop, keine Web-App).** ✓
2. **Stadt-Größe** — Wie groß soll die Karte sein? (je größer, desto mehr AI-Fleiß.) ❓
3. **Assets** — prozedural/gezeichnet (schlicht, schnell) oder echte Sprites/Modelle? ❓
4. ~~Helfer-Coder-Verfügbarkeit~~ → Route startet, aber **Tool-Execution broken** bei
   qwen2.5-coder:7b (gibt Tool-Calls als Text aus). Architekt schreibt Code direkt.
   Offen: qwen3.5:4b-Route als Helfer-Coder testen, sonst Ollama-API direkt. ⚠️
5. **Scope-Creep** — GTA 1 hat 8 Jobs + Radio + komplette Karte. Wir bauen bewusst
   nur den **Action/Chaos-Kern**, nicht das komplette Spiel. ✓ (bewusste Entscheidung)
6. **Gamefeel** — Fahren muss sich gut anfühlen; das ist Iterationssache, kein Einmal-Hack.

---

## 5. Nächster Schritt

**Phase 0 ✅** (Skeleton unter `game/`, verifiziert: headless Exit 0 + Fenster + Screenshot).
→ **Phase 1** (Spieler zu Fuß: 8-Wege-Bewegung + Wand-Kollision in der Testszene).
Helper-Coder-Route vor Phase 1 neu evaluieren (qwen3.5:4b testen); falls auch die nicht
funktioniert, schreibt der Architekt die Tasks direkt. Wir bauen iterativ — erst laufen,
dann schöner, dann größer.

### Hardware-/Stack-Fakten (Stand 2026-12-19)
- GPU: RTX 3090 (24 GB), ~7,3 GB frei (Rest von strata-local belegt).
- Engine: Godot 4.8-stable mono win64 → `tools/godot/` ✓ installiert & verifiziert.
- Helfer-Coder: qwen2.5-coder:7b (Ollama) ✓ installiert, Testgeneration OK.
- Fallback-Coder: qwen3.5:4b (Ollama, Strata-Route vorhanden).

*— Plan erstellt von Qwen4 (Architekt); Helper-Stack: qwen2.5-coder:7b + Godot 4.8.*