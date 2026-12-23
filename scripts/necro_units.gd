extends RefCounted


const WORLD_SCALE := 1.0
const DIRS: Array[String] = ["s", "se", "e", "ne", "n"]

const UNITS := {
	"common": {
		"frames": "res://assets/pets/necro_iskelet/common_frames.tres",
		"name": "İskelet Er",
		"canvas": Vector2i(60, 57),
		"offset": Vector2(0.0, -12.5),
		"body_h": 28,
		"counts": {"idle": 5, "walk": 4, "attack": 5, "hurt": 5, "death": 12, "rise": 8},
		"strike": {"attack": 3},
	},
	"armored": {
		"frames": "res://assets/pets/necro_iskelet/armored_frames.tres",
		"name": "Zırhlı İskelet",
		"canvas": Vector2i(60, 57),
		"offset": Vector2(0.0, -12.5),
		"body_h": 31,
		"counts": {"idle": 5, "walk": 4, "attack": 5, "hurt": 5, "death": 12, "block": 8, "rise": 8},
		"strike": {"attack": 3},
	},
	"captain": {
		"frames": "res://assets/pets/necro_iskelet/captain_frames.tres",
		"name": "İskelet Yüzbaşı",
		"canvas": Vector2i(62, 68),
		"offset": Vector2(0.0, -19.0),
		"body_h": 36,
		"counts": {"idle": 5, "walk": 4, "attack": 8, "hurt": 5, "death": 12, "block": 11, "rise": 10},
		"strike": {"attack": 3},
	},
	"knight": {
		"frames": "res://assets/pets/necro_iskelet/knight_frames.tres",
		"name": "Kemik Şövalyesi",
		"canvas": Vector2i(101, 95),
		"offset": Vector2(0.0, -24.5),
		"body_h": 47,
		"counts": {"idle": 10, "walk": 8, "attack": 6, "attack2": 7, "attack3": 12, "block": 10, "hurt": 3, "death": 12, "rise": 8},
		"strike": {"attack": 2, "attack2": 2, "attack3": 4},
	},
	"archer": {
		"frames": "res://assets/pets/necro_iskelet/archer_frames.tres",
		"name": "İskelet Okçu",
		"canvas": Vector2i(54, 44),
		"offset": Vector2(0.0, -18.0),
		"body_h": 28,
		"counts": {"idle": 5, "walk": 4, "attack": 7, "hurt": 5, "death": 12, "rise": 8},
		"strike": {"attack": 1},
	},
	"mage": {
		"frames": "res://assets/pets/necro_iskelet/mage_frames.tres",
		"name": "Kemik Büyücüsü",
		"canvas": Vector2i(61, 69),
		"offset": Vector2(0.0, -25.5),
		"body_h": 39,
		"counts": {"idle": 7, "walk": 12, "attack": 18, "cast": 15, "summon": 25, "hurt": 3, "death": 21},
		"strike": {"attack": 8},
	},
	"ghost_common": {
		"frames": "res://assets/pets/necro_iskelet/ghost_common_frames.tres",
		"name": "Hayalet Er",
		"canvas": Vector2i(60, 57),
		"offset": Vector2(0.0, -12.5),
		"body_h": 28,
		"counts": {"idle": 5, "walk": 4, "attack": 5, "hurt": 5, "death": 15, "rise": 11},
		"strike": {"attack": 3},
	},
	"ghost_armored": {
		"frames": "res://assets/pets/necro_iskelet/ghost_armored_frames.tres",
		"name": "Hayalet Zırhlı",
		"canvas": Vector2i(60, 57),
		"offset": Vector2(0.0, -12.5),
		"body_h": 31,
		"counts": {"idle": 5, "walk": 4, "attack": 5, "hurt": 5, "death": 14, "block": 8, "rise": 11},
		"strike": {"attack": 3},
	},
	"ghost_captain": {
		"frames": "res://assets/pets/necro_iskelet/ghost_captain_frames.tres",
		"name": "Hayalet Yüzbaşı",
		"canvas": Vector2i(62, 68),
		"offset": Vector2(0.0, -19.0),
		"body_h": 36,
		"counts": {"idle": 5, "walk": 4, "attack": 8, "hurt": 5, "death": 14, "block": 11, "rise": 11},
		"strike": {"attack": 3},
	},
	"ghost_knight": {
		"frames": "res://assets/pets/necro_iskelet/ghost_knight_frames.tres",
		"name": "Hayalet Şövalye",
		"canvas": Vector2i(101, 95),
		"offset": Vector2(0.0, -24.5),
		"body_h": 47,
		"counts": {"idle": 10, "walk": 8, "attack": 6, "attack2": 7, "attack3": 12, "block": 10, "hurt": 3, "death": 14, "rise": 11},
		"strike": {"attack": 2, "attack2": 2, "attack3": 4},
	},
	"ghost_archer": {
		"frames": "res://assets/pets/necro_iskelet/ghost_archer_frames.tres",
		"name": "Hayalet Okçu",
		"canvas": Vector2i(54, 44),
		"offset": Vector2(0.0, -18.0),
		"body_h": 28,
		"counts": {"idle": 5, "walk": 4, "attack": 7, "hurt": 5, "death": 14, "rise": 11},
		"strike": {"attack": 1},
	},
}

const FX := {
	"arrow": ["res://assets/pets/necro_iskelet/fx/arrow.png", 20, 20, 5],
	"ghost_arrow": ["res://assets/pets/necro_iskelet/fx/ghost_arrow.png", 20, 20, 5],
	"fire": ["res://assets/pets/necro_iskelet/fx/fire.png", 20, 46, 7],
	"heal": ["res://assets/pets/necro_iskelet/fx/heal.png", 21, 39, 5],
	"reborn": ["res://assets/pets/necro_iskelet/fx/reborn.png", 19, 55, 4],
	"mage_ring": ["res://assets/pets/necro_iskelet/fx/mage_ring.png", 63, 43, 3],
}


static func dir_of(v: Vector2, prev_flip: bool = false) -> Array:
	if v.length_squared() < 0.0001:
		return ["s", prev_flip]
	var deg := rad_to_deg(atan2(v.y, absf(v.x)))
	var d := "e"
	if deg < -67.5:
		d = "n"
	elif deg < -22.5:
		d = "ne"
	elif deg <= 22.5:
		d = "e"
	elif deg <= 67.5:
		d = "se"
	else:
		d = "s"
	if d == "n" or d == "s":
		return [d, prev_flip]
	return [d, v.x < 0.0]


const LIFT_FRAME := {"archer": 3, "captain": 4, "knight": 3}


static func lift_frame(key: String, anim: String) -> int:
	return int(LIFT_FRAME.get(key.trim_prefix("ghost_"), 2)) if anim.begins_with("rise") else 0


static func anim_name(frames: SpriteFrames, base: String, d: String) -> String:
	var n := base + "_" + d
	if frames.has_animation(n):
		return n
	if frames.has_animation(base):
		return base
	return "idle_" + d
