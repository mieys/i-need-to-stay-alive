extends Node

## Yaratık - oyuncu derinliği (kullanıcı isteği 2026-10-08, y-sıralama): oyuncunun ÖNÜNDE (ayağı daha aşağıda) ve onunla örtüşen yaratık oyuncunun üstüne
## çizilir (z 2), ARKASINDA kalan/uzak/ölü yaratık eski z'de kalır; ayrılınca z geri döner. Gerçek çizimin sonucu pencereli ekran görüntüsüyle bakıldı.

const CreatureDepthScript := preload("res://scripts/creature_depth.gd")
const PaladinDomeScript := preload("res://scripts/paladin_dome.gd")
const ForestCanopyScript := preload("res://scripts/forest_canopy.gd")

var _spawned: Array = []


class DeadCreature extends Node2D:
	var is_dead: bool = true


func _track(n: Node) -> Node:
	_spawned.append(n)
	return n


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _creature(pos: Vector2, dead: bool = false, width: int = 32) -> Node2D:
	var e: Node2D = DeadCreature.new() if dead else Node2D.new()
	e.add_to_group("enemies")
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = ImageTexture.create_from_image(Image.create(width, 48, false, Image.FORMAT_RGBA8))
	e.add_child(spr)
	_track(e)
	add_child(e)
	e.global_position = pos
	return e


func test_cover_rule_table() -> void:
	var H: float = CreatureDepthScript.HYSTERESIS
	## oyuncunun ayağı y=100, yaratık 48 px boyunda, aynı x
	assert(CreatureDepthScript.should_cover(130.0, 48.0, 0.0, 100.0, false), "ayağı aşağıda + örtüşüyor -> oyuncunun üstüne")
	assert(not CreatureDepthScript.should_cover(90.0, 48.0, 0.0, 100.0, false), "ayağı yukarıda: yaratık arkada, oyuncu üstte")
	assert(not CreatureDepthScript.should_cover(100.0, 48.0, 0.0, 100.0, false), "aynı hizada: yükselmez (titreme koruması)")
	assert(not CreatureDepthScript.should_cover(100.0 + H, 48.0, 0.0, 100.0, false), "tam eşikte yükselmez")
	assert(CreatureDepthScript.should_cover(100.0 + H + 0.5, 48.0, 0.0, 100.0, false), "eşiği geçince yükselir")
	assert(CreatureDepthScript.should_cover(100.0 - H + 0.5, 48.0, 0.0, 100.0, true), "yükselmişse biraz yukarı çıkana kadar yerinde kalır (histerezis)")
	assert(not CreatureDepthScript.should_cover(100.0 - H - 0.5, 48.0, 0.0, 100.0, true), "histerezis eşiğini geçince iner")
	assert(not CreatureDepthScript.should_cover(200.0, 48.0, 0.0, 100.0, false), "görselin tamamı oyuncunun ayağından aşağıda: örtüşme yok")
	assert(not CreatureDepthScript.should_cover(130.0, 48.0, 90.0, 100.0, false), "yatayda uzak: örtüşme yok")
	assert(CreatureDepthScript.should_cover(180.0, 140.0, 0.0, 100.0, false), "büyük (boss) yaratık uzaktan da örter")


func test_creature_in_front_is_raised_and_restored_when_it_moves_behind() -> void:
	var player := Node2D.new()
	player.add_to_group("player")
	_track(player)
	add_child(player)
	player.global_position = Vector2(100, 100) ## ayak = 115
	var overlapping: Node2D = _creature(Vector2(105, 135)) ## ayağı 135, görsel boyu 48 -> üst kenarı 135-48 = 87 < 115: örtüşür
	var behind: Node2D = _creature(Vector2(100, 70))
	var far: Node2D = _creature(Vector2(100, 400))
	var dead: Node2D = _creature(Vector2(100, 140), true)
	var cd: Node = CreatureDepthScript.new()
	_track(cd)
	add_child(cd)
	cd.update_now()
	assert(overlapping.z_index == CreatureDepthScript.FRONT_Z, "oyuncunun önünde ve örtüşen yaratık oyuncunun (z 1) üstüne çıkmalı: z=%d" % overlapping.z_index)
	assert(behind.z_index == 0, "arkada kalan yaratık dokunulmaz")
	assert(far.z_index == 0, "uzak yaratık dokunulmaz")
	assert(dead.z_index == 0, "ölüm animasyonundaki (yerde yatan) yaratık hep oyuncunun altında kalır")
	## yaratık oyuncunun arkasına geçince (ayağı yukarı) eski z'ye döner
	overlapping.global_position = Vector2(105, 60)
	cd.update_now()
	assert(overlapping.z_index == 0, "arkaya geçince z eski haline dönmeli: z=%d" % overlapping.z_index)
	## oyuncu yoksa (ölünce/gizlenince) yükselenler geri döner
	overlapping.global_position = Vector2(105, 135)
	cd.update_now()
	assert(overlapping.z_index == CreatureDepthScript.FRONT_Z)
	player.visible = false
	cd.update_now()
	assert(overlapping.z_index == 0, "karakter listede yoksa yaratık z'si geri alınmalı")
	cd.free()
	_spawned.erase(cd)
	_cleanup()


## KAPANIŞ (2026-10-09, "yeraltı canavarı yan yana dizilince birbirinin üzerinde görünüyor"): oyuncunun önünde yükseltilen yaratığın ÖNÜNDEKİ (ayağı daha aşağıdaki) ve onunla örtüşen komşusu
## yükseltilmezse (oyuncuyla örtüşmüyor), arkadaki yaratık öndekinin üstüne çiziliyordu (z 2 > z 0). Yükseltilen küme ayak sırasında aşağıya doğru kapalı kalmalı.
func test_raised_set_is_closed_downwards_so_creature_order_is_not_inverted() -> void:
	var player := Node2D.new()
	player.add_to_group("player")
	_track(player)
	add_child(player)
	player.global_position = Vector2(100, 100) ## ayak = 115
	var a: Node2D = _creature(Vector2(105, 135), false, 96) ## oyuncuyla örtüşüyor: doğrudan yükselir
	var b: Node2D = _creature(Vector2(170, 150), false, 96) ## oyuncudan yatayda uzak (doğrudan yükselmez) AMA a'nın önünde ve a ile örtüşüyor
	var c: Node2D = _creature(Vector2(500, 150), false, 96) ## a'dan yatayda çok uzak: örtüşmez, dokunulmaz
	var d: Node2D = _creature(Vector2(105, 400), false, 96) ## a'nın tamamen altında (görsel örtüşmesi yok)
	var cd: Node = CreatureDepthScript.new()
	_track(cd)
	add_child(cd)
	cd.update_now()
	assert(a.z_index == CreatureDepthScript.FRONT_Z, "oyuncuyla örtüşen yükselir")
	assert(b.z_index == CreatureDepthScript.FRONT_Z, "yükselen yaratığın önündeki örtüşen komşu da yükselir (yoksa arkadaki öndekinin üstüne çizilirdi): z=%d" % b.z_index)
	assert(c.z_index == 0 and d.z_index == 0, "örtüşmeyenlere dokunulmaz: %d %d" % [c.z_index, d.z_index])
	## komşu yukarı (arkaya) çıkınca (ayağı a'nınkinden küçük) kapanışa girmez
	b.global_position = Vector2(170, 120)
	cd.update_now()
	assert(b.z_index == 0, "a'nın ARKASINDAKİ yaratık yükselmez (a zaten öne çıktı, b altta kalmalı): z=%d" % b.z_index)
	cd.free()
	_spawned.erase(cd)
	_cleanup()


func test_close_over_pure_rule() -> void:
	var n1 := Node2D.new()
	var n2 := Node2D.new()
	var n3 := Node2D.new()
	var n4 := Node2D.new()
	for n in [n1, n2, n3, n4]:
		_track(n)
	## pool: düğüm -> [ayak y, x, yarım genişlik, boy]
	var pool: Dictionary = {n1: [100.0, 0.0, 30.0, 40.0], n2: [120.0, 50.0, 30.0, 40.0], n3: [140.0, 100.0, 30.0, 40.0], n4: [400.0, 0.0, 30.0, 40.0]}
	var want: Dictionary = {n1: true}
	var added: int = CreatureDepthScript.close_over(want, pool)
	assert(want.has(n2) and want.has(n3), "zincir: n1 -> n2 (örtüşür) -> n3 (n2 ile örtüşür)")
	assert(not want.has(n4), "yatay/dikey örtüşmeyen alttaki dokunulmaz")
	assert(added == 2)
	assert(CreatureDepthScript.close_over({}, pool) == 0, "yükseltilen yoksa bir şey yapmaz")
	## yukarıdaki (ayağı küçük) komşu kapanışa girmez
	var pool2: Dictionary = {n1: [100.0, 0.0, 30.0, 40.0], n2: [80.0, 20.0, 30.0, 40.0]}
	var want2: Dictionary = {n1: true}
	assert(CreatureDepthScript.close_over(want2, pool2) == 0 and not want2.has(n2), "arkadaki yaratık yükseltilmez")
	for n in [n1, n2, n3, n4]:
		n.free()
		_spawned.erase(n)


## Şovalye kubbesi (2026-10-17, kullanıcı: "şovalye adamın bariyerinin altında gibi görünüyor yaratıklar. y eksenine tabi değil bu bariyer"): kubbenin ön kabuğu
## z 20'de; elipsin DIŞINDA ve merkezin GÜNEYİNDE duran, kabukla örtüşen varlık kabuğun önündedir (üstüne çizilmeli), içerideki/kuzeydeki altında kalır.
func test_dome_front_shell_rule_table() -> void:
	var c := Vector2(0, 0)
	var r: float = 126.0 ## elips 126 x 63
	var H: float = CreatureDepthScript.HYSTERESIS
	assert(PaladinDomeScript.in_front_of_shell(c, r, 0.0, 80.0, 16.0, 48.0, H), "güneyde, elipsin dışında, kabukla örtüşüyor -> önde")
	assert(not PaladinDomeScript.in_front_of_shell(c, r, 0.0, 40.0, 16.0, 48.0, H), "elipsin içinde -> camın içinde, kabuğun altında")
	assert(not PaladinDomeScript.in_front_of_shell(c, r, 0.0, -80.0, 16.0, 48.0, H), "kuzeyde -> kubbenin arkasında")
	assert(not PaladinDomeScript.in_front_of_shell(c, r, 0.0, 200.0, 16.0, 48.0, H), "görseli tamamen kubbenin altında -> örtüşme yok")
	assert(not PaladinDomeScript.in_front_of_shell(c, r, 300.0, 20.0, 16.0, 48.0, H), "yatayda uzak -> örtüşme yok")
	assert(PaladinDomeScript.in_front_of_shell(c, r, 130.0, 10.0, 16.0, 48.0, H), "yanda, merkezin hemen güneyinde ve dışarıda -> önde")
	assert(not PaladinDomeScript.in_front_of_shell(c, r, 0.0, 64.0, 16.0, 48.0, H), "kenarın 1 px dışı: yükselmek için yetmez (titreme koruması)")
	assert(PaladinDomeScript.in_front_of_shell(c, r, 0.0, 64.0, 16.0, 48.0, -H), "zaten öndeyse kenarda kalır")


class FakeKnight extends Node2D:
	var is_dead: bool = false
	var paladin_zone_active: bool = true
	var paladin_zone_radius: float = 126.0


func test_creatures_and_players_in_front_of_the_dome_are_drawn_over_its_shell() -> void:
	var knight := FakeKnight.new()
	knight.add_to_group("remote_players")
	_track(knight)
	add_child(knight)
	knight.global_position = Vector2(500, 500) ## elips: x 374..626, y 437..563
	var front: Node2D = _creature(Vector2(500, 580)) ## ayağı elipsin dışında (alt uç 563), üstü (532) kabukla örtüşür -> kabuğun önünde
	var behind: Node2D = _creature(Vector2(500, 420)) ## kuzeyde
	var inside: Node2D = _creature(Vector2(520, 505)) ## camın içinde (Şovalye'nin ayağının arkasında: oyuncu kuralına da girmez)
	var cd: Node = CreatureDepthScript.new()
	_track(cd)
	add_child(cd)
	cd.update_now()
	assert(front.z_index == CreatureDepthScript.DOME_FRONT_Z and front.z_index > PaladinDomeScript.SHELL_Z, "kabuğun önündeki yaratık kabuğun üstüne: z=%d" % front.z_index)
	assert(behind.z_index == 0 and inside.z_index == 0, "arkadaki/içerideki kabuğun altında kalır: %d %d" % [behind.z_index, inside.z_index])
	## kabuğun önündeki oyuncu kabuğun üstüne, onun da önündeki yaratık oyuncunun üstüne (kubbeyle örtüşmese bile)
	var player := Node2D.new()
	player.add_to_group("player")
	_track(player)
	add_child(player)
	player.global_position = Vector2(500, 572) ## ayak 584,75: elipsin dışında, gövdesi kabukla örtüşür
	var before_player: Node2D = _creature(Vector2(505, 630)) ## oyuncunun önünde ve onunla örtüşüyor; kabuğun tamamen altında (üstü 582)
	cd.update_now()
	assert(player.z_index == CreatureDepthScript.DOME_FRONT_CHAR_Z, "kabuğun önündeki oyuncu: z=%d" % player.z_index)
	assert(front.z_index == CreatureDepthScript.DOME_FRONT_Z and front.z_index < player.z_index, "oyuncunun arkasındaki yaratık oyuncunun altında: z=%d" % front.z_index)
	assert(before_player.z_index == CreatureDepthScript.DOME_FRONT_Z + CreatureDepthScript.FRONT_Z, "kabuğun önündeki oyuncunun önündeki yaratık en üstte: z=%d" % before_player.z_index)
	## kubbe kapanınca hepsi eski düzenine döner
	knight.paladin_zone_active = false
	cd.update_now()
	assert(front.z_index == 0 and player.z_index == 0, "kubbe yokken eski z: %d %d" % [front.z_index, player.z_index])
	assert(before_player.z_index == CreatureDepthScript.FRONT_Z, "oyuncunun önündeki yaratık normal kurala döner: z=%d" % before_player.z_index)
	## duvar geçen (uçan) oyuncunun z'si forest_canopy'nin: dokunulmaz
	knight.paladin_zone_active = true
	player.set_meta(ForestCanopyScript.META_BASE_Z, 0)
	player.z_index = ForestCanopyScript.FLYER_Z
	cd.update_now()
	assert(player.z_index == ForestCanopyScript.FLYER_Z, "uçan oyuncuya dokunulmaz: z=%d" % player.z_index)
	cd.free()
	_spawned.erase(cd)
	_cleanup()


## FPS (2026-10-18): close_over ikili aramalı çekirdeğe geçti. Eski kural ("her düğüm x tüm yükseltilenler" çift döngüsü, burada referans) ile rastgele havuzlarda BİREBİR aynı küme.
static func _naive_close_over(want: Dictionary, pool: Dictionary) -> int:
	if want.is_empty() or pool.size() <= want.size():
		return 0
	var keys: Array = []
	var nodes: Array = pool.keys()
	for i in range(nodes.size()):
		keys.append(Vector2(float((pool[nodes[i]] as Array)[0]), float(i)))
	keys.sort()
	var raised: Array = []
	var added: int = 0
	for k: Vector2 in keys:
		var n: Variant = nodes[int(k.y)]
		var info: Array = pool[n]
		if want.has(n):
			raised.append(info)
			continue
		for a: Array in raised:
			if float(a[0]) < float(info[0]) - 0.5 and absf(float(a[1]) - float(info[1])) < float(a[2]) + float(info[2]) and float(info[0]) - float(info[3]) < float(a[0]):
				want[n] = true
				raised.append(info)
				added += 1
				break
	return added


func test_close_over_matches_the_naive_rule_on_random_pools() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var mismatches: int = 0
	var total_added: int = 0
	for trial in range(80):
		var nodes: Array = []
		var pool: Dictionary = {}
		for i in range(rng.randi_range(2, 90)):
			var n := Node2D.new()
			nodes.append(n)
			## ayak y'leri bilerek yakın kümelenir (0,5 px eşiği ve eşit ayaklar sınanır)
			var foot: float = float(rng.randi_range(0, 60)) * (0.5 if rng.randf() < 0.4 else 3.0) + (0.25 if rng.randf() < 0.3 else 0.0)
			pool[n] = [foot, rng.randf_range(-150.0, 150.0), rng.randf_range(8.0, 40.0), rng.randf_range(10.0, 90.0)]
		var want_a: Dictionary = {}
		var want_b: Dictionary = {}
		for n in nodes:
			if rng.randf() < 0.15:
				want_a[n] = true
				want_b[n] = true
		var add_a: int = _naive_close_over(want_a, pool)
		var add_b: int = CreatureDepthScript.close_over(want_b, pool)
		total_added += add_b
		var same: bool = add_a == add_b and want_a.size() == want_b.size()
		if same:
			for n in want_a:
				if not want_b.has(n):
					same = false
					break
		if not same:
			mismatches += 1
		for n in nodes:
			n.free()
	assert(mismatches == 0, "close_over eski kuralla %d/80 denemede farklı küme verdi" % mismatches)
	assert(total_added > 50, "deney anlamlı olsun: kapanışla eklenen yaratık sayısı çok az (%d)" % total_added)


## --- C++ yolu (madde 286): EnemyWorld.depth_scan, eski GDScript yolla (CreatureDepth._cpp_on = false) AYNI z'leri vermeli --------------------------------------------------------
class _DepthChar extends Node2D:
	var is_dead: bool = false
	var paladin_zone_active: bool = false
	var paladin_zone_radius: float = 110.0


func _depth_zs(nodes: Array, chars: Array) -> PackedInt32Array:
	var zs := PackedInt32Array()
	for n in nodes:
		zs.append((n as Node2D).z_index if is_instance_valid(n) else -999)
	for c in chars:
		zs.append((c as Node2D).z_index)
	return zs


func test_cpp_scan_matches_the_gdscript_scan_on_a_real_crowd() -> void:
	var BridgeScript: GDScript = preload("res://scripts/enemy_world/enemy_world_bridge.gd")
	var depth_script: GDScript = CreatureDepthScript
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var player := _DepthChar.new()
	player.add_to_group("player")
	_track(player)
	add_child(player)
	player.global_position = Vector2(400, 400)
	var crowd: Array = []
	var ids: Array = ["golem1", "iskelet1", "mantar1", "demon1", "lich1", "hayalet1", "vampire1", "iblis1"]
	for i in range(70):
		var packed: PackedScene = load("res://scenes/creatures/enemy_%s.tscn" % ids[i % ids.size()])
		var e: Node2D = packed.instantiate()
		e.set_meta("creature_id", ids[i % ids.size()])
		e.speed = 0.0
		_track(e)
		add_child(e)
		e.global_position = player.global_position + Vector2(rng.randf_range(-320, 320), rng.randf_range(-260, 360))
		crowd.append(e)
	## görev kopyası tarzı kayıtsız adaylar (is_dead alanlı)
	var copies: Array = []
	for i in range(6):
		var c: Node2D = _creature(player.global_position + Vector2(rng.randf_range(-250, 250), rng.randf_range(-200, 300)))
		c.add_to_group("mission_copies")
		copies.append(c)
	await get_tree().process_frame
	var b: Node = BridgeScript._instance
	assert(b != null, "köprü kurulmalı")
	b.set_physics_process(false)
	var cd: Node = CreatureDepthScript.new()
	_track(cd)
	add_child(cd)
	var checks: int = 0
	var mism: int = 0
	var raised_total: int = 0
	var all_nodes: Array = crowd + copies
	for t in range(40):
		for e in crowd:
			e.global_position += Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
			if rng.randf() < 0.05:
				e.visible = not e.visible
		player.global_position += Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7))
		b._physics_process(1.0 / 60.0) ## C++ konumları yenilenir (sync_external_moves)
		player.paladin_zone_active = t >= 25 and t < 33 ## kubbe aktifken eski yola düşer, kapanınca C++ yoluna dönerken titreme belleği doğru kalmalı
		depth_script.set("_cpp_on", false)
		for e in all_nodes:
			e.z_index = 0
		cd.call("update_now")
		var za: PackedInt32Array = _depth_zs(all_nodes, [player])
		depth_script.set("_cpp_on", true)
		for e in all_nodes:
			e.z_index = 0
		cd.call("update_now")
		var zb: PackedInt32Array = _depth_zs(all_nodes, [player])
		for k in range(za.size()):
			checks += 1
			if za[k] != zb[k]:
				mism += 1
			if zb[k] >= CreatureDepthScript.FRONT_Z:
				raised_total += 1
	depth_script.set("_cpp_on", true)
	assert(mism == 0, "C++ taraması eski GDScript taramasıyla %d/%d z değerinde farklı" % [mism, checks])
	assert(raised_total > 100, "deney anlamlı olsun: yükseltilen yaratık sayısı çok az (%d)" % raised_total)
	for e in all_nodes:
		e.z_index = 0
	_cleanup()
	if is_instance_valid(b):
		b.free()
	BridgeScript.set("_instance", null)


## MÜTTEFİK / EVCİL (2026-11-16, kullanıcı: "hala Y ekseni sorunları var yaratıklar arasında" - oyuncunun önünde z 2'ye çıkan sıçan ÖNÜNDEKİ Minik Cadı'nın
## üstüne çiziliyordu): müttefik ve yer evcili vekili yaratık gibi havuza girer - oyuncunun önünde örtüşüyorsa ya da yükseltilen yaratığın önündeyse z 2.
## Oyuncu kuklası ("player_ally" + "remote_players") karakterdir, yükseltilmez.
func test_allies_and_pets_join_the_depth_rule() -> void:
	var player := Node2D.new()
	player.add_to_group("player")
	_track(player)
	add_child(player)
	player.global_position = Vector2(100, 100) ## ayak = 100 + FEET_OFFSET
	var rat: Node2D = _creature(Vector2(105, 135), false, 96) ## oyuncuyla örtüşür: doğrudan yükselir
	var pet: Node2D = _creature(Vector2(150, 160), false, 32) ## oyuncuyla yatayda örtüşmez AMA sıçanın önünde ve onunla örtüşür
	pet.remove_from_group("enemies")
	pet.add_to_group("ysort_pets")
	var ally: Node2D = _creature(Vector2(95, 130), false, 32) ## oyuncunun önünde + örtüşür
	ally.remove_from_group("enemies")
	ally.add_to_group("player_allies")
	var behind_ally: Node2D = _creature(Vector2(100, 60), false, 32)
	behind_ally.remove_from_group("enemies")
	behind_ally.add_to_group("player_allies")
	var puppet: Node2D = _creature(Vector2(300, 140), false, 32)
	puppet.remove_from_group("enemies")
	puppet.add_to_group("player_ally")
	puppet.add_to_group("remote_players")
	var cd: Node = CreatureDepthScript.new()
	_track(cd)
	add_child(cd)
	cd.update_now()
	assert(rat.z_index == CreatureDepthScript.FRONT_Z, "oyuncunun önündeki sıçan yükselir")
	assert(pet.z_index == CreatureDepthScript.FRONT_Z, "yükselen sıçanın önündeki evcil de yükselmeli (yoksa sıçan onun üstüne çizilir): z=%d" % pet.z_index)
	assert(ally.z_index == CreatureDepthScript.FRONT_Z, "oyuncunun önünde örtüşen müttefik oyuncunun üstüne çizilmeli: z=%d" % ally.z_index)
	assert(behind_ally.z_index == 0, "arkadaki müttefik oyuncunun altında kalır")
	assert(puppet.z_index == 0, "oyuncu kuklası karakterdir, yaratık gibi yükseltilmez")
	## evcil sıçanın arkasına geçince iner
	pet.global_position = Vector2(150, 120)
	cd.update_now()
	assert(pet.z_index == 0, "sıçanın arkasına geçen evcil iner: z=%d" % pet.z_index)
	cd.free()
	_spawned.erase(cd)
	_cleanup()


class FakeMain extends Node2D:
	func _creature_foot_y(n: Node2D) -> float:
		return n.global_position.y


## Yer evcilinin (top_level, sahibin çocuğu) görseli Main altındaki vekile taşınır ve hayvanı izler; Main yoksa taşınmaz.
func test_pet_depth_proxy_hosts_the_visual_under_main() -> void:
	var proxy_script: GDScript = load("res://scripts/pet_depth_proxy.gd")
	var main := FakeMain.new()
	_track(main)
	add_child(main)
	var owner_node := Node2D.new()
	main.add_child(owner_node)
	var pet := Node2D.new()
	owner_node.add_child(pet)
	pet.top_level = true
	pet.global_position = Vector2(50, 60)
	var spr := AnimatedSprite2D.new()
	var h: Node2D = proxy_script.host(proxy_script, pet, owner_node, spr)
	assert(h != null, "Main varken vekil kurulmalı")
	await get_tree().process_frame
	assert(h.get_parent() == main, "vekil Main'in doğrudan çocuğu (ayak sırasına girer)")
	assert(h.is_in_group("ysort_pets") and spr.get_parent() == h and spr.name == "AnimatedSprite2D")
	assert(h.global_position.is_equal_approx(pet.global_position) and h.visible)
	pet.global_position = Vector2(80, 90)
	pet.global_scale = Vector2(0.5, 0.5)
	h.sync()
	assert(h.global_position.is_equal_approx(Vector2(80, 90)) and h.global_scale.is_equal_approx(Vector2(0.5, 0.5)))
	owner_node.visible = false
	h.sync()
	assert(not h.visible, "sahibi gizlenince evcilin görseli de gizlenir")
	pet.free()
	h.sync()
	await get_tree().process_frame
	assert(not is_instance_valid(h), "hayvan silinince vekil de silinir")
	## Main yok (menü / test sahnesi): taşınmaz
	var lone_owner := Node2D.new()
	_track(lone_owner)
	add_child(lone_owner)
	var spr2 := AnimatedSprite2D.new()
	var pet2 := Node2D.new()
	assert(proxy_script.host(proxy_script, pet2, lone_owner, spr2) == null)
	spr2.free()
	pet2.free()
	_cleanup()


## CESET HEP ÜSTTE (madde 946, kullanıcı: "karakterler öldüğü zaman daima cesetleri diğer yaratıkların üstünde gözüksün"): canlı oyuncunun önünde
## z 2'ye çıkan yaratık, yanındaki ölü/yere düşmüş oyuncunun (is_dead) üstüne çizilmemeli; dirilince ceset eski z'ye döner. Parçalar da ceset z'sinde.
func test_dead_character_is_drawn_over_raised_creatures() -> void:
	var alive := Node2D.new()
	alive.add_to_group("player")
	alive.z_index = 1
	_track(alive)
	add_child(alive)
	alive.global_position = Vector2(100, 100)
	var corpse := DeadCreature.new() ## is_dead = true (yere düşüş de is_dead)
	corpse.add_to_group("remote_players")
	corpse.z_index = 1
	_track(corpse)
	add_child(corpse)
	corpse.global_position = Vector2(110, 120)
	var raised: Node2D = _creature(Vector2(105, 135))
	var cd: Node = CreatureDepthScript.new()
	_track(cd)
	add_child(cd)
	cd.update_now()
	assert(raised.z_index == CreatureDepthScript.FRONT_Z, "canlı oyuncunun önündeki yaratık yükselir")
	assert(corpse.z_index == CreatureDepthScript.CORPSE_Z and corpse.z_index > raised.z_index, "ceset yükselen yaratığın da üstünde: z=%d" % corpse.z_index)
	assert(CreatureDepthScript.base_z_of(corpse) == 1, "yeni kukla cesedin değil eski z'yi almalı")
	corpse.is_dead = false
	cd.update_now()
	assert(corpse.z_index == 1 and not corpse.has_meta(CreatureDepthScript.META_CORPSE_BASE_Z), "dirilince eski z: z=%d" % corpse.z_index)
	assert(PlayerGibs.CORPSE_Z == CreatureDepthScript.CORPSE_Z and PlayerGibs.CORPSE_Z > CreatureDepthScript.FRONT_Z, "parçalar da öne alınan yaratıkların üstünde")
	cd.free()
	_spawned.erase(cd)
	_cleanup()
