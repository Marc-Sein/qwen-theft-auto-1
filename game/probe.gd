extends SceneTree
const Sounds := preload("res://scripts/sounds.gd")

var _a: AudioStreamPlayer   # loop NACH data
var _b: AudioStreamPlayer   # ohne loop, 1s
var _c: AudioStreamPlayer   # 4s mit loop
var _t := 0.0
var _m := [false, false, false, false]

func _wav(sec: float, loop_after: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var samples := PackedByteArray()
	var t := 0.0
	while t < sec:
		samples.append(int(128.0 + (2.0 * fmod(t * 60.0, 1.0) - 1.0) * 0.7 * 127.0))
		t += 1.0 / 22050.0
	wav.data = samples
	if not loop_after:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return wav

func _process(delta: float) -> bool:
	_t += delta
	if _t >= 0.1 and _a == null:
		_a = AudioStreamPlayer.new(); _b = AudioStreamPlayer.new(); _c = AudioStreamPlayer.new()
		root.add_child(_a); root.add_child(_b); root.add_child(_c)
		_a.stream = _wav(1.0, true)   # loop nach data
		_b.stream = _wav(1.0, false)  # loop vor data = wie sounds.gd
		_c.stream = _wav(4.0, true)
		_a.play(); _b.play(); _c.play()
	var marks := [0.5, 0.9, 1.5, 3.0]
	for i in range(marks.size()):
		if not _m[i] and _t >= marks[i]:
			_m[i] = true
			print("PROBE t=", marks[i], " loopAfter=", _a.playing, " loopBefore=", _b.playing, " long4loop=", _c.playing)
	if _t >= 3.5:
		quit()
	return false