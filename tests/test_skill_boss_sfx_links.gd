extends Node

const PembeSfx := preload("res://scripts/pembe_sfx.gd")
const PembeMath := preload("res://scripts/pembe_math.gd")
const MinotaurMath := preload("res://scripts/minotaur_math.gd")
const UndergroundSound := preload("res://scripts/underground_sound.gd")
const WarmListScript := preload("res://scripts/fx_warmup_list.gd")


func _all_paths() -> Array[String]:
	var out: Array[String] = [PembeSfx.E_SHOT, PembeSfx.WALL_FORM, PembeSfx.R_BEAM, PembeSfx.R_CRACKLE, MinotaurMath.CHARGE_SFX, String(UndergroundSound.SOUNDS[&"growl_3"][0])]
	out.append_array(PembeSfx.Q_HITS)
	out.append_array(PembeSfx.Q_BREAKS)
	return out


func test_every_new_sound_loads_and_is_warmed() -> void:
	for p in _all_paths():
		assert(ResourceLoader.exists(p), "eksik ses: %s" % p)
		assert(load(p) is AudioStream, "ses değil: %s" % p)
		assert(WarmListScript.PATHS.has(p), "ısınma listesinde yok: %s" % p)


func test_r_beam_sound_matches_beam_duration() -> void:
	var s: AudioStream = load(PembeSfx.R_BEAM)
	assert(absf(s.get_length() - PembeMath.R_DURATION) < 0.05, "R sesi ışın süresine eşit olmalı: %.2f" % s.get_length())


func test_r_crackle_loops_for_whole_beam() -> void:
	var s: AudioStreamWAV = load(PembeSfx.R_CRACKLE)
	assert(s.loop_mode == AudioStreamWAV.LOOP_FORWARD, "çatırtı döngülü olmalı")
	assert(s.loop_end > int((s.get_length() - 0.05) * s.mix_rate), "döngü dosyanın sonuna kadar sürmeli: %d" % s.loop_end)
	var mid: float = PembeSfx.crackle_db(PembeMath.R_DURATION * 0.5)
	assert(is_equal_approx(mid, PembeSfx.R_CRACKLE_DB), "ulti ortasında tam ses: %.1f" % mid)
	assert(is_equal_approx(PembeSfx.crackle_db(s.get_length() + 0.5), PembeSfx.R_CRACKLE_DB), "döngü başa sardığında ses düşmez")
	assert(PembeSfx.crackle_db(0.0) < PembeSfx.R_CRACKLE_DB - 40.0, "yumuşak giriş")
	assert(PembeSfx.crackle_db(PembeMath.R_DURATION) < PembeSfx.R_CRACKLE_DB - 40.0, "ışınla birlikte söner")


func test_wall_form_sound_keeps_full_tail() -> void:
	var s: AudioStream = load(PembeSfx.WALL_FORM)
	assert(s.get_length() > 2.0, "uğultulu kuyruk kırpılmış: %.2f" % s.get_length())


func test_minotaur_charge_peak_fits_windup() -> void:
	var s: AudioStream = load(MinotaurMath.CHARGE_SFX)
	assert(MinotaurMath.CHARGE_SFX_PEAK <= MinotaurMath.WINDUP_TIME)
	assert(s.get_length() > MinotaurMath.CHARGE_SFX_PEAK + 1.0)


func test_wall_break_variants_are_split() -> void:
	assert(PembeSfx.Q_BREAKS.size() == 7)
	for p in PembeSfx.Q_BREAKS:
		var l: float = (load(p) as AudioStream).get_length()
		assert(l > 0.8 and l < 2.5, "kırılma parçası tek vuruş olmalı: %s %.2f" % [p, l])


func test_pick_avoids_immediate_repeat() -> void:
	var prev: String = ""
	for i in 40:
		var p: String = PembeSfx.pick(PembeSfx.Q_BREAKS)
		assert(p != prev, "aynı kırılma sesi art arda çalmamalı")
		prev = p


func test_break_variant_is_shared_and_never_repeats_for_next_wall() -> void:
	assert(PembeSfx.Q_BREAK_AUDIBLE.size() == PembeSfx.Q_BREAKS.size())
	for i in PembeSfx.Q_BREAKS.size():
		assert(PembeSfx.Q_BREAK_AUDIBLE[i] <= (load(PembeSfx.Q_BREAKS[i]) as AudioStream).get_length(), "duyulan süre dosyadan uzun olamaz")
	for id in 20:
		assert(PembeSfx.break_index(5, id) != PembeSfx.break_index(5, id + 1))


func test_wall_shards_rest_on_ground_until_break_sound_ends() -> void:
	for id in range(1, 8):
		var a: Node = NetworkManager.spawn_pembe_wall(self, 5, id, Vector2.RIGHT.rotated(id), Vector2(5000.0, 5000.0), 50.0, false, false)
		var b: Node = NetworkManager.spawn_pembe_wall(self, 5, id, Vector2.RIGHT.rotated(id), Vector2(5000.0, 5000.0), 50.0, false, false)
		for w: Node in [a, b]:
			w._process(PembeMath.WALL_TRAVEL + 0.01)
			w.shatter()
		var audible: float = PembeSfx.Q_BREAK_AUDIBLE[PembeSfx.break_index(5, id)]
		assert(absf(a._break_time - audible) <= audible * 0.05, "parça süresi = kırılma sesi: %s / %s" % [a._break_time, audible])
		assert(is_equal_approx(a._break_time, b._break_time), "iki istemcide aynı süre")
		assert(a._shards_land + PembeMath.WALL_BREAK_FLASH <= a._break_time * PembeMath.WALL_SHARD_LAND_K + 0.001, "parçalar sesin ilk %%70'inde yere iner: %s / %s" % [a._shards_land, a._break_time])
		assert(not a._glow.visible, "kırık duvarın zemin parıltısı çizilmez")
		assert(a._shards.size() >= 40 and a._shards.size() <= PembeMath.WALL_SHARD_MAX, "duvar çok parçaya ayrılır: %d" % a._shards.size())
		a._update_shards(a._shards_land + 0.5)
		var rest: PackedVector4Array = a._shard_ab.duplicate()
		a._update_shards(a._shards_land + 1.5)
		assert(rest == a._shard_ab, "yerdeki parça kaymaz")
		b._update_shards(b._shards_land + 0.5)
		assert(rest == b._shard_ab, "iki istemcide aynı saçılma")
		var back: int = 0
		for r: Rect2 in a._shard_rects:
			if (r.get_center() - a._center_art).dot(a.dir) < 0.0:
				back += 1
		assert(back >= int(a._shards.size() * 0.6), "parçaların çoğu duvarın arkasına düşer: %d / %d" % [back, a._shards.size()])
		a._process(a._break_time - 0.05)
		assert(not a.is_queued_for_deletion(), "ses sürerken parçalar yerde")
		a._process(0.1)
		assert(a.is_queued_for_deletion(), "ses bitince parçalar gider")
		b.queue_free()
