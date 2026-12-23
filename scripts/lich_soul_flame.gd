extends Sprite2D


const PixelDraw := preload("res://scripts/pixel_draw.gd")
const SHEET: Texture2D = preload("res://assets/fx/lich/ruh_alevi.png")
const SHEET_SMALL: Texture2D = preload("res://assets/fx/lich/ruh_alevi_kucuk.png")
const SHEET_CRIMSON: Texture2D = preload("res://assets/fx/lich/ruh_alevi_kizil.png")
const NDIR := 32
const NF := 6
const ANIM_FPS := 14.0

const STYLE_ORB := 0
const STYLE_SPELL := 1
const STYLE_SMALL := 2

const TINT := Color(0.24, 0.94, 0.8)

const FLASH_FRAME := 6
const STAFF_TIP: Array[Vector2] = [Vector2(9.5, -9.5), Vector2(-10.5, -9.5), Vector2(-18.5, -14.5), Vector2(18.5, -14.5)]
const LICH_SCENE_PREFIX := "res://scenes/creatures/enemy_lich"

var _t: float = 0.0
var _row: int = 0


static func is_lich(enemy: Node) -> bool:
	return enemy != null and enemy.scene_file_path.begins_with(LICH_SCENE_PREFIX)


static func dir_row(dir: Vector2) -> int:
	if dir.length_squared() < 0.000001:
		return 0
	return posmod(int(round(dir.angle() / TAU * float(NDIR))), NDIR)


static func staff_tip_global(sprite: Sprite2D, row: int) -> Vector2:
	var tip: Vector2 = STAFF_TIP[clampi(row, 0, STAFF_TIP.size() - 1)]
	if sprite.flip_h:
		tip.x = -tip.x
	return sprite.to_global(sprite.offset + tip)


func setup(dir: Vector2, small: bool, crimson: bool = false) -> void:
	texture = SHEET_CRIMSON if crimson else (SHEET_SMALL if small else SHEET)
	hframes = NF
	vframes = NDIR
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(PixelDraw.TEXEL, PixelDraw.TEXEL)
	_t = randf() * float(NF) / ANIM_FPS
	set_direction(dir)


func set_direction(dir: Vector2) -> void:
	_row = dir_row(dir)
	frame = _row * NF + int(_t * ANIM_FPS) % NF


func advance(delta: float) -> void:
	var before: int = int(_t * ANIM_FPS)
	_t += delta
	var now: int = int(_t * ANIM_FPS)
	if now != before:
		frame = _row * NF + now % NF
