extends Node2D


const PetCatalog := preload("res://scripts/pet_catalog.gd")
const BossBarArtScript := preload("res://scripts/boss_bar_art.gd")
const SHEET := preload("res://assets/pets/baykus/baykus_goz.png")

const BASE_CRIT := 1.5
const OPEN_TIME := 0.12
const BLINK_EVERY := 1.9
const BLINK_TIME := 0.18
const FLASH_TIME := 0.2
const GAP := 7.0
const STEP := 3.0
const ELITE_BAR := 21.0
const SHUT := 0
const HALF := 1
const OPEN := 2
const BRIGHT := 3

var own: bool = false
var t: float = 0.0
var _flash: float = 0.0
var _y: float = INF
var _enemy: Node2D = null
var _eyes: Sprite2D = null


static func put(e: Node2D, is_own: bool) -> Node2D:
	if e == null or not is_instance_valid(e) or not "owl_mark" in e:
		return null
	var m: Node2D = e.owl_mark if is_instance_valid(e.owl_mark) else null
	if m == null:
		m = (load("res://scripts/baykus_isareti.gd") as GDScript).new()
		m.name = "BaykusIsareti"
		m._enemy = e
		e.owl_mark = m
		e.add_child(m)
	else:
		m.t = minf(m.t, OPEN_TIME)
	m.own = m.own or is_own
	return m


func _ready() -> void:
	z_index = 2
	_eyes = Sprite2D.new()
	_eyes.texture = SHEET
	_eyes.hframes = 4
	_eyes.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_eyes)
	_place()
	_eyes.frame = frame_at(t, _flash)


func _process(delta: float) -> void:
	t += delta
	_flash = maxf(0.0, _flash - delta)
	if t >= PetCatalog.BAYKUS_MARK_TIME or not is_instance_valid(_enemy) or _enemy.get("is_dead") == true:
		if is_instance_valid(_enemy) and _enemy.owl_mark == self:
			_enemy.owl_mark = null
		queue_free()
		return
	visible = _enemy.get("is_ability_invisible") != true and _enemy.get("is_retreating") != true
	_place()
	_eyes.frame = frame_at(t, _flash)


func _place() -> void:
	global_scale = Vector2.ONE * EntityScale.SIZE
	var top: float = _top()
	if not is_finite(_y) or absf(top - _y) > STEP:
		_y = top
	position = Vector2(_enemy._visual_bounds().get_center().x, roundf(_y - GAP + roundf(sin(t * 3.0))))


func _top() -> float:
	if _enemy.get("is_boss") == true:
		return float(_enemy.get_boss_marker_offset())
	if _enemy.get("is_elite") == true:
		return _enemy._visual_bounds().position.y - ELITE_BAR
	var head: Variant = BossBarArtScript.head_top_local(_enemy.get("frame_sprite") as Sprite2D)
	return float(head) if head != null else float(_enemy.get_overhead_bar_offset()) + 16.0


static func frame_at(at: float, flash: float) -> int:
	var left: float = PetCatalog.BAYKUS_MARK_TIME - at
	if at < OPEN_TIME * 0.5 or left < OPEN_TIME * 0.5:
		return SHUT
	if at < OPEN_TIME or left < OPEN_TIME:
		return HALF
	if flash > 0.0:
		return BRIGHT
	var b: float = absf(fposmod(at, BLINK_EVERY) - BLINK_EVERY * 0.5)
	if b < BLINK_TIME * 0.2:
		return SHUT
	return HALF if b < BLINK_TIME * 0.5 else OPEN


func flash() -> void:
	_flash = FLASH_TIME


func crit_extra(dealer: Node, amount: float) -> float:
	flash()
	var bonus: Variant = dealer.get("crit_damage_bonus") if dealer != null else null
	return amount * PetCatalog.BAYKUS_CRIT_DAMAGE / maxf(1.0, BASE_CRIT + (float(bonus) if bonus != null else 0.0))
