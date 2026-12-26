extends Node
## Procedural tactical synth SFX (zero external audio files, ultra-snappy).

const RATE := 22050
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _idx: int = 0

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_streams["step"] = _tone(0.055, 290.0, 190.0, 0.25)
	_streams["wait"] = _tone(0.05, 180.0, 160.0, 0.16)
	_streams["dash"] = _tone(0.14, 720.0, 260.0, 0.34)
	_streams["key"] = _arpeggio([523.25, 659.25, 783.99], 0.06, 0.35)
	_streams["plate"] = _tone(0.08, 420.0, 620.0, 0.28)
	_streams["die"] = _noise_burst(0.22, 0.55)
	_streams["win"] = _arpeggio([523.25, 659.25, 783.99, 1046.5], 0.08, 0.42)
	_streams["click"] = _tone(0.035, 620.0, 440.0, 0.2)

func play(name: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not GameData.sound_enabled:
		return
	var s: AudioStreamWAV = _streams.get(name)
	if s == null:
		return
	var p := _players[_idx]
	_idx = (_idx + 1) % _players.size()
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

func _tone(dur: float, f0: float, f1: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(RATE)
		var u := t / dur
		phase += TAU * lerpf(f0, f1, u) / float(RATE)
		var env := (1.0 - u) * minf(1.0, t * 140.0)
		data.encode_s16(i * 2, int(clampf(sin(phase) * env * gain, -1.0, 1.0) * 32767.0))
	return _wav(data)

func _arpeggio(notes: Array, step_dur: float, gain: float) -> AudioStreamWAV:
	var step_n := int(step_dur * RATE)
	var total := step_n * notes.size()
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	for k in notes.size():
		var f: float = float(notes[k])
		for i in step_n:
			var u := float(i) / float(step_n)
			phase += TAU * f / float(RATE)
			var env := (1.0 - u * 0.6) * minf(1.0, u * 18.0)
			data.encode_s16((k * step_n + i) * 2, int(clampf(sin(phase) * env * gain, -1.0, 1.0) * 32767.0))
	return _wav(data)

func _noise_burst(dur: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in n:
		var t := float(i) / float(RATE)
		var env := exp(-t * 14.0)
		var low := sin(TAU * 95.0 * t * exp(-t * 6.0))
		var s := clampf((rng.randf_range(-1.0, 1.0) * 0.55 + low * 0.65) * env * gain, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	return _wav(data)

func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

