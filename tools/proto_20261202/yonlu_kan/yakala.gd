extends SceneTree

## Yönlü kan prototipi yakalayıcı (2026-12-02). GERÇEK karakter SpriteFrames'i; her hücrede karakter 3 kez farklı yönden
## vurulur (acı karesi + 1 kare beyaz parlama), kan.gd darbenin TERSİNE sıçratır. Satırlar: Şimdiki / A Yelpaze / B Fışkırma,
## sütunlar: Talon / Flint / Elara (her satırda aynı darbeler). Sonra "hızlı ileri" (kare başı +1 sn): şimdiki kan 8 sn'de
## söner, yenisi 25 sn kalır. Çıktı out/kare_XX.png -> yap_gif.py. Çalıştırma: yakala_run.ps1 (gizli masaüstü).

const KAN := "res://tools/proto_20261202/yonlu_kan/kan.gd"
const CHARS: Array = [
	["res://assets/characters/talha_frames.tres", "idle_down", "hurt_down", 11],
	["res://assets/characters/korsan_frames.tres", "idle_down", "hurt_down", 31],
	["res://assets/characters/elara_frames.tres", "idle_down", "hurt_down", 53],
]
## Her karakter için 3 darbe yönü (saldırgandan kurbana) - yap_gif.py HITS ile aynı.
const HITS: Array = [
	[Vector2(1.0, 0.2), Vector2(-0.6, 0.8), Vector2(0.1, -1.0)],
	[Vector2(-1.0, 0.0), Vector2(0.3, 1.0), Vector2(0.8, -0.6)],
	[Vector2(0.7, 0.7), Vector2(-1.0, -0.25), Vector2(0.2, -1.0)],
]
const ROWS := 3 ## 0 şimdiki, 1 A, 2 B (kan.gd V)
const COLS := 3
const SC := 3
const CELL := Vector2i(128, 108)
const FEET := Vector2(64, 60)
const FPS := 12.5
const HIT_FRAMES: Array[int] = [6, 22, 38]
const N_REAL := 60 ## gerçek zamanlı kareler
const N_SKIP := 14 ## hızlı ileri: kare başı +1 sn

var _cells: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var w: int = CELL.x * SC * COLS
	var h: int = CELL.y * SC * ROWS
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)
	var grass_img: Image = (load("res://harita/Ground_grass.png") as Texture2D).get_image()
	if grass_img.is_compressed():
		grass_img.decompress()
	var grass := ColorRect.new()
	grass.color = grass_img.get_pixel(20, 30)
	grass.size = Vector2(w, h)
	vp.add_child(grass)
	var flash := Shader.new()
	flash.code = "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(1.0, 1.0, 1.0, texture(TEXTURE, UV).a); }"
	var flash_mat := ShaderMaterial.new()
	flash_mat.shader = flash
	var kan_script := load(KAN) as GDScript
	for row in ROWS:
		for ci in CHARS.size():
			var spec: Array = CHARS[ci]
			var frames := load(spec[0]) as SpriteFrames
			var anim := StringName(spec[1])
			var cell := Node2D.new()
			cell.position = Vector2(ci * CELL.x * SC, row * CELL.y * SC)
			cell.scale = Vector2(SC, SC)
			vp.add_child(cell)
			var kan: Node2D = kan_script.new()
			kan.set("variant", row)
			kan.position = FEET
			cell.add_child(kan) ## yer lekesi karakterin ALTINDA
			var feet_frame := _feet_ref(frames, anim)
			var spr := AnimatedSprite2D.new()
			spr.sprite_frames = frames
			spr.animation = anim
			spr.centered = false
			spr.position = FEET - feet_frame
			cell.add_child(spr)
			var air: Node2D = kan.get("air")
			air.position = FEET
			cell.add_child(air) ## havadaki damlalar karakterin ÜSTÜNDE
			_cells.append({"spr": spr, "kan": kan, "frames": frames, "anim": anim, "hurt": StringName(spec[2]),
				"seed": int(spec[3]) * 100 + row, "hits": HITS[ci]})
	var out := ProjectSettings.globalize_path("res://tools/proto_20261202/yonlu_kan/out")
	DirAccess.make_dir_recursive_absolute(out)
	var t := 0.0
	for f in N_REAL + N_SKIP:
		var dt: float = 1.0 / FPS if f < N_REAL else 1.0
		if f > 0:
			t += dt
		for c: Dictionary in _cells:
			_update(c, f, t, dt, flash_mat)
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("kare_%02d.png" % f))
	print("SHOT bitti ", N_REAL + N_SKIP, " t ", t)
	quit()


func _update(c: Dictionary, f: int, tt: float, dt: float, flash_mat: ShaderMaterial) -> void:
	var spr: AnimatedSprite2D = c["spr"]
	var frames: SpriteFrames = c["frames"]
	var kan: Node2D = c["kan"]
	var hi: int = HIT_FRAMES.find(f)
	var since: int = 99
	for hf in HIT_FRAMES:
		if f >= hf:
			since = f - hf
	if hi >= 0:
		kan.call("hit", c["hits"][hi], int(c["seed"]) * 10 + hi)
	elif f > 0:
		kan.call("advance", dt)
	if since <= 3:
		spr.animation = c["hurt"]
		spr.frame = mini(1, frames.get_frame_count(c["hurt"]) - 1)
		spr.material = flash_mat if since == 0 else null
	else:
		spr.animation = c["anim"]
		spr.material = null
		spr.frame = int(tt * frames.get_animation_speed(c["anim"])) % frames.get_frame_count(c["anim"])


## Karede ayak noktası: x = kare ortası (sprite hizası), y = opak alt kenar.
func _feet_ref(frames: SpriteFrames, anim: StringName) -> Vector2:
	var img: Image = frames.get_frame_texture(anim, 0).get_image()
	if img.is_compressed():
		img.decompress()
	return Vector2(floorf(img.get_width() * 0.5), float(img.get_used_rect().end.y))
