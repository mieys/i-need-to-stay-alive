extends Node

## Yaratık parçalanması (madde 1410/1413, scripts/creature_gib_fx.gd): seçim kuralı, 8'lik üst sınır, pişmiş dosyası olmayan yaratıkta
## sessiz geri dönüş, aynı kimlik -> aynı karar/yön/çeşit (MP: ek paket yok, istemci aynı sonucu çıkarır), karolu atlas + kare tablosu,
## 30 fps uçuş örneklemesi, yüklenmemiş veride sessiz atlama (takılma yok), zemin katmanı (karakterlerin ALTINDA), malzeme profilleri.

const Fx := preload("res://scripts/creature_gib_fx.gd")
const Profiles := preload("res://scripts/creature_gib_profiles.gd")

var _spawned: Array[Node] = []


func _cleanup() -> void:
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _sprite() -> Sprite2D:
	var holder := Node2D.new()
	add_child(holder)
	_spawned.append(holder)
	var spr := Sprite2D.new()
	holder.add_child(spr)
	return spr


func test_selection_rule() -> void:
	var heavy: float = 100.0 * Fx.HEAVY_RATIO
	assert(Fx.should_gib(true, 1.0, 100.0), "kritik öldürme her zaman")
	assert(Fx.should_gib(false, heavy, 100.0), "çok yüksek öldürücü darbe her zaman")
	assert(not Fx.should_gib(false, heavy - 0.1, 100.0), "normal öldürme parçalamaz (şans yok)")
	assert(not Fx.should_gib(false, 50.0, 0.0), "azami can 0 parçalamaz")
	assert(Fx.should_gib(false, 1.0, 100.0, true), "boss her zaman parçalanır")
	assert(Fx.HEAVY_RATIO >= 0.4, "eşik 'çok yüksek hasar' (kullanıcı kararı 2026-12-21)")


func test_throttle() -> void:
	Fx._last_gib_ms = -100000
	var gap: int = int(Fx.MIN_GAP_SEC * 1000.0)
	assert(Fx.take_slot(10000), "ilk parçalanma serbest")
	assert(not Fx.take_slot(10000 + gap - 1), "üst üste parçalanma frenlenir")
	assert(Fx.take_slot(10000 + gap), "süre dolunca yine serbest")
	assert(Fx.MAX_ACTIVE <= 4, "aynı anda az sayıda gore")
	Fx._last_gib_ms = -100000


func test_deterministic_hint() -> void:
	var a: int = Fx.plan("goblin1", 4242, true, 0.0, 55.0, 2)
	var b: int = Fx.plan("goblin1", 4242, true, 0.0, 55.0, 2)
	assert(Fx.plan("goblin1", 4242, false, 1.0, 55.0, 2) == 0, "kritik olmayan hafif öldürme: ipucu 0")
	assert(a > 0 and a == b, "aynı kimlik + aynı girdi -> aynı ipucu")
	var seen := {}
	var gibs := 0
	for net_id in range(1, 400):
		var h: int = Fx.plan("goblin1", net_id, true, 0.0, 55.0, 3)
		assert(h == Fx.plan("goblin1", net_id, true, 0.0, 55.0, 3), "tohumdan türeyen karar kararlı")
		if h > 0:
			gibs += 1
			seen[(h - 1) % 2] = true
			assert((h - 1) / 2 == 3, "ipucu bakış satırını taşır")
	assert(gibs == 399, "kritik öldürmede her zaman parçalanır (%d / 399)" % gibs)
	assert(seen.size() == 2, "iki çeşit de çıkar")
	assert(Fx.make_hint(0, 0) == 1 and Fx.make_hint(3, 1) == 8, "ipucu kodlaması 1..8")


func test_no_bake_is_silent() -> void:
	assert(Fx.plan("underground1", 5, true, 999.0, 10.0, 0) == 0, "pişmiş dosyası olmayan yaratık: karar 0")
	assert(Fx.fallback_hint("underground1", 5, 0) == 0, "istemci geri dönüşü de 0")
	assert(Fx.fallback_hint("goblin1", 5, 0) == 0, "host ipucu yoksa istemci parçalamaz")
	var spr := _sprite()
	assert(not Fx.spawn(spr.get_parent(), spr, "underground1", 1, self), "dosyasız yaratık spawn etmez")
	assert(spr.visible, "dosyasız yaratığın sprite'ı gizlenmez")
	assert(not Fx.spawn(spr.get_parent(), spr, "goblin1", 0, self), "ipucu 0 spawn etmez")
	_cleanup()


func test_cap_and_spawn() -> void:
	assert(Fx.enabled(), "varsayılan açık (CREATURE_GIBS=0 kapatır)")
	assert(Fx.load_now("goblin1"), "goblin1 verisi yüklenir")
	assert(Fx.has_bake("goblin1"), "goblin1 pişmiş")
	var before: int = Fx.active_count(get_tree())
	var sprites: Array[Sprite2D] = []
	for i in Fx.MAX_ACTIVE - before:
		var spr := _sprite()
		sprites.append(spr)
		assert(Fx.spawn(spr.get_parent(), spr, "goblin1", Fx.make_hint(i % 4, i % 2), self), "sınır dolmadan spawn olur")
		assert(not spr.visible, "parçalanan yaratığın sprite'ı gizlenir")
	assert(Fx.active_count(get_tree()) == Fx.MAX_ACTIVE, "aktif sayısı üst sınıra ulaştı")
	var over := _sprite()
	assert(not Fx.spawn(over.get_parent(), over, "goblin1", 1, self), "sınır doluyken FX reddedilir")
	assert(over.visible, "reddedilince bugünkü ölüm oynar (sprite görünür)")
	for n in get_tree().get_nodes_in_group(Fx.GROUP):
		n.free()
	_cleanup()


func test_meta_files_exist() -> void:
	for id: String in Fx.META:
		var m: Dictionary = Fx.META[id]
		assert((m["ry"] as Array).size() == 3 and Profiles.PROFILES.has(m["p"]) and Profiles.profile_of(id) == m["p"], "%s: meta tutarlı" % id)
		assert(ResourceLoader.exists(Fx.atlas_path(id)) and ResourceLoader.exists(Fx.frames_path(id)), "%s: atlas + kare tablosu var" % id)
		var fr: Resource = ResourceLoader.load(Fx.frames_path(id), "Resource")
		var seqs: Array = fr.get_meta("s", [])
		assert(seqs.size() == 6, "%s: 6 şerit (3 yön x 2 çeşit)" % id)
		for q: PackedInt32Array in seqs:
			assert(q.size() >= 3 and q[0] == 0, "%s: ilk kare adım 0" % id)
	for id in Profiles.all_ids():
		assert(Fx.has_bake(id), "%s: profili var ama pişmemiş" % id)


## FAZ 2 (madde 1413): uçuş boyunca >= 30 fps (1/30 sn adımlar), yerleşince seyrek; ardışık kare başlangıçları artan.
func test_flight_is_30fps() -> void:
	for id in ["goblin1", "slime3", "golem1", "iskelet1", "hayalet1"]:
		assert(Fx.load_now(id), "%s yüklenir" % id)
		var starts: Array = Fx._res[id]["starts"]
		for si in 6:
			var st: PackedInt32Array = starts[si]
			var in_flight := 0
			for i in st.size():
				assert(i == 0 or st[i] > st[i - 1], "%s: kare başlangıçları artan" % id)
				if st[i] <= 15:
					in_flight += 1
					assert(i == 0 or st[i] - st[i - 1] <= 3, "%s: ilk 0,5 sn'de kare boşluğu <= 3 adım (>= 10 fps; çoğunlukla 1 = 30 fps)" % id)
			assert(in_flight >= 8, "%s şerit %d: ilk 0,5 sn'de >= 8 ayrı kare (%d)" % [id, si, in_flight])
		Fx._evict(id)
		Fx._order.erase(id)


## Yüklenmemiş (ısıtılmamış) veri: spawn senkron yüklemeye KALKMAZ, false döner, yaratığın sprite'ı görünür kalır.
func test_unloaded_skips_without_blocking() -> void:
	Fx._res.erase("ork2")
	Fx._warm.erase("ork2")
	var spr := _sprite()
	var t0: int = Time.get_ticks_usec()
	assert(not Fx.spawn(spr.get_parent(), spr, "ork2", 1, self), "yüklenmemiş veri: parçalanma atlanır")
	assert(Time.get_ticks_usec() - t0 < 20000, "atlama senkron yükleme yapmadı (<20 ms)")
	assert(spr.visible, "atlanınca yaratığın sprite'ı görünür (bugünkü ölüm)")
	_cleanup()


## Gore karakterlerin ALTINDA (madde 1413): zemin katmanı z=0 (CORPSE_Z=3 değil), oyuncu z=1.
func test_ground_layer() -> void:
	assert(Fx.load_now("goblin1"))
	var spr := _sprite()
	assert(Fx.spawn(spr.get_parent(), spr, "goblin1", 1, self), "spawn")
	var fx: Node2D = get_tree().get_nodes_in_group(Fx.GROUP).back()
	assert(fx.z_index == 0 and fx.z_index < PlayerGibs.CORPSE_Z, "yaratık gore'u zemin katmanında: z=%d" % fx.z_index)
	assert(fx.z_as_relative, "göreli z")
	for n in get_tree().get_nodes_in_group(Fx.GROUP):
		n.free()
	_cleanup()


func test_profiles() -> void:
	var seen := {}
	for p: String in Profiles.MEMBERS:
		assert(Profiles.PROFILES.has(p), "profil tanımlı: %s" % p)
		for id: String in Profiles.MEMBERS[p]:
			assert(not seen.has(id), "%s tek profilde" % id)
			seen[id] = true
			assert(ResourceLoader.exists("res://scenes/creatures/enemy_%s.tscn" % id), "%s sahnesi var" % id)
	for id in ["kemik", "tas", "ruh", "jole"]:
		assert(Profiles.PROFILES.has(id) and not bool(Profiles.PROFILES[id]["blood"]), "%s: kan yok" % id)
	assert(Profiles.PROFILES["ruh"]["mode"] == "ghost" and Profiles.PROFILES["jole"]["mode"] == "chunk" and Profiles.PROFILES["kemik"]["mode"] == "human", "parçalama modları")
	## zombi kanı yeşil: palet kırmızı bağırsak/ip/pıhtıyı da yaratığın rengine çevirir
	var pal: Dictionary = GibRaster.palette(Color(0.38, 0.72, 0.22))
	for c: Color in [PlayerGibs.ROPE_MID, PlayerGibs.CLOT, PlayerGibs.FRESH, Color8(238, 152, 160), Color8(150, 60, 70)]:
		assert(pal.has(c.to_rgba32()), "kırmızı ton yeşile eşlenir")
		var o: Color = pal[c.to_rgba32()]
		assert(o.g > o.r, "eşlenen renk yeşil baskın")


func test_enemy_die_spawns_gib() -> void:
	assert(Fx.load_now("goblin1"), "goblin1 verisi yüklenir")
	NetworkManager.is_multiplayer_active = false
	var e: Node2D = (load("res://scenes/creatures/enemy_goblin1.tscn") as PackedScene).instantiate()
	add_child(e)
	_spawned.append(e)
	e.set_meta("creature_id", "goblin1")
	Fx._last_gib_ms = -100000
	e._gib_last_crit = true
	var before: int = Fx.active_count(get_tree())
	e.die()
	assert(Fx.active_count(get_tree()) == before + 1, "kritikle ölen goblin parçalanır")
	assert(not e.frame_sprite.visible, "yaratığın kendi sprite'ı gizlenir")
	## istemci yolu: ipucu 0 gelirse parçalanma yok
	var e2: Node2D = (load("res://scenes/creatures/enemy_goblin1.tscn") as PackedScene).instantiate()
	add_child(e2)
	_spawned.append(e2)
	e2.set_meta("creature_id", "goblin1")
	e2.is_elite = true
	NetworkManager.is_multiplayer_active = true
	e2._gib_hint = 0
	assert(e2._gib_plan() == 0 or NetworkManager.is_host, "istemcide ipucu 0 -> parçalanma yok")
	NetworkManager.is_multiplayer_active = false
	for n in get_tree().get_nodes_in_group(Fx.GROUP):
		n.free()
	_cleanup()


func test_boss_always_gibs() -> void:
	assert(Fx.load_now("goblin1"), "goblin1 verisi yüklenir")
	NetworkManager.is_multiplayer_active = false
	var e: Node2D = (load("res://scenes/creatures/enemy_goblin1.tscn") as PackedScene).instantiate()
	add_child(e)
	_spawned.append(e)
	e.set_meta("creature_id", "goblin1")
	e.is_boss = true
	e._gib_last_crit = false
	e._gib_last_hit = 1.0
	Fx._last_gib_ms = Time.get_ticks_msec()
	var before: int = Fx.active_count(get_tree())
	e.die()
	assert(Fx.active_count(get_tree()) == before + 1, "boss hafif darbe + fren aktifken bile parçalanır")
	Fx._last_gib_ms = -100000
	for n in get_tree().get_nodes_in_group(Fx.GROUP):
		n.free()
	_cleanup()
