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
| "Von 0" ohne Engine | ⚠️ möglich, aber mühsam | Engine spart enorm viel Arbeit |

**Fazit:** Ja, machbar — als **schlankes Sandbox-Spiel** (Stadt + Fahren + Chaos +
Polizei + Wanted). Nicht als 1:1-Klon mit allen 8 Jobs und kompletter Karte.

---

## 1. Engine-Entscheidung (wichtigste Vorentscheidung)

**Empfehlung: Web — HTML5 Canvas + TypeScript (mit Vite).**

Gründe:
- Läuft im Browser → **kein Install**, sofort testbar & in Strata vorzuschauen.
- Top-Down 2D ist genau der Stil von GTA 1 → Canvas reicht völlig.
- Schnell iterierbar: Code ändern → Seite neu laden → sehen. Ideal für den
  Helfer-Coder-Loop (schreiben → laufen → Screenshot → fixen).
- Git-freundlich, keine Binär-Assets nötig (alles prozedural/gezeichnet).

Alternativen (falls gewünscht):
- **Godot 4 (GDScript)** — besser für späteres "echtes" Spiel / Export als .exe.
- **Pygame (Python)** — am schnellsten zum Prototypen, aber schlechter zu warten.

→ **Offener Punkt:** Soll es Web (Browser) oder Desktop (Godot/Python) sein?
Die Antwort ändert den ganzen Unterbau.

---

## 2. Arbeitsmodell: Qwen4 (Architekt) + Qwen3 (Helfer-Coder)

Zwei-Rollen-Setup, das den 12h-Claude-Ansatz nachbaut:

- **Qwen4 (ich) = Architekt & Reviewer.**
  Zerlegt jede Phase in kleine, klar abgegrenzte Tasks. Schreibt die Task-Specs.
  Reviewt den Code des Helfers, hält den Plan & die Constraints. Testet/verifiziert.
- **Qwen3 (Helfer-Coder) = Implementierer.**
  Bekimmt **genau einen** Task mit klarem Definition-of-Done. Schreibt Code.
  Läuft/rendert, liefert Ergebnis zurück.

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

### Phase 0 — Setup & Skeleton *(klein, ~1 Iteration)*
- Projekt-Grundgerüst (Vite + TS oder Godot-Projekt), Dev-Server läuft.
- Canvas/Viewport, Game-Loop (requestAnimationFrame / Engine-Tick), fester Framepacing.
- Kamera, die einem Spieler folgt.
- **Done wenn:** leere Szene mit follow-camera sichtbar ist.

### Phase 1 — Spieler zu Fuß *(klein–mittel)*
- Spieler-Sprite (farbige Box reicht erstmal), Bewegung 8-Wege, Kollision mit Wänden.
- **Done wenn:** Figur läuft durch eine Testszene und kollidiert korrekt.

### Phase 2 — Autos: einsteigen & fahren *(mittel, Herzstück)*
- Autos als Objekte; Spieler kann einsteigen/aussteigen (E-Taste).
- Fahrzeug-Physik: Beschleunigen, Lenken, Drift/Grip (arcade, nicht simulativ).
- **Done wenn:** Auto fahren fühlt sich "spaßig" an (das ist der GTA-Kern-Gamefeel).

### Phase 3 — Stadt *(mittel, viel Fleißarbeit)*
- Stadt-Generator oder handgebaute Karte: Straßen-Grid, Blöcke, Gebäude, Gehsteige.
- Kollisions-Map (was ist befahrbar, was nicht).
- Mini-Map / HUD.
- **Done wenn:** man kann durch eine erkennbare Stadt fahren.

### Phase 4 — Traffic & Fußgänger *(mittel)*
- Traffic-AI: KI-Autos folgen Straßen, stoppen an Kollisionen.
- Fußgänger: random walk, ausweichen.
- **Done wenn:** Straße lebt, Stadt wirkt bewohnt.

### Phase 5 — Chaos-Systeme: Polizei + Wanted *(mittel, der "GTA-Teil")*
- Verbrechen (Auto klauen,RAM-Bumpler, etc.) → **Wanted-Level** steigt.
- Polizei-AI: verfolgt, rammt, schießt. Escalation (1★ → mehr Streifen → Helicopter/SWAT).
- Wanted-Level sinkt bei Entkommen.
- **Done wenn:** Auto klauen → Polizei jagt → entkommen oder kassieren.

### Phase 6 — Waffen & Pickups *(klein–mittel)*
- Pickups (Waffen, Gesundheit), einfache Schuss-Logik, Gegner reagieren.
- **Done wenn:** man kann schießen und reagiert werden.

### Phase 7 — Zielsystem statt Story *(optional, small)*
- Da keine Story: stattdessen **Score/Objective-System** — z.B. "fahre X Orte an",
  "Zerstörungskette", Zeitangriffe. Reine Aktion, keine Cutscenes.
- **Done wenn:** es gibt ein Ziel + Score + Game-Over/Neustart.

### Phase 8 — Polish *(fortlaufend)*
- Sound (Motor, Sirene, Hits), Radio-Atmosphäre (optional), Bildschirm-Effekte,
  Balance, Performance.

---

## 4. Risiken / offene Punkte (echte Zweifel)

1. **Engine-Entscheidung fehlt** — Web vs. Godot/Python. Beeinflusst alles. ❓
2. **Stadt-Größe** — Wie groß soll die Karte sein? (je größer, desto mehr AI-Fleiß.) ❓
3. **Assets** — prozedural/gezeichnet (schlicht, schnell) oder echte Sprites/Modelle? ❓
4. **Qwen3-Verfügbarkeit** — Ist der Helfer-Coder als Subagent/Modell verfügbar und
   wie genau kann ich ihn pro Task ansteuern? (Ich kann Helper-Agenten starten.) ❓
5. **Scope-Creep** — GTA 1 hat 8 Jobs + Radio + komplette Karte. Wir bauen bewusst
   nur den **Action/Chaos-Kern**, nicht das komplette Spiel. ✓ (bewusste Entscheidung)
6. **Gamefeel** — Fahren muss sich gut anfühlen; das ist Iterationssache, kein Einmal-Hack.

---

## 5. Nächster Schritt

Sobald Engine-Entscheidung (Punkt 1) steht: **Phase 0** als erster Task an den
Helfer-Coder geben, verifizieren, dann Phase 1. Wir bauen iterativ — erst laufen,
dann schöner, dann größer.

*— Plan erstellt von Qwen4 (Architekt), Helper: Qwen3.*