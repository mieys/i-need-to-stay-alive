extends Node


const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const AM: GDScript = preload("res://scripts/arashi_math.gd")
const PM: GDScript = preload("res://scripts/pixie_math.gd")
const Tornado: GDScript = preload("res://scripts/arashi_tornado.gd")
const HortumSfx: GDScript = preload("res://scripts/hortum_sfx.gd")
const AudioBuses: GDScript = preload("res://scripts/audio_buses.gd")
const WarmList: GDScript = preload("res://scripts/fx_warmup_list.gd")

var _spawned: Array[Node] = []
var _heard: Array = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player(char_id: int) -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = char_id
	GameManager.selected_character = int(Characters.DEFS[char_id]["skill"])
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(3000.0, 3000.0)
	player.damage_bonus = 100.0
	player.max_health = 1000.0
	player.health = 1000.0
	player.item_shield_max = 1000.0
	player.item_shield_hp = 1000.0
	player.level = 20
	player.facing = "right"
	_heard.clear()
	if not get_tree().node_added.is_connected(_on_node):
		get_tree().node_added.connect(_on_node)
	return player


func _on_node(n: Node) -> void:
	if n is AudioStreamPlayer2D or n is AudioStreamPlayer:
		_note.call_deferred(n)


func _note(n: Variant) -> void:
	if is_instance_valid(n) and n.get("stream") != null:
		_heard.append([(n.get("stream") as Resource).resource_path, float(n.get("volume_db")), float(n.get("pitch_scale"))])


func _times(path: String) -> int:
	return _heard.filter(func(h: Array) -> bool: return h[0] == path).size()


func _ark(key: StringName) -> int:
	return _times(AM.sound_path(key))


func _enemy(at: Vector2) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = at
	e.set("speed", 0.0)
	e.max_health = 600000.0
	e.health = 600000.0
	_spawned.append(e)
	return e


func _phys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame


func _cleanup() -> void:
	if get_tree().node_added.is_connected(_on_node):
		get_tree().node_added.disconnect(_on_node)
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	await get_tree().process_frame


func test_files_exist_and_are_warmed() -> void:
	var paths: Array[String] = [PM.WISH_SOUND]
	paths.append_array(PM.SOUNDS)
	for key: StringName in AM.SOUNDS:
		paths.append(AM.sound_path(key))
	assert(paths.size() == 21, "21 ses: %d" % paths.size())
	for p: String in paths:
		var s: AudioStream = load(p) as AudioStream
		assert(s != null and s.get_length() > 0.1, "ses yok: %s" % p)
		assert(WarmList.PATHS.has(p), "ısınma listesinde yok: %s" % p)
	assert(PM.SOUND_DB.size() == PM.KINDS and PM.SOUNDS.size() == PM.KINDS, "ses başına dB")
	var loop: AudioStreamWAV = load(AM.sound_path(&"r_loop")) as AudioStreamWAV
	assert(loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and loop.loop_begin == 0 and loop.loop_end == 192000 and loop.mix_rate == 48000, "dikişsiz döngü")


func test_ground_combo_sounds() -> void:
	var player: Node = _make_player(AM.CHAR_ID)
	_enemy(player.global_position + Vector2(60.0, 0.0))
	_enemy(player.global_position + Vector2(75.0, 8.0))
	await _phys(2)
	player._ark_punch()
	await _phys(30)
	player._ark_punch()
	await _phys(30)
	player._ark_punch()
	await _phys(40)
	for key: StringName in [&"q1", &"q1_hit", &"q2", &"q2_hit", &"q3"]:
		assert(_ark(key) == 1, "%s bir kez: %d" % [key, _ark(key)])
	for h: Array in _heard:
		assert(not String(h[0]).contains("shaman_golem_q") and not String(h[0]).contains("q_savurma"), "eski ses çalmamalı: %s" % h[0])
		if h[0] == AM.sound_path(&"q3"):
			assert(is_equal_approx(h[1], 3.0) and h[2] >= 0.97 and h[2] <= 1.03, "alkış dB / perde: %s" % str(h))
	await _cleanup()


func test_air_strike_sounds() -> void:
	var player: Node = _make_player(AM.CHAR_ID)
	_enemy(player.global_position + Vector2(70.0, 0.0))
	_enemy(player.global_position + Vector2(80.0, 6.0))
	await _phys(2)
	await player._ark_flying_kick(Vector2.RIGHT)
	assert(_ark(&"kick") == 1 and _ark(&"kick_hit") == 1, "tekme ve ilk temas bir kez: %d %d" % [_ark(&"kick"), _ark(&"kick_hit")])
	await player._ark_spin_kick(Vector2.LEFT)
	assert(_ark(&"spin") == 1 and _ark(&"spin_hit") == 1, "dönen tekme: %d %d" % [_ark(&"spin"), _ark(&"spin_hit")])
	await player._ark_slam(Vector2.RIGHT)
	await _phys(2)
	assert(_ark(&"slam") == 1, "çarpma bir kez")
	assert(_times("res://assets/audio/skills/shaman_golem_q.wav") == 0, "çift darbe yok")
	await _cleanup()


func test_miss_has_no_hit_sound() -> void:
	var player: Node = _make_player(AM.CHAR_ID)
	await _phys(2)
	await player._ark_flying_kick(Vector2.RIGHT)
	await player._ark_spin_kick(Vector2.RIGHT)
	await _phys(2)
	assert(_ark(&"kick") == 1 and _ark(&"kick_hit") == 0 and _ark(&"spin_hit") == 0, "boşa vuruşta isabet sesi yok")
	await _cleanup()


func test_tornado_sounds() -> void:
	var player: Node = _make_player(AM.CHAR_ID)
	for i in 3:
		_enemy(player.global_position + Vector2(40.0 + 12.0 * i, 6.0 * i))
	await _phys(2)
	player._activate_skill3()
	await _phys(60)
	assert(_ark(&"r_start") == 1 and _ark(&"r_loop") == 1 and _ark(&"r_end") == 0, "başlangıç + döngü: %s" % str(_heard))
	var t: Node = Tornado.of(player)
	assert(int(t.call("count")) >= 2, "en az iki yaratık taşınıyor: %s" % t.call("count"))
	assert(_ark(&"r_land") == 0, "sürerken düşüş sesi yok")
	player._cancel_active_skill3_early()
	await _phys(int(AM.R_FALL_TIME * 60.0) + 12)
	assert(int(t.call("count")) == 0, "hepsi yere indi")
	assert(_ark(&"r_end") == 1 and _ark(&"r_land") == 1, "bitiş ve düşüş bir kez: %d %d" % [_ark(&"r_end"), _ark(&"r_land")])
	await _cleanup()


func test_remote_tornado_is_quieter() -> void:
	_make_player(AM.CHAR_ID)
	var rp: Node = RemotePlayerScene.instantiate()
	rp.set("char_id", AM.CHAR_ID)
	add_child(rp)
	_spawned.append(rp)
	await _phys(2)
	_heard.clear()
	rp.call("_apply_arashi_net_state", AM.NET_R_ON)
	rp.call("_apply_arashi_net_state", 0)
	await _phys(2)
	assert(_ark(&"r_start") == 1 and _ark(&"r_end") == 1, "uzakta birer kez")
	for h: Array in _heard:
		if h[0] == AM.sound_path(&"r_start"):
			assert(is_equal_approx(h[1], AudioBuses.remote_weapon_db()), "uzak ses kısık: %s" % h[1])
	await _cleanup()


func test_lyra_tornado_sound_unchanged() -> void:
	var s: AudioStreamPlayer2D = HortumSfx.new()
	add_child(s)
	assert(s.stream is AudioStreamOggVorbis and (s.stream as AudioStreamOggVorbis).loop, "Lyra kendi döngüsünü çalar")
	assert(is_equal_approx(float(s.get("base_db")), -14.0), "Lyra yüksekliği aynı")
	s.queue_free()
	await get_tree().process_frame


func test_pixie_sounds() -> void:
	var player: Node = _make_player(PM.CHAR_ID)
	await _phys(2)
	for kind in PM.KINDS:
		player.apply_pixie_buff(kind, 100.0, 1.0, true)
	await _phys(2)
	for kind in PM.KINDS:
		assert(_times(PM.SOUNDS[kind]) == PM.SOUNDS.count(PM.SOUNDS[kind]), "her dilekte ses bir kez: %s" % PM.SOUNDS[kind])
	for h: Array in _heard:
		var i: int = PM.SOUNDS.find(h[0])
		if i >= 0:
			assert(is_equal_approx(h[1], PM.SOUND_DB[i]), "ses başına dB: %s" % str(h))
	player._pixie_toggle_wish()
	await _phys(2)
	assert(_times(PM.WISH_SOUND) == 1, "küreler açılırken")
	player._pixie_toggle_wish()
	await _phys(2)
	assert(_times(PM.WISH_SOUND) == 1, "seçince açılış sesi tekrarlanmaz")
	await _cleanup()
