extends Node2D

## FRAGMAN SAHNESİ "Evde aile" (madde 793-794, 2026-11-19). OYUNA BAĞLI DEĞİL: editörde ev_aile.tscn'i açıp F6 ile oynat.
## Kullanıcı: "büyükanne, Oakley ve Hadime yemek pişirsin; salonda Elara, Aldric ve Lyra; sağdaki yatak odasında Talon uzanıyor;
## Matthew ve Assasin salonun girişine yakın kısımda kovalamaca (koşma animasyonu, odada dolanıp dursunlar). Mutlu, cozy aile
## ortamı; ev hasar almasın, dışarıda yaratık olmasın; oyunun içinden değil, ayrı sahne."
## v2 (madde 794): "karakterlerin gölgesi; Hadime ve Oakley tezgahta baltayla değil el hareketleriyle yemek yapsın, bir şeyler alıp
## mutfağa götürsün (yiyecek malzemeleri asset paketlerinden); arada büyükannenin yanında durup kazana baksınlar, daha doğal ve soft
## olsun, hep hareketli olmasınlar."
##
## Gerçek ev iç mekanı (HouseInterior: B yerleşimi, ışık + pencere + derinlik + babaanne), dünya / Main / yaratık / kuşatma YOK.
## Oyuncu düğümü yok: iç mekan elle görünür yapılır, kuşatma düğümü durdurulur (ev canı değişmez), açılış (deprem) hiç başlamaz
## (_intro_wanted Main ister). Karakterler kukla: AnimatedSprite2D + karakterin kendi SpriteFrames/ölçeği + ayak gölgesi
## (Characters.DEFS, GroundShadow), "npc_actors" grubunda (eşya derinliği oyuncular gibi, babaanne onları selamlamaz).
## v3 (madde 798): "ortam çok karanlık, gündüz olsun; kovalamaca çok looplu ve hızlı - rastgele konumlara aynı hızda kovalansınlar;
## Talon da oturma odasında olsun; köpek de Assasin ve Matthew ile oynuyor gibi görünsün".
## Video: tools/fragman/sahneler/ev_aile_video.ps1 (gizli masaüstünde Movie Maker -> MP4). Kare: ev_aile_capture.gd.

const HouseInteriorScript := preload("res://scripts/house_interior.gd")
const AtmosphereMath := preload("res://scripts/atmosphere_math.gd")
const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")

## Karakter kimlikleri (scripts/characters.gd DEFS)
const TALON := 1
const OAKLEY := 2
const MATTHEW := 3
const LYRA := 4
const ASSASIN := 5 ## Kestrel (assasin_frames). Vampir çocuk (Nox) istenirse 13
const ALDRIC := 7
const ELARA := 8
const HADIME := 14

## Işık: 0 gündüz .. 1 gece (v3: gündüz; v2'nin akşam üstü 0,55 "çok karanlık" bulundu)
@export_range(0.0, 1.0) var karanlik: float = 0.0
## Babaannenin işi (babaanne_npc.gd activity_at): 360 = akşam yemeği (kazan karıştırır / tezgahta doğrar)
@export var babaanne_saati: float = 360.0
## Kamera: 0 = evin tamamı ekrana sığar; > 0 sabit zoom
@export var kamera_zoom: float = 0.0
@export var kamera_merkez: Vector2 = Vector2(320.0, 184.0) ## iç mekan yereli
@export var kovalama_hizi: float = 48.0 ## ikisi de AYNI hız, dünya px/sn (v2'nin 92'si "çok hızlı")
@export var yurume_hizi: float = 30.0 ## mutfaktakiler: yavaş, sakin (dünya px/sn)
@export var babaanne_konussun: bool = false ## sohbet balonları (fragmanda yazı istenmezse kapalı)
## Ortam ışığı YALNIZ bu sahnede (v3: "ortam çok karanlık, gündüz vakti olsun"): oyunun gündüz iç ortamı 0,66/0,60/0,56 (madde 791,
## cozy_ev_light.gd AMBIENT_DAY) fragman için loş kaldı. Işık betiğinden SONRA her kare yazılır (process_priority). Kapatınca oyunun değeri.
## v4 (madde 801): 0,88 + oyunun gündüz lamba/pencere ışıkları "aşırı parlak, garip" -> ortam 0,78 ve sahnedeki ışık kaynakları +
## pencere yelpazeleri ISIK_CARPANI ile kısılır (oyunun ayarları değişmez).
@export var ortami_ez: bool = true
@export var ortam_rengi: Color = Color(0.78, 0.75, 0.71)
@export_range(0.0, 1.0) var isik_carpani: float = 0.55

## Sağ yatak odasındaki mavi tek kişilik yatak (gen_cozy_ev.py "yatak_mavi" (21+K, 4) -> karo (32, 4) = yerel (512, 64))
const BLUE_BED_ORIGIN := Vector2(512.0, 64.0)
const BLUE_BED_TEX: Texture2D = preload("res://harita/Ev içi/Yatak_mavi.png")
const BLUE_BED_QUILT := Rect2(0.0, 30.0, 32.0, 19.0)
const BED_FEET := Vector2(16.0, 40.0) ## kuklanın ayak noktası (yorganın altında kalır): başı yastıkta

## Kovalamaca alanı: salonun girişe yakın kısmı (iç mekan yereli, ayak). v3: Matthew rastgele noktalara, Assasin İZİNDEN aynı hızla
## (dibine kadar yaklaşıyordu).
## v4 (madde 801, "kovalamaca çok kötü, rastgele değil, aralarında hiç mesafe yok"): alan genişledi (lamba - okuma köşesi arası),
## v5 (madde 802): Assasin doğrudan Matthew'a koşar, Matthew Assasin'den uzağa düz koşular + çalım (bkz. _process).
const PLAY_RECT := Rect2(318.0, 204.0, 160.0, 104.0) ## halının alt kısmı dahil (Talon şömine yanında); sağ: yatak odası duvarı (x 480, y < 224)
const PLAY_MIN_LEG := 70.0
const STOP_GAP := 26.0 ## Assasin yalnız bundan yakında durur (pratikte hiç)
const REACT_DELAY := 0.9 ## Assasin Matthew'un bu kadar önceki konumuna koşar
const MIN_HARD := 22.0 ## Matthew'un Assasin'e kesin en yakın mesafesi
const JUKE_GAP := 44.0 ## Assasin bu kadar yaklaşınca Matthew çalım atar (yeni kaçış yönü)
const CLEAR_GAP := 50.0 ## kaçış yolunun Assasin'den en az açıklığı
const START_GAP := 70.0
## Köpek (Matthew'un evcil köpeği, assets/pets/dog): oyundaki gibi kök x1, gölge 10.5x3.6, ayak = kök + 9.5 * BODY_REL
const DOG_FRAMES := "res://assets/pets/dog/dog_frames.tres"
const DOG_SHADOW := Vector2(10.5, 3.6)
const DOG_SHADOW_Y := 9.5
const DOG_SPEED := 62.0
const DOG_ACCEL := 180.0 ## px/sn^2: yumuşak hızlanma / yavaşlama
const DOG_TURN_HOLD := 0.18 ## yön bu kadar süre değişik kalmalı (sağ-sol titremesi yok)
## Talon salonda: şöminenin önündeki halıda, sehpanın önünde yere oturmuş, çocuklara bakar
## v5 (madde 802, "Talon şömineye yaklaşıp şömineye doğru baksın"): şöminenin sağından yürüyüp önünde durur, ateşe bakar
const TALON_START := Vector2(446.0, 128.0)
const BAB_SHADOW_Y := 25.0 ## babaannenin gölge çizgisi (oyuncular 32.5)
const SEAT_LIFT := Vector2(0.0, -4.0) ## koltuktakiler (Elara, Aldric) oyunun açılış koltuk noktasından bu kadar yukarıda
const TALON_FIRE := Vector2(410.0, 123.0)

## Yiyecekler: Pazar Meydani Assetleri/Objects.png (kasalar, ekmek sepeti) + Avci_esyalari / House_interior karoları, kırpılmış
## (tools/fragman/sahneler/yiyecek/). Proje içe aktarmasına girmeden okunur (Image.load_from_file) - komut satırı koşusunda da çalışır.
const FOOD_DIR := "res://tools/fragman/sahneler/yiyecek/"
## v5 (madde 802, "Oakley bir şeyleri taşımasın, sahne doğal halinde dursun (sebze meyve eklemediğin hali)"): kiler / pazar kasaları
## KALKTI. Hadime evin KENDİ erzak rafından (mutfak arka duvarı, x 160..224) oyunun kendi küçük karolarını getirir (un çuvalı, tahıl
## sepeti, somun); Oakley taşımaz: tezgahta durur, arada babaannenin yanına gidip kazana bakar.
## MUTFAK (yerel ayak noktaları). İş tezgahı ("tezgah", karo (13,9) 3x2: x 208..256, y 144..176); babaanne kazanın önünde (240, 122)
## yukarı bakar, arada arka tezgahta (294, 110) doğrar. Şarap fıçısı x 160..192, y 128..176.
const COOKS := {
	HADIME: {
		"prep": Vector2(203.0, 170.0), "prep_face": "right",
		"pantry": Vector2(184.0, 121.0), "pantry_face": "up",
		"to_pantry": [Vector2(199.0, 140.0)],
		"pot": Vector2(213.0, 127.0), "to_pot": [Vector2(203.0, 140.0)],
		"table_item": Vector2(218.0, 158.0),
		"items": ["un_cuvali", "tahil_sepeti", "somun"],
		"delay": 2.0,
	},
	OAKLEY: {
		"prep": Vector2(266.0, 170.0), "prep_face": "left",
		"pot": Vector2(267.0, 127.0), "to_pot": [Vector2(266.0, 142.0)],
		"delay": 6.0,
	},
}
## "hazırla" klibi: shrug_<yön> karelerinden (eller bel hizasında açılıp kapanır) - balta YOK (chop_ baltalı)
const PREP_FRAMES := [0, 1, 0, 2, 1]
const PREP_FPS := 3.0

var house: HouseInterior = null
var inner: Node2D = null
var _family: Node2D = null
var _light: CozyEvLight = null
var _log_gap: bool = OS.get_environment("FRAGMAN_LOG") == "1" ## doğrulama: saniyede bir Matthew-Assasin en yakın mesafe
var _gap_min: float = INF
var _log_prev: Array = []
var _log_moved: Array = [0.0, 0.0]
var _matthew: Node2D = null
var _assasin: Node2D = null
var _dog: Node2D = null
var _m_target: Vector2 = Vector2.INF
var _m_pause: float = 0.0
var _m_hist: Array = [] ## [zaman, konum] - Assasin'in gecikmeli hedefi
var _juke_cd: float = 0.0
var _dog_vel: Vector2 = Vector2.ZERO
var _dog_running: bool = false
var _dog_dir: String = "down"
var _dog_dir_t: float = 0.0
var _dog_clip_changes: int = 0 ## doğrulama (FRAGMAN_LOG)
var _dog_target: Vector2 = Vector2.ZERO
var _dog_mode_t: float = 0.0
var _dog_mode: int = 0 ## 0 Matthew'un yanında, 1 Assasin'in yanında, 2 aralarında
var _dog_side: float = 1.0
var _t: float = 0.0
var _food: Dictionary = {} ## ad -> ImageTexture


func _ready() -> void:
	house = HouseInteriorScript.new()
	add_child(house)
	inner = house._interior_instance
	inner.visible = true
	var siege: Node = house.get_siege()
	if siege != null:
		siege.process_mode = Node.PROCESS_MODE_DISABLED
	var light: CozyEvLight = inner.get_node_or_null("EvIciIsik") as CozyEvLight
	if light != null:
		light.clock_override = _time_for_darkness(karanlik)
	_light = light
	process_priority = 100 ## ışık betiğinin _process'inden sonra (ortam rengini o yazıyor)
	_setup_camera()
	_family = Node2D.new()
	_family.name = "Aile"
	_family.y_sort_enabled = true
	_family.z_index = 1
	inner.add_child(_family)
	_place_family()
	_remove_wall_lanterns.call_deferred()
	_setup_babaanne.call_deferred()


## v5 (madde 802, kullanıcı: şöminenin sağ ve solundaki 2 yıldız ışık kaynağını kaldır): "fener" (Interior_objects.png 30,6 2x2;
## gen_cozy_ev.py (11+K,3) ve (16+K,3)) karoları iç mekandan + derinlik ön kopyalarından silinir, ışıkları kapatılır. YALNIZ bu sahnede.
const LANTERN_TEX := "Interior_objects.png"
const LANTERN_BLOCK := Rect2i(30, 6, 2, 2)


func _remove_wall_lanterns() -> void:
	var layers: Array[TileMapLayer] = []
	for c: Node in inner.get_children():
		if c is TileMapLayer:
			layers.append(c)
	var occ: Node = inner.get_node_or_null("DepthOccluders")
	if occ != null and "fronts" in occ:
		for f: Dictionary in occ.get("fronts"):
			if f.get("front") is TileMapLayer:
				layers.append(f["front"])
	var erased: int = 0
	for layer: TileMapLayer in layers:
		if layer.tile_set == null:
			continue
		for cell: Vector2i in layer.get_used_cells():
			var src := layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
			if src == null or src.texture == null or src.texture.resource_path.get_file() != LANTERN_TEX:
				continue
			if LANTERN_BLOCK.has_point(layer.get_cell_atlas_coords(cell)):
				layer.erase_cell(cell)
				erased += 1
	if _light != null:
		for d: Dictionary in _light.source_lights():
			if d["key"] == "fener":
				(d["light"] as PointLight2D).enabled = false
	if _log_gap:
		print("FRAGMAN fener karosu silindi: %d" % erased)


func _time_for_darkness(k: float) -> float:
	if k <= 0.001:
		return 60.0
	var best_t: float = AtmosphereMath.DUSK_END
	var best_d: float = INF
	var t: float = AtmosphereMath.DAY_END - 60.0
	while t <= AtmosphereMath.DUSK_END:
		var d: float = absf(AtmosphereMath.darkness(t) - k)
		if d < best_d:
			best_d = d
			best_t = t
		t += 0.5
	return best_t


func _setup_camera() -> void:
	var cam := Camera2D.new()
	cam.name = "FragmanKamera"
	add_child(cam)
	cam.global_position = inner.global_position + kamera_merkez
	var z: float = kamera_zoom
	if z <= 0.0:
		var vs: Vector2 = get_viewport().get_visible_rect().size
		z = minf(vs.x / 640.0, vs.y / 304.0)
	cam.zoom = Vector2(z, z)
	cam.make_current()


func _setup_babaanne() -> void:
	var bab: BabaanneNpc = house.get_babaanne()
	if bab == null:
		return
	bab._clock_override = babaanne_saati
	if not babaanne_konussun:
		bab._since_said = -INF ## konuşma aralığı hiç dolmaz
		bab.set("_mutter_cd", INF)
	## babaannenin de ayak gölgesi (oyunda NPC'lerde yok; oyuncu karakterleriyle aynı piksel elips)
	## v7 (madde 804, "babaanne uçuyor gibi, gölgesi aşağıda"): babaanne karelerinde ayak tabanı oyuncu karakterlerinden ~3 dünya px yukarıda
	## (ölçüldü) -> gölge çizgisi 32.5 yerine BAB_SHADOW_Y
	_add_shadow(bab, {"ground_shadow": Vector2(16.5, 6.25), "ground_shadow_y": BAB_SHADOW_Y}, bab.get_node_or_null("AnimatedSprite2D"))


func food_tex(item: String) -> Texture2D:
	if not _food.has(item):
		var img := Image.load_from_file(ProjectSettings.globalize_path(FOOD_DIR + item + ".png"))
		_food[item] = ImageTexture.create_from_image(img) if img != null else null
	return _food[item]


func _food_sprite(item: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = item
	s.texture = food_tex(item)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s


## Kukla: oyuncunun görüntüsüyle aynı (kök x0,5, sprite ölçeği/ofseti karakter tanımından, ayak gölgesi), ayak noktasına yerleşir.
func _actor(char_id: int, clip: String, feet: Vector2, speed: float = 1.0, shadow: bool = true) -> Node2D:
	var def: Dictionary = Characters.get_def(char_id)
	var root := Node2D.new()
	root.name = String(def.get("name", "Karakter"))
	root.scale = Vector2(0.5, 0.5)
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load(String(def["frames"])) as SpriteFrames
	spr.scale = (def.get("scale", Vector2(2.2368375, 2.2368375)) as Vector2) * EntityScale.SIZE
	spr.offset = def.get("offset", Vector2(0.0, -5.0))
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(spr)
	if shadow:
		_add_shadow(root, def, spr)
	root.add_to_group(NpcActor.GROUP)
	_family.add_child(root)
	set_feet(root, feet)
	if spr.sprite_frames.has_animation(clip):
		spr.play(clip)
	else:
		push_warning("%s: '%s' klibi yok" % [root.name, clip])
		spr.play("idle_down")
	spr.speed_scale = speed
	spr.frame = randi() % maxi(1, spr.sprite_frames.get_frame_count(spr.animation))
	return root


## Oyuncudaki gibi "Shadow" düğümü sprite'tan ÖNCE (altında çizilir); GroundShadow.apply_to betiği takar ve konumlar.
func _add_shadow(host: Node2D, def: Dictionary, spr: Node) -> void:
	if host.get_node_or_null("Shadow") != null:
		return
	var sh := Node2D.new()
	sh.name = "Shadow"
	host.add_child(sh)
	if spr != null:
		host.move_child(sh, spr.get_index())
	if not GroundShadow.apply_to(sh, def):
		sh.queue_free()


static func set_feet(n: Node2D, feet: Vector2) -> void:
	n.position = feet - Vector2(0.0, DepthOccludersScript.FEET_OFFSET)


static func feet_of(n: Node2D) -> Vector2:
	return n.position + Vector2(0.0, DepthOccludersScript.FEET_OFFSET)


func _place_family() -> void:
	## SALON: Elara ve Aldric şöminenin önündeki koltuklarda, Lyra kitaplığın önünde kitap okur
	_seat(ELARA, 0)
	_seat(ALDRIC, 2) ## intro_spot: 0 ve 2 = şömine koltukları (1 ayakta)
	_actor(LYRA, "read_down", Vector2(352.0, 126.0), 0.6)
	## SALON: Talon halıda, sehpanın önünde yere oturmuş (v2'de sağ yatak odasında yatıyordu: _in_bed hâlâ duruyor)
	_talon_to_fire(_actor(TALON, "idle_left", TALON_START, 0.6))
	## KOVALAMACA + KÖPEK
	var m0 := Vector2(PLAY_RECT.position.x + PLAY_RECT.size.x * 0.65, PLAY_RECT.position.y + PLAY_RECT.size.y * 0.5)
	_matthew = _actor(MATTHEW, "idle_left", m0)
	_assasin = _actor(ASSASIN, "idle_right", m0 - Vector2(START_GAP, 0.0))
	_dog = _dog_actor(m0 + Vector2(20.0, 14.0))
	_dog_target = feet_of_dog(_dog)
	## MUTFAK: babaanne kazanda (kendi işi); Oakley ve Hadime: hazırla -> kilerden malzeme -> tezgah -> kazana koy, babaannenin
	## yanında kazana bak -> tezgah (iki döngü yarım tur kaymalı)
	for id: int in COOKS:
		var cfg: Dictionary = COOKS[id]
		var n: Node2D = _actor(id, "idle_" + String(cfg["prep_face"]), cfg["prep"])
		## v4: tezgahta el hareketi YOK ("shrug tekrarlıyor, el hareketi yapmasınlar") - _add_prep_clips kullanılmıyor
		_cook_loop(n, cfg)


## Kuklaya özel SpriteFrames kopyası + "hazirla_<yön>" (shrug karelerinden): oyunun kaynak dosyası değişmez.
func _add_prep_clips(spr: AnimatedSprite2D) -> void:
	var sf: SpriteFrames = spr.sprite_frames.duplicate() as SpriteFrames
	for d: String in ["down", "left", "right", "up"]:
		var src: String = "shrug_" + d
		var dst: String = "hazirla_" + d
		if not sf.has_animation(src) or sf.has_animation(dst):
			continue
		sf.add_animation(dst)
		sf.set_animation_loop(dst, true)
		sf.set_animation_speed(dst, PREP_FPS)
		for i: int in PREP_FRAMES:
			if i < sf.get_frame_count(src):
				sf.add_frame(dst, sf.get_frame_texture(src, i))
	spr.sprite_frames = sf


func _dog_actor(feet: Vector2) -> Node2D:
	var root := Node2D.new()
	root.name = "Kopek"
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load(DOG_FRAMES) as SpriteFrames
	spr.offset = Vector2(0.0, 2.0)
	spr.scale = Vector2.ONE * EntityScale.SIZE
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(spr)
	_add_shadow(root, {"ground_shadow": DOG_SHADOW, "ground_shadow_y": DOG_SHADOW_Y}, spr)
	_family.add_child(root)
	root.position = feet - Vector2(0.0, DOG_SHADOW_Y * EntityScale.BODY_REL)
	spr.play("idle_down")
	return root


static func feet_of_dog(n: Node2D) -> Vector2:
	return n.position + Vector2(0.0, DOG_SHADOW_Y * EntityScale.BODY_REL)


func _in_bed(char_id: int, bed_origin: Vector2) -> void:
	## Yatakta uzanan: başı yastıkta, göğsünden aşağısı yorganın altında (babaannenin uykusu gibi: ayakta kare + üstte yorgan).
	## Yorgan = yatağın kendi sanatından kıvrım + mavi örtü + ayak ucu (Yatak_mavi.png satır 30..48). Gölge yok (yatağın içinde).
	var n: Node2D = _actor(char_id, "idle_down", bed_origin + BED_FEET, 0.45, false)
	## yatağın derinlik ön kopyası onu örtmesin (babaanne uyurken de gruptan çıkar, madde 313)
	n.remove_from_group(NpcActor.GROUP)
	var quilt := Sprite2D.new()
	quilt.name = n.name + "Yorgan"
	quilt.texture = BLUE_BED_TEX
	quilt.region_enabled = true
	quilt.region_rect = BLUE_BED_QUILT
	quilt.centered = false
	quilt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	quilt.z_index = 1 ## aile katmanında kuklanın üstünde
	quilt.position = bed_origin + Vector2(0.0, BLUE_BED_QUILT.position.y)
	_family.add_child(quilt)


func _seat(char_id: int, index: int) -> void:
	var spot: Dictionary = house.intro_spot(index)
	if spot.is_empty():
		return
	## koltuktakinin gölgesi koltuğun altında kalır, gerek yok
	## v6 (madde 803, "Aldric ile Elara'yı biraz yukarı kaydır, koltuktan kaymış gibi duruyorlar"): oyunun koltuk noktası + SEAT_LIFT
	var n: Node2D = _actor(char_id, "ride_" + String(spot["face"]), (spot["feet"] as Vector2) + SEAT_LIFT, 1.0, false)
	## yukarı kayınca ayak koltuğun taban çizgisinin gerisinde kalıyor -> derinlik ön kopyası koltuğu ÖNÜNE çiziyordu (görünmez oldular);
	## oturan koltuğun içinde: derinlik grubundan çıkar (yataktaki gibi), aile katmanında (z 1) koltuğun üstünde çizilir
	n.remove_from_group(NpcActor.GROUP)


# ------------------------------------------------------------------ mutfak döngüsü

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


func _play(n: Node2D, clip: String, face: String, speed: float = 1.0) -> void:
	var spr: AnimatedSprite2D = n.get_node("AnimatedSprite2D")
	var name_: String = clip + "_" + face
	if not spr.sprite_frames.has_animation(name_):
		name_ = "idle_" + face
	if spr.animation != name_:
		spr.play(name_)
	spr.speed_scale = speed
	_update_carry(n, face)


## Tek seferlik klip (pickup) sonuna kadar
func _play_once(n: Node2D, clip: String, face: String, speed: float = 1.0) -> void:
	var spr: AnimatedSprite2D = n.get_node("AnimatedSprite2D")
	var name_: String = clip + "_" + face
	if not spr.sprite_frames.has_animation(name_):
		return
	spr.play(name_)
	spr.frame = 0
	spr.speed_scale = speed
	_update_carry(n, face)
	var total: float = 0.0
	for i in spr.sprite_frames.get_frame_count(name_):
		total += spr.sprite_frames.get_frame_duration(name_, i)
	await _wait(total / maxf(0.01, spr.sprite_frames.get_animation_speed(name_) * speed))


func _walk(n: Node2D, pts: Array) -> void:
	for target: Vector2 in pts:
		while is_inside_tree():
			var here: Vector2 = feet_of(n)
			var to: Vector2 = target - here
			if to.length() < 0.5:
				break
			var face: String = ("right" if to.x > 0.0 else "left") if absf(to.x) >= absf(to.y) else ("down" if to.y > 0.0 else "up")
			_play(n, "walk", face, 0.75)
			var step: float = yurume_hizi * get_process_delta_time()
			set_feet(n, here + to.limit_length(step))
			await get_tree().process_frame


## Elde taşınan yiyecek: kuklanın çocuğu (kök x0,5 -> ölçek 2), yöne göre önde / yanda / arkada (sırtı dönükken gövdenin arkasında)
func _hold(n: Node2D, item: String) -> void:
	_drop(n)
	if item == "":
		return
	var s := _food_sprite(item)
	s.name = "Tasinan"
	s.scale = Vector2(2.0, 2.0)
	n.add_child(s)
	_update_carry(n, "down")


func _drop(n: Node2D) -> void:
	var s: Node = n.get_node_or_null("Tasinan")
	if s != null:
		n.remove_child(s)
		s.queue_free()


func _update_carry(n: Node2D, face: String) -> void:
	var s: Sprite2D = n.get_node_or_null("Tasinan") as Sprite2D
	if s == null:
		return
	## dünya px ofseti ayaktan: göğüs hizası (~11 px yukarı); kök ayağın FEET_OFFSET yukarısında ve x0,5 ölçekli
	var off := Vector2(0.0, -11.0)
	match face:
		"left":
			off.x = -7.0
		"right":
			off.x = 7.0
		"up":
			off.y = -13.0
	s.position = (off + Vector2(0.0, DepthOccludersScript.FEET_OFFSET)) * 2.0
	s.z_index = -1 if face == "up" else 1


func _cook_loop(n: Node2D, cfg: Dictionary) -> void:
	if not cfg.has("pantry"):
		await _helper_loop(n, cfg)
		return
	var table_item: Sprite2D = null
	var trip: int = 0
	var prep: Vector2 = cfg["prep"]
	var pf: String = cfg["prep_face"]
	_play(n, "idle", pf, 0.6)
	await _wait(float(cfg["delay"]) + randf_range(3.0, 5.0))
	while is_inside_tree():
		var items: Array = cfg["items"]
		var item: String = items[trip % items.size()]
		trip += 1
		## 1) kilere: malzemeyi al
		await _walk(n, cfg["to_pantry"] + [cfg["pantry"]])
		_play(n, "idle", cfg["pantry_face"])
		await _wait(0.6)
		await _play_once(n, "pickup", cfg["pantry_face"], 0.8)
		_hold(n, item)
		_play(n, "idle", cfg["pantry_face"])
		await _wait(0.5)
		## 2) tezgaha getir, bırak, elleriyle hazırla
		var back: Array = (cfg["to_pantry"] as Array).duplicate()
		back.reverse()
		await _walk(n, back + [prep])
		_play(n, "idle", pf)
		await _wait(0.4)
		_drop(n)
		table_item = _food_sprite(item)
		table_item.z_index = 1
		table_item.position = cfg["table_item"]
		_family.add_child(table_item)
		_play(n, "idle", pf, 0.6)
		await _wait(randf_range(7.0, 9.0))
		## 3) hazırlananı kazana götür: babaannenin yanında kazana koyar, bir süre durup bakar
		if is_instance_valid(table_item):
			table_item.queue_free()
		_hold(n, item)
		await _walk(n, cfg["to_pot"] + [cfg["pot"]])
		_play(n, "idle", "up", 0.6)
		await _wait(0.8)
		_drop(n) ## kazana
		await _wait(randf_range(5.0, 7.0))
		## 4) tezgaha dön, biraz daha hazırla
		var back_pot: Array = (cfg["to_pot"] as Array).duplicate()
		back_pot.reverse()
		await _walk(n, back_pot + [prep])
		_play(n, "idle", pf, 0.6)
		await _wait(randf_range(4.0, 6.0))


func _talon_to_fire(n: Node2D) -> void:
	await _wait(1.2)
	await _walk(n, [TALON_FIRE])
	_play(n, "idle", "up", 0.5) ## ateşe bakar


## Taşımayan yardımcı (Oakley, v5): tezgahta sakin durur, arada babaannenin yanına gidip kazana bakar, döner.
func _helper_loop(n: Node2D, cfg: Dictionary) -> void:
	var prep: Vector2 = cfg["prep"]
	var pf: String = cfg["prep_face"]
	_play(n, "idle", pf, 0.6)
	await _wait(float(cfg["delay"]) + randf_range(3.0, 5.0))
	while is_inside_tree():
		await _walk(n, cfg["to_pot"] + [cfg["pot"]])
		_play(n, "idle", "up", 0.6)
		await _wait(randf_range(6.0, 8.0))
		var back: Array = (cfg["to_pot"] as Array).duplicate()
		back.reverse()
		await _walk(n, back + [prep])
		_play(n, "idle", pf, 0.6)
		await _wait(randf_range(8.0, 12.0))


# ------------------------------------------------------------------ kovalamaca + köpek

func _process(delta: float) -> void:
	_t += delta
	if ortami_ez and _light != null and _light.ambient != null:
		_light.ambient.color = ortam_rengi
		for d: Dictionary in _light.source_lights() + _light.window_day_lights():
			var l: PointLight2D = d["light"]
			l.energy *= isik_carpani
	if _matthew == null:
		return
	var v: float = kovalama_hizi
	## v5 (madde 802, "Assasin Matthew'u kovalıyormuş gibi görünmüyor, rastgele tuhaf hareket ediyorlar"): okunur kovalamaca.
	##  - ASSASIN hep DOĞRUDAN Matthew'a koşar (yüzü ona dönük), aynı hız; STOP_GAP'te durur (dibine girmez).
	##  - MATTHEW DÜZ çizgilerle kaçar: hedef, Assasin'den UZAĞA bakan (±80 derece) uzun bir koşu; varınca yenisi. Assasin JUKE_GAP'e
	##    girince keskin yana/geri ÇALIM (yeni kaçış hedefi). Uzaktayken arada kısa durup dönüp bakar (takılma).
	## (v3-v4'ün iz takibi + kavisli gezinme "rastgele, tuhaf" görünüyordu: kovalayan kaçanın yüzüne değil eski yoluna koşuyordu.)
	var m: Vector2 = feet_of(_matthew)
	var a: Vector2 = feet_of(_assasin)
	var gap: float = m.distance_to(a)
	_juke_cd -= delta
	if _m_pause > 0.0:
		_m_pause -= delta
		_face(_matthew, "idle", a - m, 0.8)
		if gap < JUKE_GAP + 20.0:
			_m_pause = 0.0
			_m_target = _run_target(m, a)
	else:
		var reached: bool = not _m_target.is_finite() or m.distance_to(_m_target) < 4.0
		var cornered: bool = gap < JUKE_GAP and _juke_cd <= 0.0
		if reached or cornered:
			if reached and gap > 95.0 and randf() < 0.35:
				_m_pause = randf_range(0.5, 0.9) ## takılır: durup kovalayana bakar
			_m_target = _run_target(m, a)
			if cornered:
				_juke_cd = 0.7
		if _m_pause <= 0.0:
			## (denendi: panik hızlanması x1,35 - dar alanda ara yine açılmadı, Matthew onun etrafında döndü)
			var mv: float = v
			var step: Vector2 = (_m_target - m).limit_length(mv * delta)
			## kesin sınır: Assasin'e MIN_HARD'dan fazla yaklaşan adım atılmaz (yeni kaçış hedefi)
			if (m + step).distance_to(a) < MIN_HARD and (m + step).distance_to(a) < gap:
				_m_target = _run_target(m, a)
				step = (_m_target - m).limit_length(mv * delta)
				if (m + step).distance_to(a) < gap:
					step = (m - a).normalized() * mv * delta
			m = (m + step).clamp(PLAY_RECT.position, PLAY_RECT.end)
			set_feet(_matthew, m)
			_face(_matthew, "run", step, mv / 64.0)
	## ASSASIN TEPKİ GECİKMESİ: Matthew'un REACT_DELAY sn önceki konumuna koşar (aynı hız). Düz kaçışta ara ~v*gecikme, çalımda
	## Assasin bir an eski yöne devam eder (çalım yemiş gibi), sonra döner. (Doğrudan kovalamada ara hep 25 px'e kapanıyordu.)
	_m_hist.append([_t, m])
	while _m_hist.size() > 2 and float(_m_hist[1][0]) <= _t - REACT_DELAY:
		_m_hist.pop_front()
	var aim: Vector2 = _m_hist[0][1]
	var to_m: Vector2 = m - a
	gap = to_m.length()
	var to_aim: Vector2 = aim - a
	if gap > STOP_GAP and to_aim.length() > 1.0:
		var sp: float = v * clampf((gap - STOP_GAP) / 8.0, 0.0, 1.0)
		var st: Vector2 = to_aim.limit_length(sp * delta)
		a += st
		set_feet(_assasin, a)
		_face(_assasin, "run", st, maxf(0.6, sp / 64.0))
	else:
		_face(_assasin, "idle", to_m, 0.8)
	_process_dog(delta, m, a)
	if _log_gap:
		_gap_min = minf(_gap_min, m.distance_to(a))
		if _log_prev.size() == 2:
			_log_moved[0] += m.distance_to(_log_prev[0])
			_log_moved[1] += a.distance_to(_log_prev[1])
		_log_prev = [m, a]
		if int(_t) != int(_t - delta):
			var dd: Vector2 = feet_of_dog(_dog)
			print("FRAGMAN t=%d en_yakin=%.1f yol_m=%.0f yol_a=%.0f mx=%.0f kopek_klip_degisimi=%d" % [int(_t), _gap_min, _log_moved[0],
				_log_moved[1], m.x, _dog_clip_changes])
			_gap_min = INF
			_log_moved = [0.0, 0.0]
			_dog_clip_changes = 0


## Matthew'un kaçış hedefi: alandan adaylar; Assasin'den uzağa bakan (yön kosinüsü > 0,2), yolu ondan en az STOP_GAP + 6 geçen,
## en az PLAY_MIN_LEG uzun; puan = uzunluk + uzaklaşma + rastgele. Yoksa (köşe) gevşetilir: yana/çapraz geri, açıklık STOP_GAP.
func _run_target(from: Vector2, chaser: Vector2) -> Vector2:
	var r: Rect2 = PLAY_RECT.grow(-8.0)
	var away: Vector2 = (from - chaser).normalized() if from.distance_to(chaser) > 0.5 else Vector2.RIGHT
	for pass_i in 2:
		var best := Vector2.INF
		var best_s: float = -INF
		for i in 40:
			var p := Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))
			var leg: Vector2 = p - from
			if leg.length() < PLAY_MIN_LEG * (1.0 if pass_i == 0 else 0.6):
				continue
			var c: float = leg.normalized().dot(away)
			if c < (0.2 if pass_i == 0 else -0.6):
				continue
			var clear: float = Geometry2D.get_closest_point_to_segment(chaser, from, p).distance_to(chaser)
			## yol kovalayanın şu anki mesafesinden fazla ona yaklaşmasın (zaten yakınken sabit açıklık şartı hiçbir adayı geçirmiyor,
			## hep merkeze dönüp onun etrafında dönüyordu)
			var now_gap: float = from.distance_to(chaser)
			if clear < minf(CLEAR_GAP if pass_i == 0 else STOP_GAP + 12.0, now_gap - (2.0 if pass_i == 0 else 6.0)):
				continue
			var sc: float = leg.length() * 0.5 + c * 40.0 + p.distance_to(chaser) * 0.4 + randf() * 45.0
			if sc > best_s:
				best_s = sc
				best = p
		if best.is_finite():
			return best
	return r.get_center() + away * 30.0


## Köpek (v5: "çok laglı, bacakları oynamadan ilerliyor, sağa sola dönerek laglanıyor"): hedef her karede kıpırdadığı için koş/dur
## arasında gidip geliyor, her geçişte koşu klibi 0. kareden başlıyordu (bacak oynamıyor) ve küçük vektörler yönü sağ-sol
## çeviriyordu. Şimdi: ivmeli hız (yumuşak hızlanma/yavaşlama), koş/dur EŞİKLİ (24 px'te koşar, 10 px'te durur), yön değişimi
## en az DOG_TURN_HOLD sn sürmeli, koşu klibi kesilmeden devam eder (hız = animasyon hızı).
func _process_dog(delta: float, m: Vector2, a: Vector2) -> void:
	_dog_mode_t -= delta
	if _dog_mode_t <= 0.0:
		_dog_mode = randi() % 3
		_dog_side = -_dog_side
		_dog_mode_t = randf_range(2.5, 4.5)
	var focus: Vector2 = m if _dog_mode == 0 else (a if _dog_mode == 1 else (m + a) * 0.5)
	_dog_target = focus + Vector2(18.0 * _dog_side, 10.0)
	_dog_target = Vector2(clampf(_dog_target.x, PLAY_RECT.position.x - 6.0, PLAY_RECT.end.x + 6.0),
		clampf(_dog_target.y, PLAY_RECT.position.y, PLAY_RECT.end.y + 4.0))
	var d: Vector2 = feet_of_dog(_dog)
	var to: Vector2 = _dog_target - d
	var dist: float = to.length()
	if _dog_running and dist < 10.0:
		_dog_running = false
	elif not _dog_running and dist > 24.0:
		_dog_running = true
	var want_v: Vector2 = to.normalized() * DOG_SPEED * clampf(dist / 30.0, 0.35, 1.0) if _dog_running else Vector2.ZERO
	_dog_vel = _dog_vel.move_toward(want_v, DOG_ACCEL * delta)
	_dog.position += _dog_vel * delta
	var spd: float = _dog_vel.length()
	var spr: AnimatedSprite2D = _dog.get_node("AnimatedSprite2D")
	var look: Vector2 = _dog_vel if spd > 8.0 else (focus - d)
	var dir: String = _dir_of(look, _dog_dir)
	if dir != _dog_dir:
		_dog_dir_t += delta
		if _dog_dir_t >= DOG_TURN_HOLD:
			_dog_dir = dir
			_dog_dir_t = 0.0
	else:
		_dog_dir_t = 0.0
	var clip: String
	if spd > 14.0:
		clip = "run_" + _dog_dir
		spr.speed_scale = clampf(spd / DOG_SPEED, 0.6, 1.2)
	elif String(spr.animation).begins_with("howl") and spr.is_playing():
		return
	elif spd < 4.0 and randf() < delta * 0.2:
		clip = "howl_" + ("left" if look.x < 0.0 else "right")
		spr.speed_scale = 1.0
	else:
		clip = "idle_" + _dog_dir
		spr.speed_scale = 1.0
	if spr.animation != clip and spr.sprite_frames.has_animation(clip):
		var keep: bool = String(spr.animation).get_slice("_", 0) == clip.get_slice("_", 0)
		var fr: int = spr.frame
		spr.play(clip)
		if keep:
			spr.frame = fr ## aynı klip türünde yön değişti: adım kaldığı yerden
		_dog_clip_changes += 1


## Yön adı (aşağı/yukarı/sol/sağ); baskın eksen belirgin değilse önceki yön kalır (titreme yok).
static func _dir_of(v: Vector2, prev: String) -> String:
	if absf(v.x) > absf(v.y) * 1.3:
		return "right" if v.x > 0.0 else "left"
	if absf(v.y) > absf(v.x) * 1.3:
		return "down" if v.y > 0.0 else "up"
	return prev


## Yön seçimi (hareket / bakış vektöründen) + klip; aynı klipte kareyi koru (yön değişince adım atlamasın)
func _face(n: Node2D, clip: String, dir_v: Vector2, speed: float) -> void:
	var spr: AnimatedSprite2D = n.get_node("AnimatedSprite2D")
	var cur: String = String(spr.animation)
	var face: String = cur.get_slice("_", cur.get_slice_count("_") - 1) if "_" in cur else "down"
	if absf(dir_v.x) > absf(dir_v.y) * 1.2:
		face = "right" if dir_v.x > 0.0 else "left"
	elif absf(dir_v.y) > absf(dir_v.x) * 1.2:
		face = "down" if dir_v.y > 0.0 else "up"
	var want: String = clip + "_" + face
	if not spr.sprite_frames.has_animation(want):
		want = clip + ("_left" if dir_v.x < 0.0 else "_right")
		if not spr.sprite_frames.has_animation(want):
			return
	if cur != want:
		var same_clip: bool = cur.begins_with(clip + "_")
		var fr: int = spr.frame
		spr.play(want)
		if same_clip:
			spr.frame = fr
	spr.speed_scale = speed
