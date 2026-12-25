extends Node

const PembeSfx := preload("res://scripts/pembe_sfx.gd")
const PembeMath := preload("res://scripts/pembe_math.gd")
const MinotaurMath := preload("res://scripts/minotaur_math.gd")
const UndergroundSound := preload("res://scripts/underground_sound.gd")
const WarmListScript := preload("res://scripts/fx_warmup_list.gd")
const CreatureDeathSound := preload("res://scripts/creature_death_sound.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")
const BossSfx := preload("res://scripts/boss_sfx.gd")
const PumpkinBoss := preload("res://scripts/pumpkin_boss.gd")
const MinotaurSteps := preload("res://scripts/minotaur_steps.gd")
const WendigoSteps := preload("res://scripts/wendigo_steps.gd")
const CreatureAmbientSound := preload("res://scripts/creature_ambient_sound.gd")


func _all_paths() -> Array[String]:
	var out: Array[String] = [PembeSfx.E_SHOT, PembeSfx.WALL_FORM, PembeSfx.R_BEAM, PembeSfx.R_CRACKLE, MinotaurMath.WINDUP_SFX, String(UndergroundSound.SOUNDS[&"growl_3"][0])]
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


func test_r_beam_burst_lands_on_fire_time() -> void:
	var d: PackedByteArray = FileAccess.get_file_as_bytes(PembeSfx.R_BEAM)
	assert(d.size() > 44, "wav okunamadı")
	var rate: int = d.decode_u32(24)
	var first: int = -1
	for i in range(int(0.3 * rate), (d.size() - 44) / 4):
		if absi(d.decode_s16(44 + i * 4)) > 4000:
			first = i
			break
	assert(first >= 0, "ışın patlaması bulunamadı")
	var t: float = float(first) / float(rate)
	assert(absf(t - 0.45) < 0.04, "patlama ışının çıktığı ana (R_FIRE_T) denk olmalı: %.3f" % t)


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


func test_minotaur_horn_peak_fits_windup() -> void:
	var s: AudioStream = load(MinotaurMath.HORN_SFX)
	assert(MinotaurMath.HORN_SFX_PEAK <= MinotaurMath.WINDUP_TIME, "boynuz sesinin tepesi koşunun başına denk gelemiyor")
	assert(s.get_length() > MinotaurMath.HORN_SFX_PEAK + 1.0)
	assert(MinotaurMath.ATTACK_SFX_PEAK < (load(MinotaurMath.ATTACK_SFX) as AudioStream).get_length())


func test_minotaur_attack_birth_and_death_sounds_are_linked() -> void:
	var paths: Array[String] = [MinotaurMath.HORN_SFX, MinotaurMath.WINDUP_SFX, MinotaurMath.ATTACK_SFX, "res://assets/audio/events/minotaur_birth.wav", "res://assets/audio/creature_death/minotaur_1.wav"]
	for i in range(MinotaurMath.STEP_SFX_COUNT):
		paths.append(MinotaurMath.STEP_SFX % (i + 1))
	for p: String in paths:
		assert(load(p) is AudioStream, "eksik ses: %s" % p)
		assert(WarmListScript.PATHS.has(p), "ısınma listesinde yok: %s" % p)
	assert(EventSfx.SOUNDS.has(&"minotaur_birth"))
	assert(EventSfx._stream_for(&"minotaur_birth") != null)
	assert(not CreatureDeathSound.ALIASES.has("minotaur"), "minotaur artık ork sesiyle ölmez")
	assert(CreatureDeathSound._streams_for("minotaur").size() == 1)
	assert(CreatureDeathSound.pitch_for("minotaur", true) == 1.0, "kendi kaydı kalınlaştırılmaz")
	assert(CreatureDeathSound.pitch_for("ork", true) < 0.81)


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


func test_minotaur_steps_on_foot_contact_frames() -> void:
	assert(MinotaurSteps.step_column(1, 2) and MinotaurSteps.step_column(5, 6), "ayak yere 2. ve 6. karede basar")
	assert(not MinotaurSteps.step_column(2, 2), "aynı karede ikinci adım yok")
	assert(not MinotaurSteps.step_column(0, 1) and not MinotaurSteps.step_column(3, 4))


func test_pumpkin_sounds_load_and_are_warmed() -> void:
	var files: Array = BossSfx.FIRE + BossSfx.DASH + [BossSfx.BOOK, BossSfx.SWEEP, BossSfx.VOICE]
	for f: String in files:
		var p: String = BossSfx.DIR + f
		assert(load(p) is AudioStream, "eksik ses: %s" % p)
		assert(WarmListScript.PATHS.has(p), "ısınma listesinde yok: %s" % p)
	for p: String in ["res://assets/audio/events/balkabagi_birth.wav", "res://assets/audio/creature_death/balkabagi_1.wav", "res://assets/audio/creature_ambient/balkabagi_1.wav"]:
		assert(load(p) is AudioStream, "eksik ses: %s" % p)
		assert(WarmListScript.PATHS.has(p), "ısınma listesinde yok: %s" % p)
	assert(EventSfx._stream_for(&"balkabagi_birth") != null)
	assert(not CreatureDeathSound.ALIASES.has("balkabagi"), "balkabağı artık zombi sesiyle ölmez / homurdanmaz")
	assert(CreatureDeathSound._streams_for("balkabagi").size() == 1)
	assert(CreatureAmbientSound.key_for("balkabagi") == "balkabagi")
	assert(CreatureDeathSound.pitch_for("balkabagi", true) == 1.0)


func test_pumpkin_salvo_fire_peaks_land_on_shots() -> void:
	for shots: int in [PumpkinBoss.SALVO_SHOTS, PumpkinBoss.SALVO_SHOTS_P2]:
		var idx: Array[int] = BossSfx.salvo_shot_indices(shots)
		assert(idx.size() == BossSfx.FIRE.size() and idx[0] == 0 and idx[-1] == shots - 1, "4 ateş sesi salvonun başından sonuna yayılır")
		for first: int in range(BossSfx.FIRE.size()):
			var ls: Array = BossSfx.layers("salvo", shots, false, first)
			var used: Dictionary = {}
			for i in range(ls.size()):
				var f: int = BossSfx.FIRE.find(ls[i][0])
				used[f] = true
				var peak: float = float(ls[i][1]) + float(BossSfx.FIRE_PEAK[f])
				var shot_t: float = PumpkinBoss.SALVO_WINDUP + float(idx[i]) * PumpkinBoss.SALVO_GAP
				assert(absf(peak - shot_t) < 0.001, "ateş sesinin tepesi topun çıktığı ana denk gelmeli")
			assert(used.size() == BossSfx.FIRE.size(), "her salvoda dört ses birlikte")


func test_pumpkin_dash_and_summon_layers_are_synced() -> void:
	var dash: Array = BossSfx.layers("dash")
	assert(dash.size() == 2)
	for i in range(dash.size()):
		assert(absf(float(dash[i][1]) + float(BossSfx.DASH_PEAK[i]) - PumpkinBoss.DASH_WINDUP) < 0.001, "iki savrulma sesi atılış anında üst üste")
	var summon: Array = BossSfx.layers("summon", 0, true)
	assert(summon.size() == 3, "kitap + süpürge + ses")
	assert(absf(float(summon[1][1]) + BossSfx.SWEEP_PEAK - PumpkinBoss.SUMMON_WINDUP) < 0.001, "süpürme minyonlar çıkarken")
	assert(BossSfx.layers("summon", 0, false).size() == 2, "ses bekleme süresindeyken yalnız kitap + süpürge")
	assert(BossSfx.layers("ring_p2").size() == BossSfx.layers("ring").size() * 2, "faz 2 ikinci halkanın da sesi var")


func test_wendigo_sounds_are_linked() -> void:
	var paths: Array[String] = ["res://assets/audio/creature_death/wendigo_1.wav"]
	for s: Array in [BossSfx.WENDIGO_IDLE, BossSfx.WENDIGO_STEP, BossSfx.WENDIGO_CLAW, BossSfx.WENDIGO_VINES, BossSfx.WENDIGO_SLAM, BossSfx.WENDIGO_ROCKS]:
		paths.append(BossSfx.DIR + str(s[0]))
	for p: String in paths:
		assert(load(p) is AudioStream, "eksik ses: %s" % p)
		assert(WarmListScript.PATHS.has(p), "ısınma listesinde yok: %s" % p)
	for ev: String in ["wendigo_idle", "wendigo_vines", "wendigo_slam", "wendigo_rocks"]:
		var ls: Array = BossSfx.layers(ev)
		assert(ls.size() == 1 and float(ls[0][1]) == 0.0, "tek katman, gecikmesiz: %s" % ev)
	assert(not CreatureDeathSound.ALIASES.has("wendigo"), "wendigo artık ağaç sesiyle ölmez")
	assert(CreatureDeathSound.sound_key("wendigo", "wendigo1") == "wendigo")
	assert(CreatureDeathSound._streams_for("wendigo").size() == 1)
	assert(CreatureDeathSound.pitch_for("wendigo", true) == 1.0, "kendi kaydı kalınlaştırılmaz")
	assert(WendigoSteps.step_column(0, 1), "ayak yere 1. karede basar")
	assert(not WendigoSteps.step_column(1, 1) and not WendigoSteps.step_column(2, 3))
