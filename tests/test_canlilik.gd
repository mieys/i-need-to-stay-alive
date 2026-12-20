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
	var frog: Texture2D = load("res://assets/canlilik/kurbaga.png")
	assert(frog.get_height() == 48, "kurbağa 2 satır 24 px")
	var img: Image = frog.get_image()
	var used: Rect2i = img.get_region(Rect2i(0, 0, 24, 24)).get_used_rect()
	assert(used.size.x <= 14 and used.size.y <= 12, "kurbağa küçük olmalı %s" % used)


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
	for i in range(30):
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
