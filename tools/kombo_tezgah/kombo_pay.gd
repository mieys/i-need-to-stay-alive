extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const Combos: GDScript = preload("res://scripts/weapon_combos.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

var _spawned: Array = []
var _enemies: Array = []
var _saved_weapons: Array = []
var _dealt: float = 0.0
var _kills: int = 0
var _hp: float = 150.0
var _count: int = 24
var _secs: float = 5.0
var _rng := RandomNumberGenerator.new()


func _begin(keys: Array, combos_on: bool, base: Vector2) -> Node2D:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	GameManager.owned_weapons = []
	for k in keys:
		GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry(str(k), 1, 0))
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	p.global_position = base
	p.max_health = 1000000.0
	p.health = 1000000.0
	p.set("item_shield_max", 1000000.0)
	for k in keys:
		p.buy_weapon_copy(str(k), 1)
	if not combos_on:
		for i in range(p.owned_weapon_nodes.size()):
			var w: Node = p.owned_weapon_nodes[i]
			w.set_enchant((GameManager.owned_weapons[i] as Dictionary).get("enchant", {}), [])
	return p


func _spawn_enemy(base: Vector2) -> void:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	_spawned.append(e)
	_enemies.append(e)
	var ang: float = _rng.randf() * TAU
	e.global_position = base + Vector2.from_angle(ang) * _rng.randf_range(90.0, 200.0)
	e.max_health = _hp
	e.health = _hp


func _harvest(base: Vector2, respawn: bool) -> void:
	for e in _enemies.duplicate():
		var gone: bool = not is_instance_valid(e) or bool(e.get("is_dead"))
		if gone:
			_dealt += _hp
			_kills += 1
			_enemies.erase(e)
			if respawn:
				_spawn_enemy(base)
		elif not respawn:
			_dealt += maxf(0.0, _hp - float(e.health))


func _end() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	_enemies.clear()


func _fight(keys: Array, combos_on: bool, base: Vector2, sd: int) -> Dictionary:
	_rng.seed = sd
	seed(sd)
	_dealt = 0.0
	_kills = 0
	BalanceLogScript.reset()
	var p: Node2D = _begin(keys, combos_on, base)
	for i in range(_count):
		_spawn_enemy(base)
	await get_tree().physics_frame
	var live: int = 0
	for w in p.owned_weapon_nodes:
		var b: Node = w.get("enchant_behavior")
		if b != null and not (b.get("combos") as Array).is_empty():
			live += 1
	var t0: int = Time.get_ticks_msec()
	var worst: float = 0.0
	var frames: int = 0
	var last: int = Time.get_ticks_usec()
	while Time.get_ticks_msec() - t0 < int(_secs * 1000.0):
		await get_tree().physics_frame
		var now: int = Time.get_ticks_usec()
		worst = maxf(worst, float(now - last) / 1000.0)
		last = now
		frames += 1
		_harvest(base, true)
	_harvest(base, false)
	var util: Dictionary = BalanceLogScript.util_snapshot()
	var cdmg: float = 0.0
	for k in util:
		if str(k).begins_with("c:"):
			cdmg += float((util[k] as Dictionary).get("hasar", 0.0)) + float((util[k] as Dictionary).get("dot_hasar", 0.0))
	if OS.get_environment("KOMBO_DEBUG") != "":
		printerr("DEALT ", combos_on, " ", BalanceLogScript.dealt_snapshot(), " UTIL ", util)
	var el: float = float(Time.get_ticks_msec() - t0) / 1000.0
	var out := {"dealt": _dealt / el, "kills": float(_kills) / el, "worst": worst, "avg": el * 1000.0 / maxf(1.0, float(frames)), "live": live, "cnote": cdmg / el}
	_end()
	await get_tree().process_frame
	await get_tree().process_frame
	return out


func test_kombo_pay() -> void:
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	var rng_s: String = OS.get_environment("KOMBO_ARALIK")
	var lo: int = 1
	var hi: int = 210
	if rng_s.contains("-"):
		lo = int(rng_s.get_slice("-", 0))
		hi = int(rng_s.get_slice("-", 1))
	if OS.get_environment("KOMBO_SURE") != "":
		_secs = float(OS.get_environment("KOMBO_SURE"))
	if OS.get_environment("KOMBO_CAN") != "":
		_hp = float(OS.get_environment("KOMBO_CAN"))
	for n in range(lo, hi + 1):
		var r: Dictionary = Combos.row(n)
		var keys: Array = [str(r["a"]), str(r["b"])]
		var base: Vector2 = Vector2(4000.0 + float(n % 15) * 2500.0, 4000.0 + float(n / 15) * 2500.0)
		var off: Dictionary = await _fight(keys, false, base, 7000 + n)
		var on: Dictionary = await _fight(keys, true, base + Vector2(1200.0, 0.0), 7000 + n)
		printerr("KOMBO\t%d\t%s\t%s\t%.1f\t%.1f\t%.2f\t%.2f\t%.1f\t%.1f\t%.2f\t%.2f\t%d\t%.1f" % [n, keys[0], keys[1], off["dealt"], on["dealt"],
			off["kills"], on["kills"], off["worst"], on["worst"], off["avg"], on["avg"], int(on["live"]), on["cnote"]])
	GameManager.owned_weapons = _saved_weapons
