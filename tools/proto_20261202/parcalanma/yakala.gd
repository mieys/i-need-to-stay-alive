extends SceneTree

## Parçalanma prototipi yakalayıcı (2026-12-02, 3. tur). GERÇEK karakter SpriteFrames'i: karakter durur, öldürücü darbede
## "acı" karesine (hurt_<yön> 2. kare, gözler kapalı) geçip 1 kare beyaz parlar, sonra parcala.gd o kareyi keser ve darbenin
## TERSİNE saçar. 6 karakter (aksesuarlılar + düz), her biri farklı yönden vurulur. Çıktı out/kare_XX.png -> yap_gif.py.
## Çalıştırma: yakala_run.ps1 (gizli masaüstü). 2. tur (A darbe / B patlama, 3 karakter): out/_v2_*.

const GIB := "res://scripts/player_gibs.gd" ## 4. tur: oyundaki betik (prototip parcala.gd 3. turda kaldı)
## [frames, duruş, acı klibi, seed, darbe yönü (saldırgandan kurbana), opts]
const CHARS: Array = [
	["res://assets/characters/talha_frames.tres", "idle_down", "hurt_down", 11, Vector2(1.0, 0.15), {"variant": 0}],
	["res://assets/characters/buyucu_frames.tres", "idle_right", "hurt_right", 23, Vector2(-1.0, 0.1), {"hat_rows": 13, "variant": 1}],
	["res://assets/characters/korsan_frames.tres", "idle_down", "hurt_down", 31, Vector2(0.15, 1.0), {"hat_rows": 8, "variant": 2}],
	["res://assets/characters/melek_frames.tres", "idle_down", "hurt_down", 37, Vector2(-0.7, -0.7), {"hat_rows": 5, "variant": 3}], ## halka: acı karesinde saça değiyor, kopukluk yetmez
	["res://assets/characters/shaman_frames.tres", "idle_down", "hurt_down", 41, Vector2(0.1, -1.0), {"hat_rows": 9, "horns": true, "variant": 4}],
	["res://assets/characters/elara_frames.tres", "idle_left", "hurt_left", 53, Vector2(0.7, 0.7), {"hat_rows": 5, "variant": 5}],
]
const COLS := 3
const SC := 3
const CELL := Vector2i(136, 112)
const FPS := 12.5
const N_FRAMES := 62
const F_BURST := 6
const FADE_AT := 3.3

var _cells: Array = []


func _initialize() -> void:
	_run.call_deferred()


## Ayak noktası hücrede: parçalar hücre ortasına doğru uçsun diye darbe yönünün tersine kaydırılır.
static func feet_in_cell(hit_dir: Vector2) -> Vector2:
	var c := Vector2(CELL.x * 0.5, CELL.y * 0.5 + 8.0) - hit_dir.normalized() * 28.0
	return c.round()


func _run() -> void:
	await process_frame
	var w: int = CELL.x * SC * COLS
	var h: int = CELL.y * SC * ceili(CHARS.size() / float(COLS))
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
		var spec: Array = CHARS[ci]
		var frames := load(spec[0]) as SpriteFrames
		var anim := StringName(spec[1])
		var feet: Vector2 = feet_in_cell(spec[4])
		var cell := Node2D.new()
		cell.position = Vector2((ci % COLS) * CELL.x * SC, floori(ci / float(COLS)) * CELL.y * SC)
		cell.scale = Vector2(SC, SC)
		vp.add_child(cell)
		var feet_frame := _feet_ref(frames, anim)
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = frames
		spr.animation = anim
		spr.centered = false
		spr.position = feet - feet_frame
		cell.add_child(spr)
		var gib: Node2D = gib_script.new()
		gib.position = feet
		gib.set("fade_at", FADE_AT)
		cell.add_child(gib)
		var mat := ShaderMaterial.new()
		mat.shader = flash
		_cells.append({"spr": spr, "gib": gib, "frames": frames, "anim": anim, "hurt": StringName(spec[2]),
			"ref": feet_frame, "seed": int(spec[3]), "dir": spec[4], "opts": spec[5], "flash": mat})
		print("SHOT hucre ", ci, " ayak ", feet)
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
		spr.animation = c["hurt"]
		spr.frame = mini(1, frames.get_frame_count(c["hurt"]) - 1)
		spr.material = c["flash"]
	elif f == F_BURST + 1:
		var img: Image = frames.get_frame_texture(c["hurt"], spr.frame).get_image()
		spr.visible = false
		gib.call("start", img, c["ref"], c["seed"], 0, c["dir"], c["opts"])
		print("SHOT patladi ", c["hurt"], " seed ", c["seed"])
	else:
		gib.call("advance", 1.0 / FPS)


## Karede ayak noktası: x = kare ortası (sprite hizası), y = opak alt kenar.
func _feet_ref(frames: SpriteFrames, anim: StringName) -> Vector2:
	var img: Image = frames.get_frame_texture(anim, 0).get_image()
	if img.is_compressed():
		img.decompress()
	return Vector2(floorf(img.get_width() * 0.5), float(img.get_used_rect().end.y))
