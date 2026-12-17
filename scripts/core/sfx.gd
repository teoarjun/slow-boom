extends Node
## Small synthesised sounds, so the prototype needs no audio files.

const RATE := 22050
var _s := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _whoosh: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_s.boom = _make(1.5, func(t, n, st):
		st.lp = lerpf(st.lp, n, 0.28 * exp(-t * 2.6) + 0.015)
		return (st.lp * 2.2 + sin(TAU * 46.0 * t * (1.0 - t * 0.25)) * 0.7) * exp(-t * 3.2))
	_s.launch = _make(0.7, func(t, n, st):
		st.lp = lerpf(st.lp, n, 0.12 + t * 0.5)
		return st.lp * 1.3 * exp(-t * 4.0))
	_s.shot = _make(0.14, func(t, n, _st): return (n * 0.5 + sin(TAU * 420.0 * t)) * 0.5 * exp(-t * 34.0))
	_s.pop = _make(0.22, func(t, _n, _st): return sin(TAU * (320.0 + 1500.0 * t) * t) * exp(-t * 14.0) * 0.7)
	_s.star = _make(0.5, func(t, _n, _st): return (sin(TAU * 880.0 * t) + sin(TAU * 1320.0 * t)) * 0.3 * exp(-t * 6.0))
	_s.beep = _make(0.09, func(t, _n, _st): return sin(TAU * 1000.0 * t) * 0.4)
	_s.hurt = _make(0.2, func(t, _n, _st): return signf(sin(TAU * (200.0 - 500.0 * t) * t)) * 0.3 * exp(-t * 10.0))
	_s.win = _make(1.0, func(t, _n, _st):
		var f: float = [523.0, 659.0, 784.0, 1046.0][mini(int(t * 6.0), 3)]
		return sin(TAU * f * t) * 0.4 * (1.0 - t))
	_s.whoosh = _make(1.0, func(t, n, st):
		st.lp = lerpf(st.lp, n, 0.1)
		return st.lp * 0.9 * minf(1.0, minf(t, 1.0 - t) * 12.0))
	_s.whoosh.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_s.whoosh.loop_end = RATE
	for k in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_whoosh = AudioStreamPlayer.new()
	_whoosh.stream = _s.whoosh
	add_child(_whoosh)


func _make(length: float, f: Callable) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := int(length * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var st := {"lp": 0.0}
	for k in n:
		var v: float = f.call(float(k) / RATE, rng.randf_range(-1, 1), st)
		data.encode_s16(k * 2, int(clampf(v, -1, 1) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w


func play(id: String, db := 0.0, pitch := 1.0) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _s[id]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func whoosh(on: bool) -> void:
	if on:
		_whoosh.play()
	else:
		_whoosh.stop()
