extends Node

## Matthew R Plazma Yükü sesleri (2026-12-09): ulti açıkken 49 sn'lik döngü çalar, şarjla hafif yükselir; açılışta parça sesin ilk saniyesi;
## ulti boyunca yere kıvılcım sıçrar, her kıvılcım kendi ses parçasını çalar (görüntü + ses aynı düğüm), şarj arttıkça sıklaşır.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const SparksScript := preload("res://scripts/fx_matthew_ult_sparks.gd")
const GroundSparkScript := preload("res://scripts/fx_matthew_ground_spark.gd")
const ML := preload("res://scripts/matthew_lightning.gd")
const MATTHEW := 3

var _spawned: Array[Node] = []
var _prev_scene: Node = null
var _prev_char_id: int = 1
var _prev_character: int = 1


func _begin() -> void:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self


func _end() -> void:
	for c in get_children():
		if c.get_script() == GroundSparkScript:
			c.free()
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	NetworkManager.is_multiplayer_active = false
	if _prev_scene != null and is_instance_valid(_prev_scene) and _prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = _prev_scene


func _ground_sparks() -> Array:
	var out: Array = []
	for c in get_children():
		if c.get_script() == GroundSparkScript and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _run(node: Node, seconds: float, step: float = 1.0 / 60.0) -> void:
	var t: float = 0.0
	while t < seconds:
		node._process(step)
		for s in _ground_sparks():
			s._process(step)
		t += step


func test_more_charge_means_louder_loop_and_more_sparks() -> void:
	_begin()
	assert(SparksScript.loop_db(1.0) > SparksScript.loop_db(0.0), "şarjla döngü yükselmeli")
	assert(SparksScript.loop_db(1.0) - SparksScript.loop_db(0.0) <= 8.0, "yükseliş hafif olmalı")
	assert(SparksScript.spark_interval(1.0) < SparksScript.spark_interval(0.0) * 0.5, "şarjla kıvılcım sıklaşmalı")
	_end()


func test_active_node_loops_sound_and_spawns_ground_sparks_with_sound() -> void:
	_begin()
	var n := Node2D.new()
	n.set_script(SparksScript)
	add_child(n)
	_spawned.append(n)
	n.global_position = Vector2(500.0, 500.0)
	n.set("active", true)
	n.set("power", 1.0)
	var spawned_total: int = 0
	var t: float = 0.0
	while t < 3.0:
		var before: int = _ground_sparks().size()
		_run(n, 1.0 / 60.0)
		spawned_total += maxi(0, _ground_sparks().size() - before)
		t += 1.0 / 60.0
	var loop: AudioStreamPlayer2D = null
	for c in n.get_children():
		if c is AudioStreamPlayer2D:
			loop = c
	assert(loop != null and loop.playing, "ulti açıkken döngü çalmalı")
	assert((loop.stream as AudioStreamOggVorbis).loop, "döngü sesi kendini tekrar etmeli")
	assert(spawned_total >= 4, "tam şarjda 3 sn'de birkaç kıvılcım çıkmalı: %d" % spawned_total)
	var sparks: Array = _ground_sparks()
	assert(sparks.size() <= SparksScript.MAX_LIVE_SPARKS, "aynı anda kıvılcım sınırı")
	for s in sparks:
		var has_audio: bool = false
		for c in s.get_children():
			if c is AudioStreamPlayer2D and c.stream != null:
				has_audio = true
		assert(has_audio, "her kıvılcım kendi ses parçasını çalmalı")
		assert(s.global_position.distance_to(n.global_position) <= SparksScript.RADIUS_MAX + 1.0, "kıvılcım ayak çevresinde")
	n.set("active", false)
	_run(n, SparksScript.LOOP_FADE_OUT_SEC + 0.1)
	assert(not loop.playing, "ulti bitince döngü susmalı")
	var after: int = _ground_sparks().size()
	_run(n, 1.5)
	assert(_ground_sparks().size() <= after, "ulti bitince yeni kıvılcım çıkmamalı")
	_end()


func test_player_ult_drives_sparks_and_cast_plays_open_sound() -> void:
	_begin()
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = MATTHEW
	GameManager.selected_character = int(Characters.DEFS[MATTHEW]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p._skill_shield_dome()
	var sp: Node = p._matthew_ult_sparks
	assert(is_instance_valid(sp) and bool(sp.get("active")), "R açılınca kıvılcım düğümü açılmalı")
	p._matthew_ult_charge = ML.ULT_VISUAL_FULL_BONUS
	p._matthew_sync_ult_sparks()
	assert(is_equal_approx(float(sp.get("power")), 1.0), "şarj düğüme gitmeli")
	p._pop_matthew_dome(false, true)
	assert(not bool(sp.get("active")), "ulti bitince düğüm kapanmalı")
	var cast: PackedScene = load("res://scenes/fx_matthew_shield_cast.tscn")
	var st: SceneState = cast.get_state()
	var found: bool = false
	for i in st.get_node_property_count(0):
		if st.get_node_property_name(0, i) == "sound_path":
			found = str(st.get_node_property_value(0, i)) == "res://assets/audio/matthew/ulti_acilis.wav"
	assert(found, "açılış efekti parça sesin ilk saniyesini çalmalı")
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	_end()


func test_remote_puppet_follows_ult_state() -> void:
	_begin()
	var r: Node = RemotePlayerScene.instantiate()
	add_child(r)
	_spawned.append(r)
	r._apply_matthew_net_state([0, 0, 0, 7])
	r._process_matthew_remote(1.0 / 60.0)
	var sp: Node = r._matthew_ult_sparks
	assert(is_instance_valid(sp) and bool(sp.get("active")), "kuklada da ulti sesi/kıvılcımı açılmalı")
	assert(is_equal_approx(float(sp.get("power")), 0.7), "kukla şarjı ağdan almalı")
	r._apply_matthew_net_state([0, 0, 0, -1])
	r._process_matthew_remote(1.0 / 60.0)
	assert(not bool(sp.get("active")), "kuklada ulti bitince kapanmalı")
	_end()
