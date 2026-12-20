extends Node

const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const LimboScript := preload("res://scripts/limbo.gd")
const CLIENT := 5

var _spawned: Array[Node] = []


func _script(source: String) -> GDScript:
	var s := GDScript.new()
	s.source_code = source
	s.reload()
	return s


func _make_dummy(source: String, group: String) -> Node2D:
	var n := Node2D.new()
	n.set_script(_script(source))
	add_child(n)
	if group != "":
		n.add_to_group(group)
	_spawned.append(n)
	return n


func _make_player() -> Node2D:
	return _make_dummy("extends Node2D\nvar match_damage_dealt := 0.0\n", "player")


func _make_enemy() -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.max_health = 1000000.0
	e.health = 1000000.0
	_spawned.append(e)
	return e


func _host() -> void:
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = true
	NetworkManager._dot_credit.clear()
	Enemy.dot_applier = 0


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	NetworkManager.is_host = false
	NetworkManager._dot_credit.clear()
	Enemy.dot_applier = 0
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _queued(peer_id: int, source: String) -> float:
	var row: Variant = (NetworkManager._dot_credit.get(peer_id, {}) as Dictionary).get(source)
	return 0.0 if row == null else float(row[0])


func _run(e: Node2D, method: String, seconds: float) -> void:
	for i in range(int(round(seconds / 0.1))):
		e.call(method, 0.1)


func test_poison_is_credited_to_the_player_who_applied_it() -> void:
	_host()
	var me: Node2D = _make_player()
	var e: Node2D = _make_enemy()
	Enemy.dot_applier = CLIENT
	e.apply_poison(30.0, 20.0, 10.0)
	Enemy.dot_applier = 0
	e.apply_poison(10.0, 20.0, 10.0)
	e.last_attacker_peer_id = 1
	_run(e, "_process_poison", 2.3)
	var mine: float = me.match_damage_dealt
	var theirs: float = _queued(CLIENT, "dot:zehir")
	assert(mine > 0.0 and absf(theirs - 3.0 * mine) <= 4.0, "pay, uygulanan hasara gore olmali: istemci %s host %s" % [theirs, mine])
	assert(is_equal_approx(theirs + mine, 1000000.0 - e.health), "toplam, verilen hasara esit olmali")
	_cleanup()


func test_burn_and_bleed_follow_their_owner_even_when_the_host_hit_last() -> void:
	_host()
	var me: Node2D = _make_player()
	var e: Node2D = _make_enemy()
	var cut: Node2D = _make_enemy()
	Enemy.dot_applier = CLIENT
	e.apply_burn(12.0, 3.0)
	cut.apply_bleed(2.0, 3, 10)
	Enemy.dot_applier = 0
	e.last_attacker_peer_id = 1
	cut.last_attacker_peer_id = 1
	_run(e, "_process_burn", 1.3)
	_run(cut, "_process_bleed", 0.2)
	assert(_queued(CLIENT, "dot:yanma") > 0.0, "yanma istemciye yazilmali")
	assert(_queued(CLIENT, "dot:kanama") > 0.0, "kanama istemciye yazilmali")
	assert(me.match_damage_dealt == 0.0, "host bu tiklerden pay almamali: %s" % me.match_damage_dealt)
	_cleanup()


func test_element_requests_keep_the_attacker_as_owner() -> void:
	_host()
	_make_player()
	var e: Node2D = _make_enemy()
	e.apply_element_host("poison", {"dps": 5.0, "cap": 20.0, "dur": 10.0, "stacks": 2, "quiet": true}, CLIENT)
	assert(e.get_poison_stack_count() == 2)
	assert(e._poison_stack_owner[0] == CLIENT and e._poison_stack_owner[1] == CLIENT)
	assert(Enemy.dot_applier == 0, "uygulayan bilgisi sizmamali")
	_cleanup()


func test_client_adds_the_credit_it_receives_from_the_host() -> void:
	var me: Node2D = _make_player()
	NetworkManager.apply_dot_credit({"dot:zehir": [25.0, 3], "dot:yanma": [-4.0, 1]})
	assert(is_equal_approx(me.match_damage_dealt, 25.0), "%s" % me.match_damage_dealt)
	_cleanup()


func test_poison_stacks_are_bounded() -> void:
	var e: Node2D = _make_enemy()
	for i in range(150):
		e.apply_poison(1.0, 200.0, 10.0)
	assert(e.get_poison_stack_count() == Enemy.POISON_HARD_CAP, "%d" % e.get_poison_stack_count())
	e._combo_amp({"what": "poison", "pct": 0.5})
	assert(e.get_poison_stack_count() == Enemy.POISON_HARD_CAP)
	var small: Node2D = _make_enemy()
	for i in range(Enemy.POISON_CHAIN_CAP - 1):
		small.apply_poison(1.0, 200.0, 10.0)
	for i in range(10):
		small._combo_amp({"what": "poison", "pct": 0.1})
	assert(small.get_poison_stack_count() == Enemy.POISON_CHAIN_CAP, "%d" % small.get_poison_stack_count())
	assert(small._poison_stack_owner.size() == small.get_poison_stack_count())
	_cleanup()


func test_summons_are_sheltered_while_their_owner_is_away() -> void:
	var owner_node: Node2D = _make_dummy("extends Node2D\nvar away := false\nfunc is_safe_zone_frozen() -> bool:\n\treturn away\n", "")
	var pet: Node2D = _make_dummy("extends Node2D\n", "")
	pet.set_meta(&"ally_owner", owner_node)
	assert(not LimboScript.ally_sheltered(pet))
	owner_node.away = true
	assert(LimboScript.ally_sheltered(pet), "sahibi dukkandayken yoldas hedef olmamali")
	var local_pet: Node2D = _make_dummy("extends Node2D\nvar owner_player: Node2D = null\n", "")
	local_pet.owner_player = owner_node
	assert(LimboScript.ally_sheltered(local_pet))
	var orphan: Node2D = _make_dummy("extends Node2D\n", "")
	assert(not LimboScript.ally_sheltered(orphan))
	_cleanup()
