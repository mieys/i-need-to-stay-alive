extends Node

const CreatureDeathSound := preload("res://scripts/creature_death_sound.gd")
const CreatureAmbientSound := preload("res://scripts/creature_ambient_sound.gd")
const WarmListScript := preload("res://scripts/fx_warmup_list.gd")

const DEATH_COUNTS := {
	"agac": 2, "bitki": 1, "demon": 1, "goblin": 2, "golem": 1, "hayalet": 1, "iblis": 7, "iskelet": 3,
	"mantar": 2, "ork": 1, "pelte1": 1, "pelte2": 2, "pelte3": 2, "rat": 3, "rontgen": 1, "slime": 2,
	"vampire": 2, "zombie": 3, "minotaur": 1,
}
const AMBIENT_COUNTS := {"hayalet": 1, "iblis": 11, "vampire": 2, "zombie": 6}


func test_every_death_family_has_its_own_sound() -> void:
	for key: String in DEATH_COUNTS:
		var n: int = CreatureDeathSound._streams_for(key).size()
		assert(n == int(DEATH_COUNTS[key]), "%s ölüm sesi sayısı %d" % [key, n])
	assert(CreatureDeathSound.sound_key("goblin") == "goblin", "goblin artık fare sesiyle ölmez")
	assert(CreatureDeathSound.sound_key("lich") == "iskelet")
	assert(CreatureDeathSound.sound_key("filiz") == "bitki")
	for id in ["pelte1", "pelte2", "pelte3"]:
		assert(CreatureDeathSound.sound_key("pelte", id) == id, "her peltenin kendi ölüm sesi")
	assert(CreatureDeathSound.sound_key("slime", "slime3") == "slime")
	assert(CreatureDeathSound.sound_key("pelte") == "slime")


func test_death_sound_is_occasional() -> void:
	assert(CreatureDeathSound.chance_for("zombie", true, 10) == 1.0, "boss ölümü hep sesli")
	var lone: float = CreatureDeathSound.chance_for("zombie", false, 0)
	assert(lone > 0.2 and lone < 0.5, "tek inleme ara sıra sesli: %.2f" % lone)
	assert(CreatureDeathSound.chance_for("zombie", false, 1) < lone and CreatureDeathSound.chance_for("zombie", false, 3) < 0.1, "kalabalık ölümde daha seyrek")
	for key in ["slime", "iskelet", "pelte1", "pelte2", "pelte3", "mantar", "bitki", "agac", "rontgen"]:
		assert(CreatureDeathSound.chance_for(key, false, 5) == 1.0, "gövde sesi hep çalar: %s" % key)
		assert(DEATH_COUNTS.has(key))
	for fam in ["lich", "kabak", "filiz", "pelte"]:
		assert(CreatureDeathSound.chance_for(CreatureDeathSound.sound_key(fam), false, 5) == 1.0, "%s gövde sesi kullanır" % fam)
	for key in ["zombie", "vampire", "goblin", "ork", "iblis", "demon", "hayalet", "rat", "golem"]:
		assert(CreatureDeathSound.chance_for(key, false, 0) < 1.0, "ağız sesi olasılıklı: %s" % key)


func test_death_sounds_are_short_and_warmed() -> void:
	for key: String in DEATH_COUNTS:
		for i in range(1, int(DEATH_COUNTS[key]) + 1):
			var p: String = "%s%s_%d.wav" % [CreatureDeathSound.DIR, key, i]
			var l: float = (load(p) as AudioStream).get_length()
			assert(key == "minotaur" or (l > 0.1 and l < 2.6), "ölüm sesi kırpılmalı: %s %.2f" % [p, l])
			assert(WarmListScript.PATHS.has(p), "ısınma listesinde yok: %s" % p)


func test_ambient_families() -> void:
	for key: String in AMBIENT_COUNTS:
		assert(CreatureAmbientSound.streams_for(key).size() == int(AMBIENT_COUNTS[key]), "%s rastgele ses" % key)
		for i in range(1, int(AMBIENT_COUNTS[key]) + 1):
			assert(WarmListScript.PATHS.has("%s%s_%d.wav" % [CreatureAmbientSound.DIR, key, i]))
	assert(CreatureAmbientSound.key_for("banshee") == "hayalet")
	assert(CreatureAmbientSound.key_for("ucansetan") == "iblis")
	for fam in ["slime", "rat", "iskelet", "ork", "pelte", "goblin"]:
		assert(CreatureAmbientSound.key_for(fam).is_empty(), "%s rastgele ses çıkarmaz" % fam)


func test_rate_is_one_or_two_per_twenty_per_window() -> void:
	assert(is_equal_approx(CreatureAmbientSound.WINDOW, 6.0))
	assert(CreatureAmbientSound.count_for_window(0, 0.0) == 0)
	assert(CreatureAmbientSound.count_for_window(20, 0.99) == 1)
	assert(CreatureAmbientSound.count_for_window(20, 0.0) == 2)
	var total: int = 0
	var rolls: int = 4000
	for i in range(rolls):
		var k: int = CreatureAmbientSound.count_for_window(20, randf())
		assert(k == 1 or k == 2)
		total += k
	var avg: float = float(total) / float(rolls)
	assert(avg > 1.4 and avg < 1.6, "20 yaratıkta pencere başına ort. %.2f" % avg)
	assert(CreatureAmbientSound.count_for_window(5, 0.99) == 0)
	assert(CreatureAmbientSound.count_for_window(5, 0.0) == 1)
	assert(CreatureAmbientSound.count_for_window(400, 0.0) == CreatureAmbientSound.MAX_PER_WINDOW, "kalabalıkta da tavan")


func _fake(family: String, pos: Vector2) -> Node2D:
	var s := GDScript.new()
	s.source_code = "extends Node2D\nvar is_dead := false\nvar is_boss := false\nvar is_ability_invisible := false\nvar fam := \"\"\nfunc creature_family() -> String:\n\treturn fam\n"
	s.reload()
	var e: Node2D = Node2D.new()
	e.set_script(s)
	e.set("fam", family)
	add_child(e)
	e.global_position = pos
	e.add_to_group("enemies")
	return e


func test_window_picks_only_on_screen_voiced_creatures() -> void:
	var cam := Camera2D.new()
	add_child(cam)
	cam.global_position = Vector2(9000, 9000)
	cam.make_current()
	cam.force_update_scroll()
	await get_tree().process_frame
	var on_screen: Array = []
	var others: Array = []
	for i in range(20):
		on_screen.append(_fake("zombie", cam.global_position + Vector2(-200 + i * 20, 30)))
		others.append(_fake("slime", cam.global_position + Vector2(-200 + i * 20, -30)))
		others.append(_fake("zombie", cam.global_position + Vector2(6000, i * 20)))
	var dead: Node2D = _fake("vampire", cam.global_position)
	dead.set("is_dead", true)
	others.append(dead)
	var amb: Node = CreatureAmbientSound.new()
	add_child(amb)
	amb.set("_window_left", 999.0)
	var picked: Dictionary = {}
	for rep in range(30):
		amb.set("_last_by_id", {})
		amb.set("_queue", [])
		amb.call("_plan_window")
		var q: Array = amb.get("_queue")
		assert(q.size() == 1 or q.size() == 2, "20 sesli yaratıkta pencere başına 1-2 ses, gelen %d" % q.size())
		for item: Array in q:
			assert(on_screen.has(item[1]), "ekran dışı / sessiz / ölü yaratık seçildi")
			picked[item[1]] = true
	assert(picked.size() > 5, "seçim yaratıklar arasında dağılmalı")
	var target: Node2D = on_screen[0]
	amb.call("_fire", target)
	var voices: Array = amb.get("_voices")
	var follow: Array = amb.get("_follow")
	assert(follow.has(target), "ses yaratığı izlemeli")
	var v: AudioStreamPlayer2D = voices[follow.find(target)]
	assert(v.stream != null and CreatureAmbientSound.streams_for("zombie").has(v.stream))
	assert(is_equal_approx(v.volume_db, CreatureAmbientSound.VOLUME_DB))
	target.set("is_dead", true)
	assert(not amb.call("_can_voice", target, Rect2(target.global_position - Vector2.ONE, Vector2(2, 2)), Time.get_ticks_msec()))
	amb.queue_free()
	cam.queue_free()
	for e: Node in on_screen + others:
		e.queue_free()
	await get_tree().process_frame


func test_window_slots_are_spaced() -> void:
	for k in range(1, CreatureAmbientSound.MAX_PER_WINDOW + 1):
		for rep in range(200):
			var d: Array[float] = CreatureAmbientSound.slot_delays(k, CreatureAmbientSound.WINDOW)
			assert(d.size() == k)
			for i in range(k):
				assert(d[i] >= 0.0 and d[i] < CreatureAmbientSound.WINDOW)
				if i > 0:
					assert(d[i] - d[i - 1] >= CreatureAmbientSound.MIN_GAP - 0.001)
