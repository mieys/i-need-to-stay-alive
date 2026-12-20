extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const LowHpScreen := preload("res://scripts/low_hp_screen.gd")
const FxWarmup := preload("res://scripts/fx_warmup.gd")

var _spawned: Array[Node] = []


func _cleanup() -> void:
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _make(hp: float) -> Array:
	NetworkManager.is_multiplayer_active = false
	GameManager.is_game_over = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	p.set_physics_process(false)
	p.max_health = 100.0
	p.health = hp
	var s: CanvasLayer = LowHpScreen.new()
	s.set("player", p)
	add_child(s)
	s.set_process(false)
	_spawned.append(p)
	_spawned.append(s)
	return [p, s]


func _run(s: Node, sec: float) -> int:
	var before: int = s.beats_played
	for i in int(sec * 60.0):
		s.tick(1.0 / 60.0)
	return s.beats_played - before


func test_curves_get_stronger_as_health_drops() -> void:
	assert(is_zero_approx(LowHpScreen.edge_for_ratio(0.30)), "%30'da vinyet yok")
	assert(is_zero_approx(LowHpScreen.wash_for_ratio(0.15)), "%15'te tüm ekran kızıllığı yok")
	assert(LowHpScreen.wash_for_ratio(0.08) > 0.0, "%8'de tüm ekran kızarır")
	var prev_bpm: float = 0.0
	var prev_edge: float = -1.0
	for r: float in [0.29, 0.24, 0.12, 0.06]:
		assert(LowHpScreen.bpm_for_ratio(r) > prev_bpm, "can düştükçe hız artar: %s" % r)
		assert(LowHpScreen.edge_for_ratio(r) > prev_edge, "can düştükçe vinyet artar: %s" % r)
		prev_bpm = LowHpScreen.bpm_for_ratio(r)
		prev_edge = LowHpScreen.edge_for_ratio(r)
	assert(is_equal_approx(LowHpScreen.bpm_for_ratio(0.0), LowHpScreen.BPM_MAX), "0'da taşmaz")


func test_beat_clips_fit_their_rate() -> void:
	for rate: float in [60.0, 92.0, 100.0, 117.0, 130.0]:
		var set_: Array[AudioStream] = LowHpScreen.beats_for_bpm(rate)
		assert(set_.size() == 3, "üç vuruş çeşidi")
		for st: AudioStream in set_:
			assert(st != null and st.get_length() > 0.2, "vuruş sesi dolu")
			assert(st.get_length() < 2.0 * 60.0 / rate, "iki oynatıcı yeter: %s" % rate)


func test_healthy_player_is_silent_and_clear() -> void:
	var a: Array = _make(100.0)
	assert(_run(a[1], 3.0) == 0, "tam canda kalp sesi yok")
	assert(not a[1].get_node("LowHpTint").visible, "tam canda tam ekran çizim yok")
	_cleanup()


func test_heart_speeds_up_and_stops_on_death() -> void:
	var a: Array = _make(25.0)
	var p: Node = a[0]
	var s: Node = a[1]
	_run(s, 2.0)
	var slow: int = _run(s, 10.0)
	p.health = 4.0
	_run(s, 2.0)
	var fast: int = _run(s, 10.0)
	assert(slow >= 11 and slow <= 14, "%%25 can ~74 bpm: %d" % slow)
	assert(fast >= 21 and fast <= 22, "%%4 can 130 bpm: %d" % fast)
	assert(s.get_node("LowHpTint").visible and is_equal_approx(s.wash, 1.0), "çok düşük canda tüm ekran kızıl")
	p.is_dead = true
	assert(_run(s, 2.0) == 0, "ölünce kalp durur")
	assert(s.get_node("LowHpTint").visible and is_equal_approx(s.death, 1.0), "ölüyken görüntü efekti yoğun kalır")
	p.is_dead = false
	p.health = 50.0
	_run(s, 3.0)
	assert(is_zero_approx(s.death) and not s.get_node("LowHpGrade").visible, "doğunca kalkar")
	_cleanup()


func test_rim_blinks_with_every_beat() -> void:
	for hp: float in [20.0, 4.0]:
		var a: Array = _make(hp)
		var s: Node = a[1]
		_run(s, 3.0)
		var beats: int = s.beats_played
		var peaks: int = 0
		var lit: bool = s.beat_pulse() > 0.5
		for i in 600:
			s.tick(1.0 / 60.0)
			var v: float = s.beat_pulse()
			if not lit and v > 0.9:
				lit = true
				peaks += 1
			elif lit and v < 0.1:
				lit = false
		assert(absi(peaks - (s.beats_played - beats)) <= 1, "her vuruşta bir yanıp sönme (can %s): %d / %d" % [hp, peaks, s.beats_played - beats])
		_cleanup()


func test_heart_keeps_beating_without_new_damage() -> void:
	var a: Array = _make(15.0)
	var s: Node = a[1]
	_run(s, 20.0)
	assert(_run(s, 10.0) > 0 and s.heart_gain >= 1.0, "hasar almadan da eşik altında kalp sürer")
	a[0].health = 31.0
	_run(s, 3.0)
	assert(_run(s, 3.0) == 0, "eşiğin üstünde susar")
	_cleanup()


func test_world_grade_follows_health_and_refreshes_screen() -> void:
	var a: Array = _make(100.0)
	var s: Node = a[1]
	var copy: BackBufferCopy = s.get_node("LowHpCopy")
	var grade: ColorRect = s.get_node("LowHpGrade")
	assert(copy.get_index() < grade.get_index() and grade.get_index() < s.get_node("LowHpTint").get_index(), "kopya, sonra solma, sonra kenar")
	_run(s, 1.0)
	assert(not copy.visible and not grade.visible, "tam canda ekran kopyası da yok")
	a[0].health = 17.5
	_run(s, 2.0)
	assert(copy.visible and grade.visible, "eşik altında dünya solar")
	assert(is_equal_approx((grade.material as ShaderMaterial).get_shader_parameter("edge"), 0.5), "yoğunluk canla artar")
	_cleanup()


func test_darkness_is_centred_on_the_character() -> void:
	var a: Array = _make(10.0)
	var p: Node2D = a[0]
	var s: Node = a[1]
	var mat: ShaderMaterial = (s.get_node("LowHpGrade") as ColorRect).material
	var size: Vector2 = (s.get_node("LowHpGrade") as ColorRect).size
	for pos: Vector2 in [Vector2(100.0, 80.0), Vector2(600.0, 300.0)]:
		p.global_position = pos
		_run(s, 0.1)
		var want: Vector2 = p.get_global_transform_with_canvas().origin / size
		assert((mat.get_shader_parameter("focus") as Vector2).is_equal_approx(want), "merkez karakteri izler: %s" % want)
	_cleanup()


func test_downed_keeps_heavy_grade_until_game_over() -> void:
	var a: Array = _make(100.0)
	var s: Node = a[1]
	a[0].is_downed = true
	a[0].is_dead = true
	_run(s, 3.0)
	var mat: ShaderMaterial = (s.get_node("LowHpGrade") as ColorRect).material
	assert(is_equal_approx(mat.get_shader_parameter("death"), 1.0) and is_equal_approx(s.edge, 1.0), "yerdeyken tam yoğun")
	assert((mat.get_shader_parameter("focus") as Vector2).is_equal_approx(Vector2(0.5, 0.5)), "ölüyken merkez ekranın ortası")
	GameManager.is_game_over = true
	_run(s, 3.0)
	assert(is_zero_approx(s.death) and not s.get_node("LowHpGrade").visible, "oyun bitince çekilir")
	GameManager.is_game_over = false
	a[0].is_downed = false
	a[0].is_dead = false
	_cleanup()


func test_heal_fades_out() -> void:
	var a: Array = _make(10.0)
	_run(a[1], 2.0)
	a[0].health = 90.0
	_run(a[1], 3.0)
	assert(_run(a[1], 3.0) == 0, "iyileşince kalp susar")
	assert(not a[1].get_node("LowHpTint").visible, "iyileşince ekran temizlenir")
	_cleanup()


func test_wired_in_main_and_warmed() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	assert(src.contains("LowHpScreenScript.new()"), "Main katmanı ekler")
	for sh: String in ["res://shaders/low_hp_grade.gdshader", "res://shaders/low_hp_screen.gdshader", "res://shaders/low_hp_screen_mul.gdshader"]:
		assert(FxWarmup.EXTRA_SHADERS.has(sh), "ilk düşük canda derleme takılması olmasın: %s" % sh)
