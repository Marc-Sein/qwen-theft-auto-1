extends Node
## Phase 2.4 — Prozedurale Sounds via AudioStreamWAV (PCM, 8-Bit).
## Rein funktional, statische Funktionen. Fix-Runde 1 nach qwen2.5-Draft:
## Sägezahn-Amplituendeckung (-1..1 statt -1..3), Rauschen skaliert.


## Motor-Synthese: Tiefa Fundamental (55 Hz) + detunte Harmonische,
## Puls-Modulation ~22 Hz (Chug-Chug-Idle-Textur), tiefpassendes Rauschen
## nur als Roughness. Kein purer Sägezahn-Buzz.
static func _engine_stream(sec: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var samples := PackedByteArray()
	var lp := 0.0
	var t := 0.0
	var dt := 1.0 / float(wav.mix_rate)
	while t < sec:
		var thump := sin(2.0 * PI * 55.0 * t) * 0.5 \
			+ sin(2.0 * PI * 110.7 * t) * 0.22 \
			+ sin(2.0 * PI * 164.3 * t) * 0.10
		var pulse := fmod(t * 22.0, 1.0)
		var chug := 0.55 + 0.45 * exp(-pulse * 7.0)
		lp += ((randf() * 2.0 - 1.0) - lp) * 0.15
		var s := (thump * chug + lp * 0.25) * 0.6
		samples.append(int(clamp(128.0 + s * 127.0, 0.0, 255.0)))
		t += dt
	wav.data = samples
	return wav


static func engine_loop() -> AudioStreamWAV:
	# Motor-Ton 1.0 s Loop (Restart bei finished übernimmt Kontinuität).
	var wav := _engine_stream(1.0)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return wav


static func engine_idle() -> AudioStreamWAV:
	# Motor-Idling 4.0 s (nicht-Looper) für Verify-Cues.
	return _engine_stream(4.0)


static func shot_sound() -> AudioStreamWAV:
	# Schuss: Knall (Rauschen + Sub-Bass mit Decay), 0.15 s.
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var samples := PackedByteArray()
	var t := 0.0
	var dt := 1.0 / float(wav.mix_rate)
	while t < 0.15:
		var noise := (randf() * 2.0 - 1.0) * 0.7
		var decay := exp(-t * 30.0)
		var sub := sin(2.0 * PI * 100.0 * t) * decay * 0.8
		var sample := int(clamp(128.0 + (noise * decay + sub) * 127.0, 0.0, 255.0))
		samples.append(sample)
		t += dt
	wav.data = samples
	return wav


static func siren_loop() -> AudioStreamWAV:
	# Sirene: Zwei-Ton-Sweep 500→900→500 Hz, 1.2 s Loop, lueckenlos.
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var samples := PackedByteArray()
	var t := 0.0
	var dt := 1.0 / float(wav.mix_rate)
	var phase := 0.0
	while t < 1.2:
		var freq := 0.0
		if t > 0.6:
			freq = 900.0 - 400.0 * (t - 0.6) / 0.6
		else:
			freq = 500.0 + 400.0 * t / 0.6
		phase += 2.0 * PI * freq * dt
		var sample := int(clamp(128.0 + sin(phase) * 0.4 * 127.0, 0.0, 255.0))
		samples.append(sample)
		t += dt
	wav.data = samples
	return wav


static func hit_sound() -> AudioStreamWAV:
	# Treffer: Thud (80-Hz-Sinus mit Decay + kurzes Rauschen), 0.2 s.
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var samples := PackedByteArray()
	var t := 0.0
	var dt := 1.0 / float(wav.mix_rate)
	while t < 0.2:
		var noise := (randf() * 2.0 - 1.0) * 0.3 * exp(-t * 60.0)
		var thud := sin(2.0 * PI * 80.0 * t) * exp(-t * 20.0)
		var sample := int(clamp(128.0 + (noise + thud * 0.8) * 127.0, 0.0, 255.0))
		samples.append(sample)
		t += dt
	wav.data = samples
	return wav