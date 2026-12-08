extends SceneTree

## Düşük can hırpalanma prototipi yakalayıcı (2026-12-02). GERÇEK karakter SpriteFrames'i + AnimatedSprite2D, yürüme klibi
## kare kare; 3 stil (A/B/C) x 3 karakter x 4 can düzeyi (3x büyük) + oyun boyutu şeridi (2x). Çıktı: out/kare_XX.png ->
## yap_gif.py birleştirir. Çalıştırma: yakala_run.ps1 (gizli masaüstü, yalıtılmış APPDATA).

const SHADER := "res://tools/proto_20261202/yarali_beden/yarali_beden.gdshader"
const CHARS: Array = [
	["res://assets/characters/talha_frames.tres", "idle_down", 3.0], ## dururken: A2 nefesi görünsün
	["res://assets/characters/buyucu_frames.tres", "walk_right", 8.0],
	["res://assets/characters/korsan_frames.tres", "walk_left", 13.0],
]
const STYLES: Array[int] = [0, 5, 6] ## 3. tur: A, A1 solgun, A2 solgun + bitkin (2. tur D1/D2 out/_v3_*) ## 2. tur: A (referans), D1, D2 - 1. tur A/B/C çıktısı out/_v2_*
const HP: Array[float] = [1.0, 0.6, 0.35, 0.10]
const STRIP_HP: Array[float] = [0.35, 0.10]
const BIG := 3
const SMALL := 2
const CELL_W := 40
const ROW_H := 44
const PAD := 16
const GAP := 24
const BLOCK_W := 520
const FPS := 8.0
const N_FRAMES := 24

var _items: Array = []
var _ref: Dictionary = {}
var _top_cache: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


static func damage_of(hp: float) -> float:
	return clampf((0.75 - hp) / 0.65, 0.0, 1.0)


func _run() -> void:
	await process_frame
	var shader := load(SHADER) as Shader
	var w: int = BLOCK_W * 3
	var h: int = PAD + 3 * ROW_H * BIG + GAP + ROW_H * SMALL + PAD
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)
	var grass_img: Image = (load("res://harita/Ground_grass.png") as Texture2D).get_image()
	if grass_img.is_compressed():
		grass_img.decompress()
	var bg := ColorRect.new()
	bg.color = grass_img.get_pixel(20, 30)
	bg.size = Vector2(w, h)
	vp.add_child(bg)
	print("SHOT cimen ", bg.color)
	for s in 3:
		var st: int = STYLES[s]
		var bx: int = s * BLOCK_W + PAD
		for ci in CHARS.size():
			for hi in HP.size():
				_add(vp, shader, st, ci, damage_of(HP[hi]), Vector2(bx + hi * CELL_W * BIG - 4 * BIG, PAD + ci * ROW_H * BIG), BIG)
		for ci in CHARS.size():
			for j in STRIP_HP.size():
				var x: int = bx + (ci * 2 + j) * CELL_W * SMALL - 4 * SMALL
				_add(vp, shader, st, ci, damage_of(STRIP_HP[j]), Vector2(x, PAD + 3 * ROW_H * BIG + GAP), SMALL)
	var out := ProjectSettings.globalize_path("res://tools/proto_20261202/yarali_beden/out")
	for f in N_FRAMES:
		var tt: float = float(f) / FPS
		for it: Dictionary in _items:
			_update(it, f, tt)
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("kare_%02d.png" % f))
	print("SHOT bitti ", N_FRAMES)
	quit()


func _add(vp: SubViewport, shader: Shader, style: int, ci: int, dmg: float, pos: Vector2, sc: int) -> void:
	var frames := load(CHARS[ci][0]) as SpriteFrames
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = frames
	spr.animation = StringName(CHARS[ci][1])
	spr.centered = false
	spr.position = pos
	spr.scale = Vector2(sc, sc)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("style", style)
	mat.set_shader_parameter("damage", dmg)
	mat.set_shader_parameter("seed", float(CHARS[ci][2]))
	mat.set_shader_parameter("breath", 1.0 if String(CHARS[ci][1]).begins_with("idle") else 0.0)
	mat.set_shader_parameter("mirror", -1.0 if String(CHARS[ci][1]).ends_with("_left") else 1.0)
	spr.material = mat
	vp.add_child(spr)
	_items.append({"spr": spr, "mat": mat, "frames": frames, "anim": StringName(CHARS[ci][1])})


func _update(it: Dictionary, f: int, tt: float) -> void:
	var spr: AnimatedSprite2D = it["spr"]
	var frames: SpriteFrames = it["frames"]
	var anim: StringName = it["anim"]
	var idx: int = int(tt * frames.get_animation_speed(anim)) % frames.get_frame_count(anim)
	spr.frame = idx
	var tex: Texture2D = frames.get_frame_texture(anim, idx)
	var rp := Vector2.ZERO
	if tex is AtlasTexture:
		rp = (tex as AtlasTexture).region.position
	var ref: Vector2 = _ref_for(frames)
	var ct: int = _central_top(tex)
	var mat: ShaderMaterial = it["mat"]
	mat.set_shader_parameter("region_pos", rp)
	mat.set_shader_parameter("anchor", Vector2(floorf(tex.get_width() * 0.5), float(ct) + (ref.y - ref.x)))
	mat.set_shader_parameter("t", tt)


## Bedenin "zıplama" izi: karenin orta 7 sütununda en üst opak piksel (kanatlar/silah yanlarda kalır).
func _central_top(tex: Texture2D) -> int:
	var key: String = str(tex.get_rid()) + str((tex as AtlasTexture).region if tex is AtlasTexture else Rect2())
	if _top_cache.has(key):
		return _top_cache[key]
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	var cx: int = img.get_width() / 2
	var top: int = 0
	var found := false
	for y in img.get_height():
		for x in range(cx - 3, cx + 4):
			if img.get_pixel(x, y).a > 0.5:
				top = y
				found = true
				break
		if found:
			break
	_top_cache[key] = top
	return top


## Karakterin dinlenme pozu (idle_down 0): x = orta üst, y = ayak tabanı (opak kutunun alt kenarı).
func _ref_for(frames: SpriteFrames) -> Vector2:
	if _ref.has(frames):
		return _ref[frames]
	var tex: Texture2D = frames.get_frame_texture(&"idle_down", 0)
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	var r := Vector2(float(_central_top(tex)), float(img.get_used_rect().end.y))
	_ref[frames] = r
	print("SHOT ref ", frames.resource_path, " ", r)
	return r
