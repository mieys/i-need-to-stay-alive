extends Node

## Cila planı madde 3: boss'lar host'a ve diğer oyunculara aynı davranır.
## 3a Gonca / Balkabağı nişanı kuklada predicted_velocity() kullanır; 3b Banshee / Uçan Şeytan istemci doğuşunda da içinden geçilir;
## 3c Ok / Büyü Kardeş'in devraldığı atılmada "dash" klibi olmadığı için "attack" oynar.

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const GoncaKit: GDScript = preload("res://scripts/gonca_boss.gd")
const PumpkinKit: GDScript = preload("res://scripts/pumpkin_boss.gd")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")


class YerelOyuncu:
	extends Node2D
	var velocity: Vector2 = Vector2.ZERO


func _cleanup() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for c: Node in get_children():
		if is_instance_valid(c):
			c.free()
	NetworkManager.is_multiplayer_active = false


func _spawner() -> Node:
	_cleanup()
	get_tree().current_scene = self
	var sp: Node = SpawnerScript.new()
	sp.name = "EnemySpawner"
	add_child(sp)
	sp.max_concurrent_enemies = 100000
	return sp


func _remote_player(net_velocity: Vector2) -> Node2D:
	var rp: Node2D = RemotePlayerScene.instantiate()
	add_child(rp)
	rp.global_position = Vector2(300, 0)
	rp.set("_network_velocity", net_velocity)
	rp.set("_network_time_since_update", 0.0)
	return rp


func test_seed_and_fireball_lead_a_remote_player() -> void:
	_cleanup()
	var rp: Node2D = _remote_player(Vector2(80, 0))
	var predicted: Vector2 = rp.call("predicted_velocity")
	assert(predicted.x > 0.0, "kukla hızı tahmin edilir: %s" % str(predicted))

	var gonca: RefCounted = GoncaKit.new()
	var seed_lead: Vector2 = gonca.call("_lead", rp)
	var wanted: Vector2 = (predicted * (GoncaKit.SEED_WINDUP + GoncaKit.SEED_FLIGHT)).limit_length(GoncaKit.SEED_LEAD_MAX)
	assert(seed_lead.is_equal_approx(wanted) and seed_lead.x > 0.0, "tohum kuklanın önüne atılır: %s" % str(seed_lead))

	var boss := Node2D.new()
	add_child(boss)
	var pumpkin: RefCounted = PumpkinKit.new()
	pumpkin.set("e", boss)
	var aim: Vector2 = pumpkin.call("_lead_point", rp)
	assert(aim.x > rp.global_position.x, "ateş topu kuklanın önüne nişanlanır: %s" % str(aim))
	_cleanup()


func test_lead_still_uses_velocity_for_the_local_player() -> void:
	_cleanup()
	var p := YerelOyuncu.new()
	add_child(p)
	p.velocity = Vector2(0, 60)
	var gonca: RefCounted = GoncaKit.new()
	var seed_lead: Vector2 = gonca.call("_lead", p)
	assert(seed_lead.y > 0.0, "yerel oyuncuda velocity okunur: %s" % str(seed_lead))
	_cleanup()


func test_client_spawned_bosses_let_players_pass_through() -> void:
	var sp: Node = _spawner()
	var expected: Dictionary = {"banshee1": true, "ucansetan1": true, "medusa1": false}
	var net_id := 888001
	for id: String in expected:
		sp._rpc_client_spawn_creature(id, Vector2(net_id % 10 * 400, 0), 15, true, net_id)
		var boss: Node = NetworkManager.find_enemy_by_net_id(net_id)
		assert(boss != null, "istemci bossu doğar: %s" % id)
		assert(boss.get("no_body_block") == expected[id], "%s içinden geçme: %s" % [id, str(boss.get("no_body_block"))])
		net_id += 1
	_cleanup()


func test_inherited_dash_uses_attack_clip_when_there_is_no_dash_clip() -> void:
	var expected: Dictionary = {"kardes_ok1": "attack", "kardes_buyu1": "attack", "kardes_kilic1": "dash"}
	var net_id := 889001
	for id: String in expected:
		var sp: Node = _spawner()
		var boss: Node = sp._spawn_creature(id, Vector2.ZERO, net_id)
		boss.add_to_group("boss")
		sp._setup_boss_enemy(boss, id, 10, 1)
		boss._init_abilities()
		var kit: RefCounted = boss._abilities._boss_kit
		kit.call("_start_move", Vector2.RIGHT, 200.0, 1150.0, 230.0, "kardes_cut", "dash")
		var clips: Dictionary = boss.special_textures
		assert(boss.get("_special_tex") == clips[expected[id]], "%s atılmada %s klibini oynar" % [id, expected[id]])
		net_id += 1
	_cleanup()
