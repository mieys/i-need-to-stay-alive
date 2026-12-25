extends Node2D


const AudioBuses := preload("res://scripts/audio_buses.gd")

const SPIN: Array[AudioStream] = [
	preload("res://assets/audio/mincika/donus_1.wav"), preload("res://assets/audio/mincika/donus_2.wav"), preload("res://assets/audio/mincika/donus_3.wav"),
	preload("res://assets/audio/mincika/donus_4.wav"), preload("res://assets/audio/mincika/donus_5.wav"), preload("res://assets/audio/mincika/donus_6.wav")]
const IDLE: Array[AudioStream] = [
	preload("res://assets/audio/mincika/bosta_1.wav"), preload("res://assets/audio/mincika/bosta_2.wav"),
	preload("res://assets/audio/mincika/bosta_3.wav"), preload("res://assets/audio/mincika/bosta_4.wav")]
const SWING: Array[AudioStream] = [preload("res://assets/audio/mincika/savurus_1.wav"), preload("res://assets/audio/mincika/savurus_2.wav")]
const SWEEP: Array[AudioStream] = [preload("res://assets/audio/mincika/supurme.wav")]
const RING: Array[AudioStream] = [preload("res://assets/audio/mincika/halka.wav")]
const HIT: AudioStream = preload("res://assets/audio/mincika/vurus.wav")

const KINDS := {
	"spin": {"peak": 0.045, "span": 0.084, "db": -9.0},
	"swing": {"peak": 0.05, "span": 0.1, "db": -4.0},
	"sweep": {"peak": 0.15, "span": 0.34, "db": -4.0},
	"ring": {"peak": 0.11, "span": 0.22, "db": -2.0},
	"idle": {"peak": 0.12, "span": 0.224, "db": -17.0},
}
const STICK := 14.3
const SNAP := 0.05
const SPEED_REF := 1000.0
const PITCH_MIN := 0.6
const PITCH_MAX := 2.4
const BACK_DB := -3.0
const CALM_DB := -6.0
const HIT_DB := -7.0
const HIT_GAP_MS := 70
const HIT_PER_WINDOW := 3
const VOICES := 6
const HIT_VOICES := 3
const MIX_MAX := 0.025
const LATE_MAX := 0.06
const SWING_LEN := 0.11

var remote: bool = false
var idle_level: Callable = Callable()
var rim: Callable = Callable()
var on_play: Callable = Callable()
var compensate: bool = true

var _beats: Array = []
var _free_t: float = -1.0
var _free_speed: float = 1.0
var _voices: Array[AudioStreamPlayer2D] = []
var _hits: Array[AudioStreamPlayer2D] = []
var _next: int = 0
var _next_hit: int = 0
var _idle_voice: AudioStreamPlayer2D = null
var _idle_pass: int = -1000000000
var _latency: float = 0.0
var _serial: int = 0
var _hit_key: int = -1
var _hit_count: int = 0
var _hit_msec: int = -100000


func _ready() -> void:
	_latency = clampf(AudioServer.get_output_latency(), 0.0, 0.1)
	for i in VOICES:
		_voices.append(_voice(null))
	for i in HIT_VOICES:
		_hits.append(_voice(HIT))


func _voice(stream: AudioStream) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.max_distance = 900.0 if remote else 1500.0
	p.attenuation = 1.6 if remote else 1.0
	add_child(p)
	return p


static func passes(keys: Array, from: Array) -> Array:
	var out: Array = []
	var p: Array = from
	for b: Array in keys:
		var a0: float = float(p[3])
		var turn: float = float(b[3]) - a0
		var dur: float = float(b[0]) - float(p[0])
		if absf(turn) > 0.001 and dur > 0.001:
			var lo: float = minf(a0, a0 + turn)
			var n: int = ceili((lo - PI * 0.5) / PI)
			while PI * 0.5 + float(n) * PI < lo + absf(turn):
				var x: float = (PI * 0.5 + float(n) * PI - a0) / turn
				var u: float = x
				var rate: float = 1.0
				if str(b[6]) == "out":
					u = 1.0 - pow(maxf(0.0, 1.0 - x), 1.0 / 2.4)
					rate = 2.4 * pow(1.0 - u, 1.4)
				var w: float = absf(turn) / dur * rate
				if w > 6.0:
					out.append({"t": float(p[0]) + u * dur, "len": PI / w, "v": w * (lerpf(float(p[5]), float(b[5]), x) + STICK), "kind": "spin", "back": posmod(n, 2) == 1})
				n += 1
		p = b
	out.sort_custom(func(l: Dictionary, r: Dictionary) -> bool: return float(l["t"]) < float(r["t"]))
	return out


static func make_beats(keys: Array, from: Array, hits: Array) -> Array:
	var out: Array = passes(keys, from) if not from.is_empty() else []
	for h: Dictionary in hits:
		var span: float = float(h["span"])
		if span > 0.0:
			out.append({"t": float(h["t"]) + span * 0.5, "len": span, "v": SPEED_REF, "kind": "sweep" if str(h["kind"]) == "arc" else "ring", "back": false})
			continue
		var best: Dictionary = {}
		for b: Dictionary in out:
			if str(b["kind"]) == "spin" and absf(float(b["t"]) - float(h["t"])) <= SNAP and (best.is_empty() or absf(float(b["t"]) - float(h["t"])) < absf(float(best["t"]) - float(h["t"]))):
				best = b
		if best.is_empty():
			out.append({"t": float(h["t"]), "len": 0.1, "v": SPEED_REF, "kind": "swing", "back": false})
		else:
			best["kind"] = "swing"
			best["len"] = minf(float(best["len"]), SWING_LEN)
			best["back"] = false
	return out


func begin(keys: Array, from: Array, hits: Array) -> void:
	_serial += 1
	_free_t = -1.0
	_beats = make_beats(keys, from, hits)
	if _idle_voice != null:
		_idle_voice.stop()
		_idle_voice = null


func begin_free(hits: Array, speed: float) -> void:
	begin([], [], hits)
	_free_t = 0.0
	_free_speed = maxf(0.01, speed)


func _output_wait() -> float:
	return _latency + clampf(AudioServer.get_time_to_next_mix(), 0.0, MIX_MAX) if compensate else 0.0


func silence() -> void:
	_beats.clear()
	_free_t = -1.0


func free_step(delta: float) -> void:
	if _free_t < 0.0:
		return
	_free_t += delta * _free_speed
	attack_step(_free_t, _free_speed, 0.0)
	if _beats.is_empty():
		_free_t = -1.0


func attack_step(at: float, speed: float, wait: float) -> void:
	if _beats.is_empty():
		return
	var base: float = _output_wait()
	for i in range(_beats.size() - 1, -1, -1):
		var b: Dictionary = _beats[i]
		var kind: Dictionary = KINDS[b["kind"]]
		var pitch: float = clampf(float(kind["span"]) * speed / float(b["len"]), PITCH_MIN, PITCH_MAX)
		var remain: float = (float(b["t"]) - at) / speed + wait
		var late: float = base + float(kind["peak"]) / pitch - remain
		if late < 0.0:
			continue
		_beats.remove_at(i)
		var db: float = clampf(10.0 * log(maxf(1.0, float(b["v"]) * speed) / SPEED_REF) / log(10.0), -5.0, 4.0) if str(b["kind"]) == "spin" else 0.0
		_play(str(b["kind"]), pitch, late * pitch, db + (BACK_DB if bool(b["back"]) else 0.0), remain)


func idle_step(angle: float, dir: float, rate: float) -> void:
	var level: int = int(idle_level.call()) if idle_level.is_valid() else -1
	if level < 0:
		return
	var along: float = angle * dir
	var n: int = floori((along - PI * 0.5) / PI) + 1
	if n == _idle_pass:
		return
	var remain: float = (PI * 0.5 + float(n) * PI - along) / rate
	var pitch: float = clampf(float(KINDS["idle"]["span"]) * rate / PI, PITCH_MIN, PITCH_MAX)
	var late: float = _output_wait() + float(KINDS["idle"]["peak"]) / pitch - remain
	if late < 0.0:
		return
	_idle_pass = n
	var front: bool = (posmod(n, 2) == 0) == (dir > 0.0)
	_idle_voice = _play("idle", pitch, late * pitch, (0.0 if front else BACK_DB) + (0.0 if level > 0 else CALM_DB), remain)


func _play(kind: String, pitch: float, from: float, db: float, remain: float) -> AudioStreamPlayer2D:
	var peak: float = float(KINDS[kind]["peak"])
	if from > peak * 0.75:
		if kind == "spin" or kind == "idle" or from > peak + LATE_MAX * pitch:
			return null
		from = peak * 0.6
	var list: Array[AudioStream] = SPIN
	match kind:
		"idle": list = IDLE
		"swing": list = SWING
		"sweep": list = SWEEP
		"ring": list = RING
	var p: AudioStreamPlayer2D = _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = list[randi() % list.size()]
	p.pitch_scale = pitch
	p.volume_db = float(KINDS[kind]["db"]) + db + _remote_db()
	AudioBuses.route_rim_sound(p, rim.is_valid() and bool(rim.call()))
	p.play(from)
	if on_play.is_valid():
		on_play.call(kind, remain, (peak - from) / pitch, pitch)
	return p


func hit(window: int, big: bool) -> void:
	var key: int = _serial * 8 + window
	var now: int = Time.get_ticks_msec()
	if key != _hit_key:
		_hit_key = key
		_hit_count = 0
	elif _hit_count >= HIT_PER_WINDOW or now - _hit_msec < HIT_GAP_MS:
		return
	var p: AudioStreamPlayer2D = _hits[_next_hit]
	_next_hit = (_next_hit + 1) % _hits.size()
	p.pitch_scale = randf_range(0.96, 1.05) * (0.88 if big else 1.0)
	p.volume_db = HIT_DB + (2.0 if big else 0.0) - (5.0 if _hit_count > 0 else 0.0) + _remote_db()
	AudioBuses.route_rim_sound(p, rim.is_valid() and bool(rim.call()))
	p.play()
	_hit_count += 1
	_hit_msec = now
	if on_play.is_valid():
		on_play.call("hit", 0.0, 0.0, p.pitch_scale)


func _remote_db() -> float:
	return AudioBuses.remote_weapon_db() if remote else 0.0
