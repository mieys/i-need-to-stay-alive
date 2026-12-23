extends "res://scripts/house_hp_bar.gd"


const TOWER_W := 60
const FOE_W := 70

var _hp := Vector2.ONE
var _ward := Vector2.ZERO


func _init() -> void:
	world = true
	bar_w = TOWER_W


func _ready() -> void:
	super._ready()
	self_modulate.a = 1.0
	visible = true
	z_index = 5


func place_above(y: float) -> void:
	position = Vector2(-size.x * 0.5, y - size.y).round()


func set_health(hp: float, hp_max: float) -> void:
	_hp = Vector2(hp, hp_max)
	set_values(_hp.x, _hp.y, _ward.x, _ward.y)


func set_shield(value: float, value_max: float) -> void:
	_ward = Vector2(value, value_max)
	set_values(_hp.x, _hp.y, _ward.x, _ward.y)


func _draw() -> void:
	if not _shield_label.is_empty():
		_draw_bar(0, SHIELD_TEX, _shield_ratio, _shield_label)
	_draw_bar(BAR_H + BAR_GAP, HP_TEX, _ratio, _label)


func set_values(hp: float, hp_max: float, shield_value: float, shield_max: float) -> void:
	_ratio = clampf(hp / maxf(hp_max, 1.0), 0.0, 1.0)
	_shield_ratio = clampf(shield_value / maxf(shield_max, 1.0), 0.0, 1.0)
	_label = "%d / %d" % [ceili(hp), int(hp_max)]
	_shield_label = "%d" % floori(shield_value) if shield_max > 0.0 else ""
	queue_redraw()


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta)
		queue_redraw()
