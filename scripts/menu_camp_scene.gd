extends RefCounted


const SCREEN := Vector2(1920, 1080)
const MAP_K := 2.5
const CHAR_WORLD := 0.5
const CHAR_K := 2.2368375 * EntityScale.SIZE * CHAR_WORLD * MAP_K
const AYI_SIZE := 1.25
const BG_PATH := "res://assets/ui/ana_menu/nehir_kamp.png"
const WATER_PATH := "res://assets/ui/ana_menu/nehir_kamp_su.png"
const SHADER_PATH := "res://shaders/kamp_gunbatimi.gdshader"
const WaterFx := preload("res://scripts/water_fx.gd")
const FireAmbient := preload("res://scripts/fire_ambient.gd")
const MapProfiles := preload("res://scripts/map_profiles.gd")
const ADA_PROFIL := "dort_kose"
const WATER_SHADER_PATH := "res://shaders/kamp_su.gdshader"
const WORLD_ORIGIN := Vector2(1858, 1525)
const HARITA_OFFSET := Vector2(-2, 21)
const AKINTI_PATH := "res://assets/ui/ana_menu/nehir_kamp_akinti.png"
const AKINTI_DIZIN_PATH := "res://assets/ui/ana_menu/nehir_kamp_akinti_dizin.png"
const AKINTI_SHADER_PATH := "res://shaders/kamp_akinti.gdshader"
const AKINTI_FRAMES := 72
const AKINTI_FPS := 20.0 * IDLE_SLOW
const BITKI_PATH := "res://assets/ui/ana_menu/nehir_kamp_bitki.png"
const BITKI_VERI_PATH := "res://assets/ui/ana_menu/nehir_kamp_bitki_veri.png"
const BITKI_SHADER_PATH := "res://shaders/kamp_bitki.gdshader"
const BITKI_HIZ := 0.9 * 0.6
const FIRE_PATH := "res://assets/ui/ana_menu/gece_kamp_atesi.png"
const FIRE_FLAME_PATH := "res://assets/ui/ana_menu/gece_kamp_atesi_alev.png"
const FIRE_FRAME := Vector2(48, 80)
const FIRE_FRAMES := 6
const FIRE_FPS := 1000.0 / 120.0
const FIRE_FOOT := Vector2(408, 334)
const FIRE_BASE_AT := Vector2(22.5, 70.0)
const FIRE_BASE_SHADER_PATH := "res://shaders/kamp_ates_taban.gdshader"
const FIRE_SHADOW_CENTER := Vector2(21.5, 57.0)
const FIRE_SHADOW_BANDS := [[Vector2(23.0, 14.0), 0.16], [Vector2(21.0, 12.5), 0.22]]
const PROPS := [
	["res://assets/ui/ana_menu/kamp_esya_kilic.png", Vector2(383, 283)],
	["res://assets/ui/ana_menu/kamp_esya_canta.png", Vector2(436, 285)],
]
const LIGHT_POS := Vector2(408, 316)
const SKY := {
	"dusk_color": Color(0.40, 0.48, 0.70), "gold_color": Color(0.58, 0.66, 0.88), "desat": 0.25, "dim": 0.66, "vignette": 0.38,
	"vignette_center": Vector2(0.56, 0.62), "warm_glow": Color(0.04, 0.06, 0.10), "haze_color": Color(0.02, 0.03, 0.06),
	"fire_color": Color(1.0, 0.38, 0.15), "fire_core": Color(1.0, 0.55, 0.28), "fire_strength": 0.8, "fire_lum": 0.4,
	"fire_radius": 351.0, "fire_falloff": 1.25, "fire_halo": 0.05,
	"fire_wide_radius": 752.0, "fire_wide_strength": 0.22, "fire_bloom": 0.09, "fire_bloom_radius": 88.0, "water_fire": 0.5,
	"water_tint": Color(0.46, 0.55, 0.80), "sky_far": Color(0.18, 0.24, 0.40), "sky_near": Color(0.42, 0.52, 0.78),
	"sky_amount": 1.0,
}
const FIREFLY_COUNT := 12
const IDLE_SLOW := 0.35
const PARTY := [
	[7, "sit_down", Vector2(395, 285)],
	[3, "death_left", Vector2(415, 279), 0.88],
	[4, "sit_right", Vector2(362, 327)],
	[8, "sit_left", Vector2(463, 328)],
	[2, "read_left", Vector2(468, 371)],
	[1, "res://assets/ui/ana_menu/talon_olta.png", Vector2(415, 243)],
]
const ROD_TEX_PATH := "res://assets/ui/ana_menu/talon_olta_kamis.png"
const TALON_FIST := Vector2(17, 28)
const ROD_GRIP := Vector2(24, 25)
const ROD_TIP := Vector2(8, 1)
const MESALE_BODY_PATH := "res://assets/ui/ana_menu/mesale_govde.png"
const MESALE_FLAME_PATH := "res://assets/ui/ana_menu/mesale_alev.png"
const MESALE_FOOT := Vector2(427, 246)
const MESALE_FRAME := Vector2(10, 56)
const MESALE_FLAME_AT := 26.0
const MESALE_LIGHT := {"lamp_radius": 175.0, "lamp_strength": 0.95, "lamp_bloom": 0.10}
const FISHING := {"giris": Vector2(390.0, 233.0)}
const UYKU_ID := 3
const UYKU_ORTU_PATH := "res://assets/ui/ana_menu/matthew_battaniye.png"
const UYKU_Z_AT := Vector2(9, 33)
const UYKU_NEFES_ALAN := Rect2i(20, 0, 15, 41)
const NEFES_SURE := 3.4
const NEFES_ORAN := 0.42
const HudTheme := preload("res://scripts/hud_theme.gd")
const DOG := ["ayi", "uyku_left", Vector2(480, 301)]
const BABAANNE := ["res://assets/ui/ana_menu/babaanne_oturur_sag.png", Vector2(360, 363), 2.0]


static func char_k(id: int) -> float:
	var sc: Vector2 = Characters.get_def(id).get("scale", Vector2(2.2368375, 2.2368375))
	return sc.x * EntityScale.SIZE * CHAR_WORLD * MAP_K


static func build(stage: Control, with_sound: bool = true) -> void:
	var bg := TextureRect.new()
	bg.name = "SceneBg"
	bg.texture = load(BG_PATH)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var su := ShaderMaterial.new()
	su.shader = load(WATER_SHADER_PATH)
	su.set_shader_parameter("su_mesafe", load(WaterFx.MESAFE_TEX))
	su.set_shader_parameter("su_akis", load(WaterFx.AKIS_TEX))
	su.set_shader_parameter("doku_origin", WaterFx.TEX_ORIGIN + HARITA_OFFSET)
	su.set_shader_parameter("doku_size", WaterFx.TEX_WORLD_SIZE)
	su.set_shader_parameter("dunya_origin", WORLD_ORIGIN)
	su.set_shader_parameter("dunya_size", SCREEN / MAP_K)
	su.set_shader_parameter("dalgacik_acik", UISound.gfx_ground_detail)
	su.set_shader_parameter("zaman_olcek", IDLE_SLOW)
	var ada: Dictionary = MapProfiles.get_profile(ADA_PROFIL)
	su.set_shader_parameter("hr_su_ayar", ada.get("su_ayar", Vector4(0.575, 1.0, 1.0, 0.0)))
	su.set_shader_parameter("hr_yesil_uyum", float(ada.get("yesil_uyum", 0.0)))
	bg.material = su
	stage.add_child(bg)
	bg.position = Vector2.ZERO
	bg.size = SCREEN
	if with_sound:
		var ates_sesi: AudioStreamPlayer = FireAmbient.new()
		ates_sesi.name = "CampFireSound"
		ates_sesi.set("menu", true)
		stage.add_child(ates_sesi)
	var akinti := ColorRect.new()
	akinti.name = "NehirAkinti"
	akinti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var amat := ShaderMaterial.new()
	amat.shader = load(AKINTI_SHADER_PATH)
	amat.set_shader_parameter("dizin", load(AKINTI_DIZIN_PATH))
	amat.set_shader_parameter("serit", load(AKINTI_PATH))
	amat.set_shader_parameter("dunya_size", SCREEN / MAP_K)
	amat.set_shader_parameter("kare_sayisi", float(AKINTI_FRAMES))
	amat.set_shader_parameter("fps", AKINTI_FPS)
	akinti.material = amat
	stage.add_child(akinti)
	akinti.position = Vector2.ZERO
	akinti.size = SCREEN
	var bitki := TextureRect.new()
	bitki.name = "Bitkiler"
	bitki.texture = load(BITKI_PATH)
	bitki.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bitki.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bitki.stretch_mode = TextureRect.STRETCH_SCALE
	bitki.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bmat := ShaderMaterial.new()
	bmat.shader = load(BITKI_SHADER_PATH)
	bmat.set_shader_parameter("veri", load(BITKI_VERI_PATH))
	bmat.set_shader_parameter("dunya_size", SCREEN / MAP_K)
	bmat.set_shader_parameter("hiz", BITKI_HIZ)
	bitki.material = bmat
	stage.add_child(bitki)
	bitki.position = Vector2.ZERO
	bitki.size = SCREEN
	var items: Array = []
	var uyku_z: Vector2 = Vector2(-1, -1)
	var mesale := GroundProp.new(load(MESALE_BODY_PATH), CHAR_K)
	mesale.position = (MESALE_FOOT * MAP_K - Vector2(MESALE_FRAME.x * 0.5, MESALE_FRAME.y) * CHAR_K).floor()
	items.append([MESALE_FOOT.y, mesale])
	var fire := SheetAnim.new(load(FIRE_PATH), FIRE_FRAME, FIRE_FRAMES, FIRE_FPS, CHAR_K)
	fire.name = "CampFireBase"
	fire.position = (FIRE_FOOT * MAP_K - FIRE_BASE_AT * CHAR_K).floor()
	var fire_mat := ShaderMaterial.new()
	fire_mat.shader = load(FIRE_BASE_SHADER_PATH)
	fire.material = fire_mat
	var fire_shadow := FireContactShadow.new(FIRE_SHADOW_CENTER, FIRE_SHADOW_BANDS, CHAR_K)
	fire_shadow.position = fire.position
	items.append([FIRE_FOOT.y, fire_shadow])
	for pr: Array in PROPS:
		var ptex: Texture2D = load(str(pr[0]))
		var prop := GroundProp.new(ptex, CHAR_K)
		prop.position = ((pr[1] as Vector2) * MAP_K - Vector2(ptex.get_width() * CHAR_K * 0.5, ptex.get_height() * CHAR_K)).floor()
		items.append([(pr[1] as Vector2).y, prop])
	var pet_spec: Array = load("res://scripts/pet_catalog.gd").FRAMES.get(DOG[0], [])
	if not pet_spec.is_empty():
		var dog := CampSprite.new(load(str(pet_spec[0])) as SpriteFrames, str(DOG[1]), AYI_SIZE * MAP_K)
		dog.place_at(DOG[2] * MAP_K)
		items.append([(DOG[2] as Vector2).y, dog])
	var bab := CampSprite.new(null, str(BABAANNE[0]), CHAR_K, 0.0, 1.3)
	bab.strip_fps = float(BABAANNE[2])
	bab.breath = NEFES_SURE
	bab.place_at((BABAANNE[1] as Vector2) * MAP_K)
	items.append([(BABAANNE[1] as Vector2).y, bab])
	for i in range(PARTY.size()):
		var p: Array = PARTY[i]
		var sf := load(str(Characters.get_def(int(p[0])).get("frames", ""))) as SpriteFrames
		if sf == null:
			continue
		var ck: float = char_k(int(p[0])) * (float(p[3]) if p.size() > 3 else 1.0)
		var s := CampSprite.new(sf, str(p[1]), ck, 4.0 / (4.0 * IDLE_SLOW), i * 0.83)
		s.place_at((p[2] as Vector2) * MAP_K)
		items.append([(p[2] as Vector2).y, s])
		if int(p[0]) == UYKU_ID:
			s.cover = load(UYKU_ORTU_PATH) as Texture2D
			s.cover_breath = UYKU_NEFES_ALAN
			s.breath = NEFES_SURE * 1.25
			uyku_z = s.position + UYKU_Z_AT * ck
		if int(p[0]) == 1:
			var rod := FishingRod.new(load(ROD_TEX_PATH) as Texture2D, s.position + (TALON_FIST - ROD_GRIP) * ck, ROD_TIP,
					FISHING["giris"] * MAP_K, ck)
			items.append([(p[2] as Vector2).y - 0.1, rod])
	items.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for it: Array in items:
		stage.add_child(it[1])
	var grade := ColorRect.new()
	grade.name = "SunsetGrade"
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PATH)
	mat.set_shader_parameter("water_mask", load(WATER_PATH))
	mat.set_shader_parameter("stage_size", SCREEN)
	mat.set_shader_parameter("world_size", SCREEN / MAP_K)
	mat.set_shader_parameter("fire_pos", LIGHT_POS * MAP_K)
	for key: String in SKY:
		mat.set_shader_parameter(key, SKY[key])
	mat.set_shader_parameter("lamp_pos", (MESALE_FOOT - Vector2(0, MESALE_FLAME_AT)) * MAP_K)
	for key: String in MESALE_LIGHT:
		mat.set_shader_parameter(key, MESALE_LIGHT[key])
	grade.material = mat
	stage.add_child(grade)
	grade.position = Vector2.ZERO
	grade.size = SCREEN
	stage.add_child(fire)
	var flame := SheetAnim.new(load(FIRE_FLAME_PATH), FIRE_FRAME, FIRE_FRAMES, FIRE_FPS, CHAR_K)
	flame.name = "CampFlame"
	flame.position = fire.position
	stage.add_child(flame)
	var mflame := SheetAnim.new(load(MESALE_FLAME_PATH), MESALE_FRAME, 6, 1000.0 / 150.0, CHAR_K)
	mflame.name = "MesaleAlev"
	mflame.position = mesale.position
	stage.add_child(mflame)
	if uyku_z.x >= 0.0:
		var zz := SleepZ.new()
		zz.name = "UykuZzz"
		zz.position = uyku_z.floor()
		stage.add_child(zz)
	if FIREFLY_COUNT > 0:
		var ff := Fireflies.new(FIREFLY_COUNT, MAP_K, CHAR_K)
		ff.name = "Fireflies"
		stage.add_child(ff)
		ff.position = Vector2.ZERO
		ff.size = SCREEN


class SheetAnim extends Control:
	var tex: Texture2D = null
	var frame_size: Vector2 = Vector2.ZERO
	var count: int = 1
	var fps: float = 8.0
	var k: float = 4.0
	var cols: int = 0

	func _init(t: Texture2D, fsz: Vector2, n: int, speed: float, scale_k: float, grid_cols: int = 0) -> void:
		tex = t
		frame_size = fsz
		count = n
		fps = speed
		k = scale_k
		cols = grid_cols
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		size = fsz * scale_k

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if tex == null:
			return
		var i: int = int(Time.get_ticks_msec() * 0.001 * fps) % count
		var cell := Vector2(i, 0) if cols <= 0 else Vector2(i % cols, i / cols)
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, frame_size * k), Rect2(cell * frame_size, frame_size))


class CampSprite extends Control:
	var frames: SpriteFrames = null
	var tex: Texture2D = null
	var cover: Texture2D = null
	var cover_breath: Rect2i = Rect2i()
	var breath: float = 0.0
	var anim: StringName = &"idle_down"
	var idle_anim: StringName = &"idle_down"
	var k: float = 4.0
	var hold: int = -1
	var rest: float = 0.0
	var strip_n: int = 1
	var strip_fps: float = 4.0
	var _t: float = 0.0
	var _used: Rect2i = Rect2i()
	var _fsize: Vector2 = Vector2.ZERO
	var _rhythm: PackedInt32Array = PackedInt32Array()
	var _rhythm_fps: float = 4.0
	var _idle_frames: PackedInt32Array = PackedInt32Array()
	var _loop_frames: PackedInt32Array = PackedInt32Array()
	var _loop_fps: float = 1.4

	func _init(sf: SpriteFrames, clip: String, scale_k: float, rest_sec: float = 0.0, phase: float = 0.0) -> void:
		frames = sf
		k = scale_k
		_t = phase
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if sf == null:
			if clip.begins_with("res://"):
				tex = load(clip) as Texture2D
				if tex != null:
					var im: Image = tex.get_image()
					strip_n = maxi(1, im.get_width() / maxi(1, im.get_height()))
					_measure(im.get_region(Rect2i(0, 0, im.get_height(), im.get_height())))
			return
		var dir: String = "down"
		for d: String in ["down", "left", "right", "up"]:
			if clip.ends_with("_" + d) or clip.ends_with("_" + d + ".png"):
				dir = d
		idle_anim = StringName("idle_" + dir) if sf.has_animation("idle_" + dir) else &"idle_down"
		if clip.begins_with("res://"):
			tex = load(clip) as Texture2D
			if tex == null:
				return
			var img: Image = tex.get_image()
			strip_n = maxi(1, img.get_width() / maxi(1, img.get_height()))
			strip_fps = sf.get_animation_speed(idle_anim) * IDLE_SLOW
			if strip_n == 1:
				hold = 0
				_learn_rhythm()
			_measure(img.get_region(Rect2i(0, 0, img.get_height(), img.get_height())))
			return
		anim = StringName(clip) if sf.has_animation(clip) else &"idle_down"
		if String(anim).begins_with("sit_"):
			hold = frames.get_frame_count(anim) - 1
			_learn_rhythm()
		elif String(anim).begins_with("death_"):
			hold = frames.get_frame_count(anim) - 1
		elif String(anim).begins_with("read_"):
			var rn: int = frames.get_frame_count(anim)
			for i in range(1 if rn > 2 else 0, rn):
				_loop_frames.append(i)
			_loop_fps = frames.get_animation_speed(anim) * IDLE_SLOW
		elif String(anim).begins_with("eat_"):
			rest = rest_sec
			_learn_rhythm()
			_rhythm.clear()
		_measure(frames.get_frame_texture(anim, _loop_frames[0] if not _loop_frames.is_empty() else maxi(hold, 0)).get_image())

	func _learn_rhythm() -> void:
		var n: int = frames.get_frame_count(idle_anim)
		if n < 2:
			return
		_rhythm_fps = frames.get_animation_speed(idle_anim) * IDLE_SLOW
		var top0: int = -1
		for i in range(n):
			var im: Image = frames.get_frame_texture(idle_anim, i).get_image()
			if im.is_compressed():
				im.decompress()
			var top: int = im.get_used_rect().position.y
			if top0 < 0:
				top0 = top
			_rhythm.append(clampi(top - top0, 0, 1))
			if top >= top0:
				_idle_frames.append(i)

	func _measure(img: Image) -> void:
		if img.is_compressed():
			img.decompress()
		_used = img.get_used_rect()
		_fsize = Vector2(img.get_width(), img.get_height())
		size = _fsize * k

	func place_at(foot: Vector2) -> void:
		position = (foot - Vector2(_used.position.x + _used.size.x * 0.5, _used.end.y) * k).floor()

	func _ready() -> void:
		set_process(hold < 0 or not _rhythm.is_empty() or breath > 0.0)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _pick() -> Array:
		if hold >= 0:
			return [anim, hold]
		if not _loop_frames.is_empty():
			return [anim, _loop_frames[int(_t * _loop_fps) % _loop_frames.size()]]
		var n: int = maxi(1, frames.get_frame_count(anim))
		var spd: float = maxf(1.0, frames.get_animation_speed(anim))
		if rest <= 0.0:
			if String(anim).begins_with("sleep_") or String(anim).begins_with("uyku_"):
				spd *= IDLE_SLOW
			return [anim, int(_t * spd) % n]
		var play: float = n / spd
		var ph: float = fmod(_t, play + rest)
		if ph < play:
			return [anim, mini(int(ph * spd), n - 1)]
		if _idle_frames.is_empty():
			return [anim, 0]
		var j: int = int((ph - play) * frames.get_animation_speed(idle_anim) * IDLE_SLOW) % _idle_frames.size()
		return [idle_anim, _idle_frames[j]]

	func _draw() -> void:
		if frames == null and tex == null:
			return
		var sw: float = maxf(12.0, _used.size.x * 0.7)
		var cx: float = _used.position.x + _used.size.x * 0.5
		draw_rect(Rect2((cx - sw * 0.5) * k, (_used.end.y - 1) * k, sw * k, 2 * k), Color(0, 0, 0, 0.28))
		var dst := Rect2(Vector2.ZERO, _fsize * k)
		if tex != null and strip_n > 1:
			var fi: int = int(_t * strip_fps) % strip_n
			draw_texture_rect_region(tex, dst, Rect2(fi * _fsize.x, 0, _fsize.x, _fsize.y))
			return
		var t: Texture2D = tex
		if t == null:
			var pk: Array = _pick()
			t = frames.get_frame_texture(pk[0], pk[1])
		var off: int = 0 if _rhythm.is_empty() else _rhythm[int(_t * _rhythm_fps) % _rhythm.size()]
		var inhale: bool = breath > 0.0 and fmod(_t, breath) < breath * NEFES_ORAN
		if breath > 0.0 and cover_breath.size.x == 0:
			off = 1 if inhale else 0
		if off == 0:
			draw_texture_rect(t, dst, false)
			if cover != null:
				draw_texture_rect(cover, dst, false)
				if inhale and cover_breath.size.x > 0:
					var r := Rect2(cover_breath)
					draw_texture_rect_region(cover, Rect2((r.position - Vector2(0, 1)) * k, r.size * k), r)
			return
		var split: int = _used.position.y + int(_used.size.y * 0.5)
		var w: float = _fsize.x
		draw_texture_rect_region(t, Rect2(0, split * k, w * k, (_fsize.y - split) * k), Rect2(0, split, w, _fsize.y - split))
		if off < 0:
			draw_texture_rect_region(t, Rect2(0, (split - 1) * k, w * k, k), Rect2(0, split - 1, w, 1))
		draw_texture_rect_region(t, Rect2(0, off * k, w * k, split * k), Rect2(0, 0, w, split))


class SleepZ extends Control:
	const F: Font = preload("res://assets/fonts/m5x7.ttf")
	const PERIOD := 5.4
	const COUNT := 3
	const RISE := 72.0
	const DRIFT := 28.0
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for i in range(COUNT):
			var ph: float = fmod(_t / PERIOD + float(i) / COUNT, 1.0)
			var a: float = sin(ph * PI)
			var col: Color = HudTheme.TEXT
			col.a = a * 0.85
			var fs: int = 16 if ph < 0.5 else 32
			var at := Vector2(ph * DRIFT + sin(ph * TAU) * 3.0, -ph * RISE).round()
			draw_string(F, at, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


class FishingRod extends Control:
	const LINE_DARK := Color8(4, 8, 20)
	const LINE_MID := Color8(17, 21, 32)
	const LINE_LIGHT := Color8(22, 26, 36)
	const RIPPLE := Color(0.80, 0.90, 1.0)
	var tex: Texture2D
	var origin: Vector2
	var tip: Vector2
	var entry: Vector2
	var px: float = 4.0
	var _t: float = 0.0

	func _init(t: Texture2D, o: Vector2, tip_px: Vector2, e: Vector2, pixel: float) -> void:
		tex = t
		origin = o
		px = pixel
		tip = o + (tip_px + Vector2(0.5, 0.5)) * pixel
		entry = e
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _cell(p: Vector2) -> Vector2:
		return origin + ((p - origin) / px).floor() * px

	func _cells(a: Vector2, b: Vector2, sag: float = 0.0) -> Array[Vector2]:
		var out: Array[Vector2] = []
		var n: int = maxi(1, int(ceil(maxf(absf(b.x - a.x), absf(b.y - a.y)) / px)))
		for i in range(n + 1):
			var f: float = float(i) / n
			var c: Vector2 = _cell(a.lerp(b, f) + Vector2(0, sag * 4.0 * f * (1.0 - f)))
			if out.is_empty() or out[-1] != c:
				out.append(c)
		return out

	func _draw() -> void:
		var twitch: bool = fmod(_t, 3.7) < 0.3
		var e: Vector2 = entry + Vector2(0, px if twitch else 0.0)
		var ph: float = fmod(_t, 2.4) / 2.4
		if ph < 0.6:
			var r: float = 2.0 + ph / 0.6 * 5.0
			var a: float = 0.45 * (1.0 - ph / 0.6)
			for i in range(16):
				var ang: float = TAU * i / 16.0
				var c: Vector2 = _cell(e + Vector2(cos(ang) * r * px, sin(ang) * r * px * 0.45 + px))
				draw_rect(Rect2(c, Vector2(px, px)), Color(RIPPLE, a))
		var cells := _cells(tip, e, px * 1.5)
		for i in range(cells.size()):
			var f: float = float(i) / maxf(1.0, cells.size() - 1.0)
			var m: float = 1.0 - absf(f - 0.5) * 2.0
			var col: Color = LINE_LIGHT if m > 0.6 else (LINE_MID if m > 0.3 else LINE_DARK)
			draw_rect(Rect2(cells[i], Vector2(px, px)), col)
		var dir: Vector2 = (e - tip).normalized()
		for j in range(1, 3):
			var c: Vector2 = _cell(e + dir * px * j * 1.2)
			if c != cells[-1]:
				draw_rect(Rect2(c, Vector2(px, px)), Color(LINE_MID, 0.55 - 0.2 * j))
		draw_texture_rect(tex, Rect2(origin, tex.get_size() * px), false)

class Fireflies extends Control:
	const GLOW_N := 15
	var cell: float = 3.0
	var _flies: Array[Dictionary] = []
	var _glow: ImageTexture = null
	var _t: float = 0.0

	func _init(count: int, map_k: float, cell_px: float) -> void:
		cell = cell_px
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		_glow = _make_glow()
		var rng := RandomNumberGenerator.new()
		rng.seed = 1115
		var tries: int = 0
		while _flies.size() < count and tries < 500:
			tries += 1
			var w := Vector2(rng.randf_range(354.0, 586.0), rng.randf_range(175.0, 379.0))
			if ((w - Vector2(410.0, 321.0)) / Vector2(75.0, 55.0)).length() < 1.0:
				continue
			_flies.append({
				"pos": w * map_k, "ax": rng.randf_range(4.0, 11.0) * map_k, "ay": rng.randf_range(3.0, 8.0) * map_k,
				"sx": rng.randf_range(0.04, 0.09), "sy": rng.randf_range(0.05, 0.11), "ph": rng.randf_range(0.0, TAU),
				"per": rng.randf_range(2.8, 5.4), "off": rng.randf_range(0.0, 5.0),
			})

	static func _make_glow() -> ImageTexture:
		var img := Image.create(GLOW_N, GLOW_N, false, Image.FORMAT_RGBA8)
		var c := Vector2(7, 7)
		for y in range(GLOW_N):
			for x in range(GLOW_N):
				var d: float = Vector2(x, y).distance_to(c)
				var a: float = 0.0
				if d <= 1.5:
					a = 0.45
				elif d <= 3.5:
					a = 0.2
				elif d <= 6.0:
					a = 0.08
				img.set_pixel(x, y, Color(0.84, 1.0, 0.40, a))
		img.set_pixel(7, 7, Color(1.0, 1.0, 0.82, 1.0))
		return ImageTexture.create_from_image(img)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var gs := Vector2(GLOW_N, GLOW_N) * cell
		for f: Dictionary in _flies:
			var per: float = f["per"]
			var s: float = fmod(_t + float(f["off"]), per) / per
			var b: float = smoothstep(0.0, 0.25, s) * (1.0 - smoothstep(0.5, 0.8, s))
			if b <= 0.02:
				continue
			var ph: float = f["ph"]
			var p: Vector2 = f["pos"] + Vector2(sin(_t * float(f["sx"]) * TAU + ph) * float(f["ax"]), sin(_t * float(f["sy"]) * TAU + ph * 1.7) * float(f["ay"]))
			p = (p / cell).floor() * cell
			draw_texture_rect(_glow, Rect2(p - Vector2(7, 7) * cell, gs), false, Color(1, 1, 1, b * 0.9))


class FireContactShadow extends Control:
	var center: Vector2
	var bands: Array
	var k: float

	func _init(c: Vector2, b: Array, scale_k: float) -> void:
		center = c
		bands = b
		k = scale_k
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for band: Array in bands:
			var r: Vector2 = band[0]
			var col := Color(0, 0, 0, float(band[1]))
			for yi in range(-int(ceil(r.y)), int(ceil(r.y))):
				var yc: float = yi + 0.5
				if absf(yc) >= r.y:
					continue
				var hw: float = r.x * sqrt(1.0 - (yc / r.y) * (yc / r.y))
				var x0: float = roundf(center.x - hw)
				var x1: float = roundf(center.x + hw)
				if x1 > x0:
					draw_rect(Rect2(x0 * k, (center.y + yi) * k, (x1 - x0) * k, k), col)


class GroundProp extends Control:
	var tex: Texture2D = null
	var k: float = 2.0
	var shadow: bool = true

	func _init(t: Texture2D, scale_k: float, with_shadow: bool = true) -> void:
		tex = t
		k = scale_k
		shadow = with_shadow
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if tex != null:
			size = Vector2(tex.get_width(), tex.get_height()) * k

	func _draw() -> void:
		if tex == null:
			return
		var sz := Vector2(tex.get_width(), tex.get_height()) * k
		if shadow:
			draw_rect(Rect2(sz.x * 0.15, sz.y - 2.0 * k, sz.x * 0.7, 3.0 * k), Color(0, 0, 0, 0.3))
		draw_texture_rect(tex, Rect2(Vector2.ZERO, sz), false)
