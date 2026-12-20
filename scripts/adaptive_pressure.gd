extends RefCounted


const ENABLED := true

const SAMPLE_SECONDS := 0.5
const WINDOW_SECONDS := 30.0
const STEP_UP := 0.02
const STEP_DOWN := 0.08

const EARLY_LAST_TIER := 5
const EARLY_MAX := 1.10
const LATE_MAX := 1.25
const ENDLESS_MAX := 1.50
const DAMAGE_SHARE := 0.4

const EASY_MIN_HEALTH := 0.5
const EASY_MAX_STRAIN := 0.8
const EASY_MAX_CROWD := 0.85
const HARD_HEALTH := 0.25
const HARD_STRAIN := 2.0
const TAKEN_JUMP_LIMIT := 3.0

var value: float = 1.0

var _accum: float = 0.0
var _window: float = 0.0
var _lowest: float = 1.0
var _crowd_sum: float = 0.0
var _crowd_n: int = 0
var _strain: Dictionary = {}
var _last_taken: Dictionary = {}
var _was_down: Dictionary = {}


static func max_for(tier: int, endless: bool) -> float:
	if endless:
		return ENDLESS_MAX
	return EARLY_MAX if tier <= EARLY_LAST_TIER else LATE_MAX


static func damage_mult(pressure: float) -> float:
	return 1.0 + (pressure - 1.0) * DAMAGE_SHARE


static func window_step(lowest_health: float, strain: float, crowd: float) -> float:
	if lowest_health < HARD_HEALTH or strain >= HARD_STRAIN:
		return -STEP_DOWN
	if lowest_health >= EASY_MIN_HEALTH and strain <= EASY_MAX_STRAIN and crowd <= EASY_MAX_CROWD:
		return STEP_UP
	return 0.0


func due(delta: float) -> bool:
	_accum += delta
	return _accum >= SAMPLE_SECONDS


func sample(players: Array, crowd: float, tier: int, endless: bool) -> void:
	var elapsed: float = _accum
	_accum = 0.0
	var new_downs: int = 0
	var standing: int = 0
	for p: Dictionary in players:
		var id: Variant = p["id"]
		var down: bool = bool(p["down"])
		if down and not bool(_was_down.get(id, false)):
			new_downs += 1
		_was_down[id] = down
		var taken: float = float(p["taken"])
		var max_hp: float = maxf(float(p["max_hp"]), 1.0)
		var bars: float = (taken - float(_last_taken.get(id, taken))) / max_hp
		_last_taken[id] = taken
		if down:
			continue
		standing += 1
		_lowest = minf(_lowest, float(p["hp"]) / max_hp)
		if bars > 0.0 and bars <= TAKEN_JUMP_LIMIT:
			_strain[id] = float(_strain.get(id, 0.0)) + bars
	if new_downs > 0:
		_move(-STEP_DOWN * float(new_downs), tier, endless)
		_reset_window()
		return
	if standing == 0:
		return
	_window += elapsed
	_crowd_sum += crowd
	_crowd_n += 1
	if _window < WINDOW_SECONDS:
		return
	var worst: float = 0.0
	for id: Variant in _strain:
		worst = maxf(worst, float(_strain[id]))
	_move(window_step(_lowest, worst, _crowd_sum / float(_crowd_n)), tier, endless)
	_reset_window()


func restore(v: float) -> void:
	value = clampf(v, 1.0, ENDLESS_MAX)
	_reset_window()


func _move(step: float, tier: int, endless: bool) -> void:
	value = clampf(value + step, 1.0, max_for(tier, endless))


func _reset_window() -> void:
	_window = 0.0
	_lowest = 1.0
	_crowd_sum = 0.0
	_crowd_n = 0
	_strain.clear()
