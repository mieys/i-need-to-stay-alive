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


func _run(s: Node, sec: float, fighting: bool = true) -> int:
	var before: int = s.beats_played
	for i in int(sec * 60.0):
		if fighting:
			s._since_hit = 0.0
		s.tick(1.0 / 60.0)
	return s.beats_played - before


func test_curves_get_stronger_as_health_drops() -> void:
	assert(is_zero_approx(LowHpScreen.edge_for_ratio(0.25)), "%25'te vinyet yok")
	assert(is_zero_approx(LowHpScreen.wash_for_ratio(0.15)), "%15'te tüm ekran kızıllığı yok")
	assert(LowHpScreen.wash_for_ratio(0.08) > 0.0, "%8'de tüm ekran kızarır")
	var prev_bpm: float = 0.0
	var prev_edge: float = -1.0
	for r: float in [0.24, 0.18, 0.12, 0.06]:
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
	var a: Array = _make(20.0)
	var p: Node = a[0]
	var s: Node = a[1]
	_run(s, 2.0)
	var slow: int = _run(s, 10.0)
	p.health = 4.0
	_run(s, 2.0)
	var fast: int = _run(s, 10.0)
	assert(slow >= 11 and slow <= 14, "%%20 can ~77 bpm: %d" % slow)
	assert(fast >= 21 and fast <= 22, "%%4 can 130 bpm: %d" % fast)
	assert(s.get_node("LowHpTint").visible and is_equal_approx(s.wash, 1.0), "çok düşük canda tüm ekran kızıl")
	p.is_dead = true
	assert(_run(s, 2.0) == 0, "ölünce kalp durur")
	assert(not s.get_node("LowHpTint").visible, "ölünce kızıllık çekilir")
	p.is_dead = false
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
			s._since_hit = 0.0
			s.tick(1.0 / 60.0)
			var v: float = s.beat_pulse()
			if not lit and v > 0.9:
				lit = true
				peaks += 1
			elif lit and v < 0.1:
				lit = false
		assert(absi(peaks - (s.beats_played - beats)) <= 1, "her vuruşta bir yanıp sönme (can %s): %d / %d" % [hp, peaks, s.beats_played - beats])
		_cleanup()


func test_heart_calms_without_damage_and_returns_on_hit() -> void:
	var a: Array = _make(15.0)
	var s: Node = a[1]
	assert(_run(s, 5.0, false) > 0, "can düşünce kalp atar")
	_run(s, 5.0, false)
	assert(_run(s, 10.0, false) == 0, "hasar almadan az canla gezerken susar")
	a[0].health = 15.5
	assert(_run(s, 2.0, false) == 0, "can yenilenmesi kalbi başlatmaz")
	a[0].health = 13.0
	assert(_run(s, 2.0, false) == 0, "küçük hasar kalbi başlatmaz")
	a[0].health = 9.0
	assert(_run(s, 3.0, false) > 0, "yeni hasarda geri gelir")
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
	for sh: String in ["res://shaders/low_hp_screen.gdshader", "res://shaders/low_hp_screen_mul.gdshader"]:
		assert(FxWarmup.EXTRA_SHADERS.has(sh), "ilk düşük canda derleme takılması olmasın: %s" % sh)
