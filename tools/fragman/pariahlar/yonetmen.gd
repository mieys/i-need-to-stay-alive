extends "res://scripts/showcase_director.gd"

signal yetenek(slot: String)

var sureler: Dictionary = {}
var hareketler: Dictionary = {}
var bitti: bool = false


func _next(step: int) -> void:
	var once: int = _step
	super._next(step)
	if step == 2:
		_cfg = _cfg.duplicate()
		_cfg["yakin"] = 0.0
		_cfg.erase("yer")
		if sureler.has(slots[_slot_i]):
			_cfg["sure"] = float(sureler[slots[_slot_i]])
		if hareketler.has(slots[_slot_i]):
			_cfg["hareket"] = str(hareketler[slots[_slot_i]])
	elif step == 4 and once == 3:
		yetenek.emit(str(slots[_slot_i]))
	elif step == 6:
		bitti = true


func _apply_scene() -> void:
	if _scene_done:
		return
	_scene_done = true
	if is_instance_valid(ally):
		ally.call("appear", true)


func _tick_char() -> void:
	if bitti:
		_move = Vector2.ZERO
		return
	super._tick_char()


func _aim_dir() -> Vector2:
	var en: Node2D = null
	var uzak: float = INF
	for e: Node2D in foes.call("live"):
		var d: Vector2 = EnemyAim.point(e) - player.global_position
		if d.x > 0.0 and absf(d.y) <= d.x * 0.6 and d.length() < uzak:
			uzak = d.length()
			en = e
	if en == null:
		return face_dir
	return (EnemyAim.point(en) - player.global_position).normalized()
