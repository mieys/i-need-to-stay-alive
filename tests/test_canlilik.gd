extends Node

## HARİTA CANLILIĞI (2026-12-16; kullanıcı 12 süsün hepsini kabul etti): kış serçe / dal karı / ateş kıvılcımı / kuzey ışığı, bataklık
## yusufçuk / kabarcık / kurbağa / bataklık ışığı, çöl kertenkele / akbaba gölgesi / çalı topu / gece izi / çakal gözü. Gerçek bake üzerinde:
##  - profil "canlilik" anahtarı yalnız üç harita;
##  - süs noktaları haritanın kendi katmanlarından çıkar, sayılar küçük (FPS), oyuncuya yakınlıkla kaçan hayvanlar geri döner;
##  - kuş / kurbağa karesi pet boyunda değil (küçük); hepsi saf görsel.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Kis: GDScript = preload("res://scripts/canlilik/kis_canlilik.gd")
const Bataklik: GDScript = preload("res://scripts/canlilik/bataklik_canlilik.gd")
const Col: GDScript = preload("res://scripts/canlilik/col_canlilik.gd")
const Parilti: GDScript = preload("res://scripts/canlilik/gece_parilti.gd")
const Ortak: GDScript = preload("res://scripts/canlilik/canlilik_ortak.gd")


func _load(id: String) -> Node2D:
	var h: Node2D = (load(str(MapProfiles.get_profile(id)["sahne"])) as PackedScene).instantiate()
	h.name = "Harita"
	add_child(h)
	return h


func test_profile_key_only_three_maps() -> void:
	var want := {"kis_ada": "kis", "bataklik_ada": "bataklik", "col_ada": "col"}
	for id: String in want.keys():
		assert(str(MapProfiles.get_profile(id).get("canlilik", "")) == want[id], id)
	for id: String in ["ada", "test", "dort_kose"]:
		assert(not MapProfiles.get_profile(id).has("canlilik"), id)


func test_small_sprites() -> void:
	var serce: Texture2D = load("res://assets/canlilik/serce.png")
	assert(serce.get_width() == 48 and serce.get_height() == 128, "serçe 3x8 kare 16 px")
	for ad: String in ["kurbaga", "kertenkele"]:
		var tex: Texture2D = load("res://assets/canlilik/%s.png" % ad)
		assert(tex.get_size() == Vector2(60, 80), "%s 3x4 kare 20 px" % ad)
		var img: Image = tex.get_image()
		for i in range(12):
			var used: Rect2i = img.get_region(Rect2i(i % 3 * 20, i / 3 * 20, 20, 20)).get_used_rect()
			assert(used.has_area(), "%s kare %d boş" % [ad, i])
	assert(Bataklik.FROG_FRAME * Bataklik.FROG_SCALE <= 16.0, "kurbağa bir karodan büyük olmamalı")
	assert(Col.LIZARD_FRAME * Col.LIZARD_SCALE <= 16.0, "kertenkele bir karodan büyük olmamalı")


func test_animal_rows_follow_direction() -> void:
	var rows := {Vector2.DOWN: 0, Vector2.RIGHT: 1, Vector2.LEFT: 2, Vector2.UP: 3}
	for d: Vector2 in rows.keys():
		var f := {"perch": Vector2.ZERO, "pos": Vector2.ZERO, "dir": d, "state": Bataklik.SIT, "t": 0.0, "wait": 0.0, "off": 0.0, "idle": 5.0}
		var far := PackedVector2Array([Vector2(400, 0)])
		for i in range(60):
			var cell: Vector2i = Bataklik.frog_frame(f, float(i) * 0.1)[0]
			assert(cell.y == rows[d] and cell.x >= 0 and cell.x < 3, "bekleme %s %s" % [d, cell])
		Bataklik.step_frog(f, 0.01, PackedVector2Array([Vector2(20, 0)]))
		var poses: Dictionary = {}
		while int(f["state"]) == Bataklik.HOP:
			var cell: Vector2i = Bataklik.frog_frame(f, 0.0)[0]
			assert(cell.y == rows[d] and cell.x >= 0 and cell.x < 3, "zıplama %s %s" % [d, cell])
			poses[cell.x] = true
			Bataklik.step_frog(f, 0.02, far)
		assert(poses.size() == 3, "zıplama üç kareyi de kullanır")
		assert(Bataklik.frog_frame(f, 0.0).is_empty(), "suda görünmez")
	assert(Col.lizard_row({"state": Col.SIT, "right": true}) == 1)
	assert(Col.lizard_row({"state": Col.SIT, "right": false}) == 2)
	assert(Col.lizard_row({"state": Col.DART, "right": true}) == 3)
	assert(Col.lizard_row({"state": Col.BACK, "right": true}) == 0)
	var img: Image = (load("res://assets/canlilik/kertenkele.png") as Texture2D).get_image()
	var dil_sag: Color = img.get_pixel(18, 36)
	assert(dil_sag.r > dil_sag.g + 0.2, "1. satır sağa bakar: dil sağ uçta")


func test_kis_spots() -> void:
	var h: Node2D = _load("kis_ada")
	var k: Node2D = Kis.new()
	k.setup(h)
	h.add_child(k)
	assert(k.birds.size() >= 20 and k.birds.size() <= 42, "kuş %d" % k.birds.size())
	assert(k.drops.size() >= 30 and k.drops.size() <= Kis.DROP_MAX, "dal karı %d" % k.drops.size())
	var glows: Array = k.glow_items(MapProfiles.get_profile("kis_ada")["meta"])
	assert(glows.size() == 3, "kamp ateşi kıvılcımı")
	var b: Dictionary = k.birds[0]
	var perch: Vector2 = b["perch"]
	Kis.step_bird(b, 0.016, PackedVector2Array([perch + Vector2(20, 0)]), true)
	assert(int(b["state"]) == Kis.FLEE)
	for i in range(200):
		Kis.step_bird(b, 0.1, PackedVector2Array([perch + Vector2(20, 0)]), true)
	assert(int(b["state"]) == Kis.AWAY, "oyuncu yakında: dönmez")
	for i in range(30 + int(Kis.AWAY_MAX * 10.0)):
		Kis.step_bird(b, 0.1, PackedVector2Array([perch + Vector2(400, 0)]), true)
	assert(int(b["state"]) == Kis.SIT and Vector2(b["pos"]) == perch, "oyuncu gidince tüne döner")
	assert(Vector2(b["dir"]).x < 0.0, "oyuncudan uzağa uçar")
	h.free()


func test_bataklik_spots() -> void:
	var h: Node2D = _load("bataklik_ada")
	var k: Node2D = Bataklik.new()
	k.setup(h)
	h.add_child(k)
	assert(k.flies.size() >= 6 and k.flies.size() <= Bataklik.FLY_SPOTS * 2, "yusufçuk %d" % k.flies.size())
	assert(k.bubbles.size() >= 10 and k.bubbles.size() <= Bataklik.BUBBLE_SPOTS)
	assert(k.frogs.size() >= 3 and k.frogs.size() <= Bataklik.FROG_SPOTS, "kurbağa %d" % k.frogs.size())
	assert(k.wisps.size() >= 8 and k.wisps.size() <= Bataklik.WISPS, "ışık %d" % k.wisps.size())
	var su: TileMapLayer = h.get_node("Su/Su")
	var su_set: Dictionary = Ortak.cell_set(su)
	var kiyi: Dictionary = Ortak.cell_set(h.get_node("Su/Su ayrıntılar 2"))
	for f: Dictionary in k.frogs:
		var c: Vector2i = su.local_to_map(su.to_local(h.to_global(f["perch"])))
		assert(kiyi.has(c), "kurbağa kıyı karosunda")
		var n: Vector2i = c + Vector2i(Vector2(f["dir"]))
		assert(su_set.has(n) and not kiyi.has(n), "zıplayınca derin suya düşer")
	for b: Dictionary in k.bubbles:
		var c: Vector2i = su.local_to_map(su.to_local(h.to_global(b["pos"])))
		assert(not kiyi.has(c) or su_set.has(c), "kabarcık suda")
	h.free()


func test_col_spots() -> void:
	var h: Node2D = _load("col_ada")
	var k: Node2D = Col.new()
	k.setup(h)
	h.add_child(k)
	assert(k.lizards.size() >= 5 and k.lizards.size() <= Col.LIZARDS, "kertenkele %d" % k.lizards.size())
	assert(k.vultures.size() == Col.VULTURES)
	assert(k.weeds.size() >= 3 and k.weeds.size() <= Col.WEED_LANES, "çalı topu %d" % k.weeds.size())
	var iz := 0
	var goz := 0
	for g: Dictionary in k.glows:
		if g["kind"] == "iz":
			iz += 1
		elif g["kind"] == "goz":
			goz += 1
	assert(iz == Col.TRACKS and goz >= 5 and goz <= Col.EYES, "iz %d göz %d" % [iz, goz])
	for w: Dictionary in k.weeds:
		assert(Vector2(w["a"]).distance_to(w["b"]) >= 14 * 16 - 1)
	h.free()


func test_glow_timing() -> void:
	var it := {"kind": "isik", "pos": Vector2(100, 100), "r": 8.0, "ph": 0.3, "per": 10.0, "off": 0.0}
	var on := 0
	for i in range(100):
		if float(Parilti.wisp_state(it, float(i) * 0.1)[1]) > 0.05:
			on += 1
	assert(on > 15 and on < 60, "ışık zamanın bir kısmında yanar: %d" % on)
	var eye := {"per": 20.0, "off": 0.0}
	var lit := 0
	for i in range(200):
		if Parilti.eye_state(eye, float(i) * 0.1) > 0.05:
			lit += 1
	assert(lit > 20 and lit < 80, "göz arada görünür: %d" % lit)
	var track := {"pos": Vector2.ZERO, "ang": 0.0, "ph": 0.0, "per": 12.0, "off": 0.0}
	assert(Parilti.track_dots(track, 3.2).size() == Parilti.TRACK_DOTS)
	assert(Parilti.track_dots(track, 11.0).is_empty(), "iz söner")
