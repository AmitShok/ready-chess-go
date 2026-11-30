extends SceneTree
## Designs Ready Chess Go's sounds and bakes 16-bit mono WAVs to assets/audio/.
## Deterministic (fixed seeds), so a rebuild gives identical files.
##   godot --headless --path <project> --script tools/build_sfx.gd
##
## Wooden pieces on stone use modal synthesis: a short excitation rings a few
## inharmonic, exponentially damped sine modes. Bells use the classic church
## bell partials (hum, prime, tierce, quint, nominal...) with the low ones
## ringing longest. Loops (ambience, dirge) are crossfaded end-to-start so they
## repeat without a seam.

const RATE := 44100
const OUT := "res://assets/audio/"

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	rng.seed = 1
	_save(_lift(), "lift")
	for v in 3:
		rng.seed = 100 + v
		_save(_land(v), "land_%d" % v)
	rng.seed = 200
	_save(_capture(), "capture")
	_save(_fall(), "fall")
	_save(_bell(196.0, 2.6, 0.9), "bell_ready")
	_save(_bell(246.9, 2.6, 0.9), "bell_chess")
	_save(_bell(392.0, 3.2, 1.0), "bell_go")
	_save(_toll(), "toll")
	_save(_charge(), "charge")
	_save(_hand(), "hand")
	_save(_promote(), "promote")
	_save(_heartbeat(), "heartbeat")
	_save(_check(), "check")
	_save(_tick(), "tick")
	_save(_select(), "select")
	_save(_ride(), "ride")
	_save(_coin(), "coin")
	_save(_gem(), "gem")
	_save(_buzz(), "buzz")
	_save(_shift(), "shift")
	_save(_buy(), "buy")
	rng.seed = 300
	_save(_loop(_amb_crypt(16.0), 1.5), "amb_crypt")
	rng.seed = 400
	_save(_loop(_dirge(), 2.0), "music_dirge")
	print("sfx baked")
	quit()


# --- Building blocks ------------------------------------------------------------

func _buffer(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


func _mix(dst: PackedFloat32Array, src: PackedFloat32Array, at: float, gain: float = 1.0) -> void:
	var o := int(at * RATE)
	for i in src.size():
		if o + i < dst.size():
			dst[o + i] += src[i] * gain


## Modal strike: modes = [[freq, decay_s, amp], ...]
func _modes(modes: Array, length: float, jitter: float = 0.0) -> PackedFloat32Array:
	var out := _buffer(length)
	for m in modes:
		var f: float = m[0] * (1.0 + rng.randf_range(-jitter, jitter))
		var ph := rng.randf() * TAU
		var dec: float = m[1]
		var amp: float = m[2]
		for i in out.size():
			var t := float(i) / RATE
			out[i] += sin(TAU * f * t + ph) * amp * exp(-t / dec)
	return out


func _noise(length: float, decay: float, lowpass: float = 1.0, attack: float = 0.0) -> PackedFloat32Array:
	var out := _buffer(length)
	var y := 0.0
	for i in out.size():
		var t := float(i) / RATE
		y += (rng.randf_range(-1.0, 1.0) - y) * lowpass
		var env := exp(-t / decay)
		if attack > 0.0:
			env *= minf(1.0, t / attack)
		out[i] = y * env
	return out


func _thump(f0: float, f1: float, decay: float, length: float) -> PackedFloat32Array:
	var out := _buffer(length)
	var ph := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var f := f1 + (f0 - f1) * exp(-t / (decay * 0.5))
		ph += TAU * f / RATE
		out[i] = sin(ph) * exp(-t / decay)
	return out


func _lowpass(buf: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var y := 0.0
	for i in buf.size():
		y += (buf[i] - y) * k
		buf[i] = y
	return buf


func _highpass(buf: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var y := 0.0
	for i in buf.size():
		y += (buf[i] - y) * k
		buf[i] = buf[i] - y
	return buf


func _normalize(buf: PackedFloat32Array, peak: float = 0.9) -> PackedFloat32Array:
	var m := 0.0001
	for s in buf:
		m = maxf(m, absf(s))
	for i in buf.size():
		buf[i] = buf[i] / m * peak
	return buf


func _fade(buf: PackedFloat32Array, fin: float, fout: float) -> PackedFloat32Array:
	var a := int(fin * RATE)
	var b := int(fout * RATE)
	for i in buf.size():
		var g := 1.0
		if i < a:
			g = float(i) / a
		if i > buf.size() - b:
			g = minf(g, float(buf.size() - i) / b)
		buf[i] *= g
	return buf


## Crossfades the last `xf` seconds into the start so the buffer loops cleanly.
func _loop(buf: PackedFloat32Array, xf: float) -> PackedFloat32Array:
	var n := int(xf * RATE)
	var out := PackedFloat32Array()
	out.resize(buf.size() - n)
	for i in out.size():
		out[i] = buf[i]
	for i in n:
		var t := float(i) / n
		out[i] = buf[i] * t + buf[out.size() + i] * (1.0 - t)
	return out


func _save(buf: PackedFloat32Array, name: String) -> void:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	var err := wav.save_to_wav(ProjectSettings.globalize_path(OUT + name + ".wav"))
	if err != OK:
		push_error("could not save %s (%d)" % [name, err])


# --- Pieces on the board ----------------------------------------------------------

## Lifting a piece: a soft felt scrape off the stone.
func _lift() -> PackedFloat32Array:
	var b := _highpass(_noise(0.09, 0.03, 0.5, 0.01), 0.2)
	return _normalize(b, 0.35)


## Setting a piece down: hollow wood knocking on marble.
func _land(v: int) -> PackedFloat32Array:
	var base := 520.0 + v * 70.0
	var b := _modes([[base, 0.05, 0.6], [base * 2.3, 0.03, 0.35], [base * 3.9, 0.018, 0.2], [base * 6.1, 0.01, 0.1]], 0.25, 0.03)
	_mix(b, _thump(190.0, 90.0, 0.05, 0.2), 0.0, 0.7)
	_mix(b, _lowpass(_noise(0.04, 0.008, 0.6), 0.5), 0.0, 0.4)
	return _normalize(b, 0.8)


## Captured: a hard crack, a heavier piece slamming down, splinters.
func _capture() -> PackedFloat32Array:
	var b := _buffer(0.9)
	_mix(b, _modes([[340.0, 0.12, 0.7], [910.0, 0.06, 0.5], [1630.0, 0.03, 0.4], [2700.0, 0.02, 0.3]], 0.5, 0.02), 0.0)
	_mix(b, _thump(140.0, 45.0, 0.22, 0.8), 0.0, 1.1)
	_mix(b, _noise(0.5, 0.09, 0.85), 0.0, 0.7)
	for k in 6:
		_mix(b, _modes([[rng.randf_range(1800, 3600), 0.015, 0.3]], 0.05), 0.08 + k * rng.randf_range(0.03, 0.07), 0.6)
	return _normalize(b, 0.95)


## Falling into the abyss: a long falling howl that fades into the dark.
func _fall() -> PackedFloat32Array:
	var b := _buffer(1.8)
	var ph := 0.0
	var y := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := 620.0 * exp(-t * 1.6) + 50.0
		ph += TAU * f / RATE
		y += (rng.randf_range(-1.0, 1.0) - y) * 0.08
		b[i] = (sin(ph) * 0.4 + y * 1.6) * exp(-t * 1.4) * minf(1.0, t / 0.05)
	return _normalize(b, 0.7)


# --- Bells -------------------------------------------------------------------------

## A cast bronze bell: partial ratios hum 0.5, prime 1, tierce 1.19, quint 1.5,
## nominal 2, then the upper partials; low partials ring longest.
func _bell(f: float, length: float, bright: float) -> PackedFloat32Array:
	var b := _modes([
		[f * 0.5, length * 0.9, 0.45],
		[f, length * 0.7, 0.6],
		[f * 1.19, length * 0.55, 0.35],
		[f * 1.5, length * 0.45, 0.25],
		[f * 2.0, length * 0.35, 0.4 * bright],
		[f * 2.52, length * 0.22, 0.2 * bright],
		[f * 2.71, length * 0.18, 0.16 * bright],
		[f * 3.33, length * 0.12, 0.12 * bright],
		[f * 4.2, length * 0.07, 0.08 * bright],
	], length, 0.003)
	_mix(b, _highpass(_noise(0.03, 0.006, 0.9), 0.3), 0.0, 0.3)
	return _normalize(_fade(b, 0.002, 0.3), 0.75)


## The Queen's Line warning: one deep, slow toll, slightly out of tune.
func _toll() -> PackedFloat32Array:
	var b := _bell(110.0, 3.5, 0.6)
	_mix(b, _bell(110.0 * 1.012, 3.2, 0.4), 0.0, 0.4)
	return _normalize(b, 0.8)


## Check! A sharp iron clang.
func _check() -> PackedFloat32Array:
	var b := _modes([[880.0, 0.25, 0.6], [1320.0 * 1.03, 0.18, 0.4], [2310.0, 0.1, 0.3], [3500.0, 0.05, 0.2]], 0.6, 0.0)
	return _normalize(b, 0.6)


# --- Threats ------------------------------------------------------------------------

## The black queen tearing across the board: rising rush, then a deep rumble.
func _charge() -> PackedFloat32Array:
	var b := _buffer(1.1)
	var y := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var k := 0.02 + 0.5 * exp(-pow((t - 0.35) / 0.18, 2.0))
		y += (rng.randf_range(-1.0, 1.0) - y) * k
		ph += TAU * (55.0 + 25.0 * sin(t * 9.0)) / RATE
		var env := exp(-pow((t - 0.35) / 0.3, 2.0))
		b[i] = (y * 1.2 + sin(ph) * 0.5) * env
	return _normalize(b, 0.85)


## The Hand: a deep groan of air and a creaking joint as it closes.
func _hand() -> PackedFloat32Array:
	var b := _buffer(2.6)
	var ph := 0.0
	var y := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (38.0 + 6.0 * sin(t * 1.3)) / RATE
		y += (rng.randf_range(-1.0, 1.0) - y) * 0.015
		b[i] = (sin(ph) * 0.6 + sin(ph * 1.5) * 0.25 + y * 3.0) * minf(1.0, t / 0.4) * exp(-maxf(0.0, t - 1.4) * 2.0)
	# knuckle creaks
	for k in 7:
		var at := 0.7 + k * 0.06 + rng.randf() * 0.03
		_mix(b, _modes([[rng.randf_range(300, 520), 0.02, 0.5], [rng.randf_range(900, 1400), 0.012, 0.3]], 0.05), at, 0.5)
	return _normalize(b, 0.85)


func _heartbeat() -> PackedFloat32Array:
	var b := _buffer(0.6)
	_mix(b, _thump(70.0, 40.0, 0.07, 0.25), 0.0, 1.0)
	_mix(b, _thump(62.0, 38.0, 0.08, 0.25), 0.2, 0.75)
	return _normalize(_lowpass(b, 0.3), 0.9)


## Riding a broken slab over the abyss: a low stone grind.
func _ride() -> PackedFloat32Array:
	var b := _lowpass(_noise(0.4, 0.15, 0.2, 0.03), 0.4)
	return _normalize(b, 0.4)


# --- Rewards and interface -----------------------------------------------------------

## Promotion: bells rising through a minor arpeggio, then a bright nominal.
func _promote() -> PackedFloat32Array:
	var b := _buffer(2.4)
	var notes := [440.0, 523.25, 659.25, 880.0]
	for i in notes.size():
		_mix(b, _bell(notes[i], 1.6, 1.0), i * 0.11, 0.55)
	return _normalize(b, 0.8)


func _tick() -> PackedFloat32Array:
	return _normalize(_modes([[1900.0, 0.012, 0.5], [3100.0, 0.008, 0.3]], 0.05), 0.35)


func _select() -> PackedFloat32Array:
	var b := _modes([[700.0, 0.04, 0.6], [1610.0, 0.025, 0.3]], 0.15)
	_mix(b, _thump(220.0, 120.0, 0.03, 0.1), 0.0, 0.4)
	return _normalize(b, 0.55)


# --- Coins, the shop and the modes ---------------------------------------------------

## A coin: two quick bright metal pings, a fourth apart.
func _coin() -> PackedFloat32Array:
	var b := _buffer(0.45)
	_mix(b, _modes([[1760.0, 0.09, 0.6], [4420.0, 0.04, 0.25]], 0.3), 0.0, 0.8)
	_mix(b, _modes([[2349.0, 0.14, 0.6], [5900.0, 0.05, 0.2]], 0.35), 0.07, 0.9)
	return _normalize(b, 0.55)


## A gem: a little glassy arpeggio.
func _gem() -> PackedFloat32Array:
	var b := _buffer(0.8)
	for i in 4:
		_mix(b, _modes([[1318.5 * pow(1.26, i), 0.18, 0.6], [2637.0 * pow(1.26, i), 0.08, 0.3]], 0.5), i * 0.06, 0.6)
	return _normalize(b, 0.6)


## Illegal move (Hard mode): a harsh low buzz, like a wrong answer.
func _buzz() -> PackedFloat32Array:
	var b := _buffer(0.45)
	var ph := 0.0
	var ph2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * 98.0 / RATE
		ph2 += TAU * 104.0 / RATE
		var saw := (fmod(ph / TAU, 1.0) * 2.0 - 1.0) + (fmod(ph2 / TAU, 1.0) * 2.0 - 1.0)
		b[i] = saw * 0.5 * minf(1.0, t / 0.01) * (1.0 - smoothstep(0.3, 0.45, t))
	return _normalize(_lowpass(b, 0.35), 0.6)


## Shifting: the piece melts into another. A rising swell into a bell.
func _shift() -> PackedFloat32Array:
	var b := _buffer(1.4)
	var y := 0.0
	for i in int(0.5 * RATE):
		var t := float(i) / RATE
		y += (rng.randf_range(-1.0, 1.0) - y) * (0.02 + t * 0.5)
		b[i] = y * 1.5 * (t / 0.5)
	_mix(b, _bell(523.25, 1.0, 1.0), 0.45, 0.6)
	_mix(b, _bell(783.99, 0.8, 0.8), 0.5, 0.4)
	return _normalize(b, 0.7)


## Buying something in the shop: coins poured out, then a soft thud.
func _buy() -> PackedFloat32Array:
	var b := _buffer(0.7)
	for k in 6:
		_mix(b, _modes([[rng.randf_range(2200, 3400), 0.05, 0.5]], 0.1), k * 0.045 + rng.randf() * 0.02, 0.5)
	_mix(b, _thump(160.0, 70.0, 0.08, 0.3), 0.3, 0.7)
	return _normalize(b, 0.6)


# --- Ambience and music ----------------------------------------------------------------

## The crypt under the board: cold wind, a low drone, far-off bells now and then.
func _amb_crypt(length: float) -> PackedFloat32Array:
	var b := _buffer(length)
	var y := 0.0
	var y2 := 0.0
	var ph := 0.0
	var ph2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		y += (rng.randf_range(-1.0, 1.0) - y) * (0.01 + 0.012 * (0.5 + 0.5 * sin(t * 0.7)))
		y2 += (y - y2) * 0.05
		ph += TAU * 55.0 / RATE
		ph2 += TAU * 55.4 / RATE
		var gust := 0.6 + 0.4 * sin(t * TAU / length * 2.0)
		b[i] = y2 * 4.0 * gust + (sin(ph) + sin(ph2)) * 0.06 + sin(ph * 1.5) * 0.02
	for at in [2.1, 7.4, 11.8]:
		_mix(b, _bell(rng.randf_range(150.0, 180.0), 3.0, 0.4), at, 0.08)
	return _normalize(b, 0.6)


## A slow funeral dirge in A minor on a reedy organ: Am, F, Dm, E.
func _dirge() -> PackedFloat32Array:
	var chords := [
		[110.0, 220.0, 261.63, 329.63],
		[87.31, 174.61, 220.0, 261.63],
		[73.42, 146.83, 174.61, 220.0],
		[82.41, 164.81, 207.65, 246.94],
	]
	var bar := 4.0
	var b := _buffer(bar * chords.size() + 2.0)
	for c in chords.size():
		for f in chords[c]:
			var note := _organ(f, bar + 1.2)
			_mix(b, note, c * bar, 0.22)
	# a lonely melody on top
	var melody := [[0.0, 659.25], [2.0, 587.33], [4.0, 523.25], [6.0, 440.0], [8.0, 587.33], [10.0, 523.25], [12.0, 493.88], [14.0, 415.3]]
	for m in melody:
		_mix(b, _organ(m[1], 2.2, 0.6), m[0], 0.12)
	return _normalize(_lowpass(b, 0.25), 0.7)


func _organ(f: float, length: float, bright := 0.35) -> PackedFloat32Array:
	var out := _buffer(length)
	var ph := rng.randf() * TAU
	for i in out.size():
		var t := float(i) / RATE
		ph += TAU * f * (1.0 + 0.002 * sin(t * 5.0)) / RATE
		var s := sin(ph) + sin(ph * 2.0) * 0.5 * bright + sin(ph * 3.0) * 0.3 * bright + sin(ph * 4.0) * 0.15 * bright
		var env := minf(1.0, t / 0.35) * minf(1.0, (length - t) / 0.8)
		out[i] = s * env
	return out
