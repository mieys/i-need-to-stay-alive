extends "res://scripts/fx_burn_status.gd"

const LIFETIME := 3.0
const FADE_TIME := 0.3
const GROUP := &"demon_burn_fx"

var _left: float = LIFETIME


func _ready() -> void:
	var replaced := false
	for c: Node in get_parent().get_children():
		if c != self and not c.is_queued_for_deletion() and (c.is_in_group(GROUP) or c.is_in_group(&"enemy_burn_fx")):
			c.queue_free()
			replaced = true
	super._ready()
	remove_from_group(BURN_GROUP)
	add_to_group(GROUP)
	if replaced:
		_fire.play("burn")


func _budget_tick() -> void:
	_timer.wait_time = BUDGET_EVERY
	var flip: int = _read_host_flip()
	if flip != _host_flip:
		_host_flip = flip
		_place_flame()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	modulate.a = clampf(_left / FADE_TIME, 0.0, 1.0)
