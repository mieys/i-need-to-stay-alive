extends SceneTree

## Parçalanma prototipi yakalayıcı (2026-12-02). GERÇEK karakter SpriteFrames'i: karakter durur, 1 kare beyaz darbe parlaması,
## sonra parcala.gd o anki kareyi keser ve saçar. Sütun A = ağır darbe (soldan, parçalar sağa), B = patlama (her yöne);
## satırlar = 3 farklı karakter (düz duran / yandan / kanatlı). Çıktı out/kare_XX.png -> yap_gif.py. Çalıştırma: yakala_run.ps1.

const GIB := "res://tools/proto_20261202/parcalanma/parcala.gd"
const CHARS: Array = [
	["res://assets/characters/talha_frames.tres", "idle_down", 11],
	["res://assets/characters/buyucu_frames.tres", "idle_right", 23],
	["res://assets/characters/melek_frames.tres", "idle_down", 37],
]
const SC := 3
const CELL := Vector2i(128, 92)
const FEET: Array[Vector2] = [Vector2(42, 62), Vector2(64, 66)]
const FPS := 12.5
const N_FRAMES := 56
const F_BURST := 6
const FADE_AT := 2.6

var _cells: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var w: int = CELL.x * SC * 2
	var h: int = CELL.y * SC * CHARS.size()
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)
	## Ground_grass.png bir atlas (düz doku değil) - önceki prototiplerdeki gibi çimen rengi (yarali_beden/yakala.gd)
	var grass_img: Image = (load("res://harita/Ground_grass.png") as Texture2D).get_image()
	if grass_img.is_compressed():
		grass_img.decompress()
	var grass := ColorRect.new()
	grass.color = grass_img.get_pixel(20, 30)
	grass.size = Vector2(w, h)
	vp.add_child(grass)
	var flash := Shader.new()
	flash.code = "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(1.0, 1.0, 1.0, texture(TEXTURE, UV).a); }"
	var gib_script := load(GIB) as GDScript
	for ci in CHARS.size():
		var frames := load(CHARS[ci][0]) as SpriteFrames
		var anim := StringName(CHARS[ci][1])
		for col in 2:
			var cell := Node2D.new()
			cell.position = Vector2(col * CELL.x * SC, ci * CELL.y * SC)
			cell.scale = Vector2(SC, SC)
			vp.add_child(cell)
			var feet_frame := _feet_ref(frames, anim)
			var spr := AnimatedSprite2D.new()
			spr.sprite_frames = frames
			spr.animation = anim
			spr.centered = false
			spr.position = FEET[col] - feet_frame
			cell.add_child(spr)
			var gib: Node2D = gib_script.new()
			gib.position = FEET[col]
			gib.set("fade_at", FADE_AT)
			cell.add_child(gib)
			var mat := ShaderMaterial.new()
			mat.shader = flash
			_cells.append({"spr": spr, "gib": gib, "frames": frames, "anim": anim, "ref": feet_frame,
				"seed": int(CHARS[ci][2]) * 7 + col, "mode": col, "flash": mat})
	var out := ProjectSettings.globalize_path("res://tools/proto_20261202/parcalanma/out")
	for f in N_FRAMES:
		var tt: float = float(f) / FPS
		for c: Dictionary in _cells:
			_update(c, f, tt)
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("kare_%02d.png" % f))
	print("SHOT bitti ", N_FRAMES)
	quit()


func _update(c: Dictionary, f: int, tt: float) -> void:
	var spr: AnimatedSprite2D = c["spr"]
	var frames: SpriteFrames = c["frames"]
	var anim: StringName = c["anim"]
	var gib: Node2D = c["gib"]
	if f < F_BURST:
		spr.frame = int(tt * frames.get_animation_speed(anim)) % frames.get_frame_count(anim)
	elif f == F_BURST:
		spr.material = c["flash"]
	elif f == F_BURST + 1:
		var img: Image = frames.get_frame_texture(anim, spr.frame).get_image()
		spr.visible = false
		gib.call("start", img, c["ref"], c["seed"], c["mode"], Vector2(1.0, 0.25))
		print("SHOT patladi ", anim, " seed ", c["seed"])
	else:
		gib.call("advance", 1.0 / FPS)


## Karede ayak noktası: x = kare ortası (sprite hizası), y = opak alt kenar.
func _feet_ref(frames: SpriteFrames, anim: StringName) -> Vector2:
	var img: Image = frames.get_frame_texture(anim, 0).get_image()
	if img.is_compressed():
		img.decompress()
	return Vector2(floorf(img.get_width() * 0.5), float(img.get_used_rect().end.y))
