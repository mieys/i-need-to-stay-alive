extends RefCounted


const CHAR_ID := 20
const Q_SKILL_ID := 66
const E_SKILL_ID := 67
const R_SKILL_ID := 68

const PX := 0.903
const FRAMES_PATH := "res://assets/characters/ninja_frames.tres"
const BOMB_PREFIX := "bomb_"
const SLASH_PREFIX := "kesis_"
const POWER_PREFIX := "power_"

const Q_SLAM_TIME := 0.317
const Q_GAS_TIME := 6.0
const Q_DURATION := Q_SLAM_TIME + Q_GAS_TIME
const Q_COOLDOWN := 14.0
const Q_POISON_AP := 2.0
const Q_POISON_TIME := 4.0
const Q_POISON_TICKS := 8
const Q_SCAN := 0.1
const Q_HIDE_LINGER := 0.15
const HIDE_ALPHA := 0.35
const HIDE_FADE := 4.0

const E_COOLDOWN := 10.0
const E_SHADOW_TIME := 4.0
const E_DISTANCE := 150.0
const E_TIME := 0.15
const E_WIDTH := 46.0
const E_END_RADIUS := 74.0
const E_AP := 1.0
const E_SHADOW_LEASH := 1200.0

const R_COOLDOWN := 15.0
const R_HANG_TIME := 4.0
const R_COUNT := 8
const R_RADIUS := 98.0
const R_OUT_TIME := 0.333
const R_BACK_TIME := 0.4
const R_BACK_SPEED := 900.0
const R_BACK_MAX := 0.9
const R_HIT_RADIUS := 17.0
const R_AP := 1.5

const PASSIVE_KILLS := 15
const PASSIVE_AP := 1.0
const PASSIVE_RANGE := 440.0
const PASSIVE_SPEED := 620.0

const EVO_Q1_AP := 2.8
const EVO_Q2_SIZE := 1.25
const EVO_Q3_COOLDOWN := 10.0
const EVO_Q4_GAS_TIME := 8.0
const EVO_QF_LINGER := 2.0
const EVO_E1_DISTANCE_MULT := 1.4
const EVO_E2_DAMAGE_MULT := 1.4
const EVO_E3_COOLDOWN := 7.0
const EVO_E4_WIDTH_MULT := 1.35
const EVO_R1_COUNT := 11
const EVO_R2_COOLDOWN := 11.0
const EVO_RF_AP := 0.75
const EVO_RF_GAP := 0.6
const EVO_RF_SPIN := 1.6

const NET_MAX_COUNT := 16
const NET_MAX_CUTS := 24
const NET_MAX_DASH := 400.0

const HANDS := {
	"right": [Vector2(7, 0), Vector2(5, -7), Vector2(11, 4), Vector2(6, 14)],
	"left": [Vector2(-7, 0), Vector2(-5, -7), Vector2(-11, 4), Vector2(-6, 14)],
	"down": [Vector2(-3, 0), Vector2(-4, -8), Vector2(2, 3), Vector2(0, 15)],
	"up": [Vector2(5, 0), Vector2(6, -8), Vector2(2, 0), Vector2(3, 11)],
}
const HAND_KEYS: Array[int] = [0, 0, 1, 1, 1, 2]

const SOUNDS := {
	&"dash": ["res://assets/audio/skills/arashi_ken/e_takla/15_human_dash_2.wav", 0.0],
	&"slash": ["res://assets/audio/katana/kesis.wav", -4.0],
	&"back": ["res://assets/audio/arcane_attack.mp3", -6.0],
	&"slam": ["res://assets/audio/skills/korsan_bomb_place.wav", -2.0],
	&"gas": ["res://assets/audio/skills/arashi_ken/q2_sol_yumruk/Wind Spell Impact 1.wav", 2.0],
	&"throw": ["res://assets/audio/skills/arashi_ken/hava_q3_yere_carpma/swoosh 8.wav", 1.0],
	&"recall": ["res://assets/audio/skills/arashi_ken/hava_q2_donen_tekme/17_orc_atk_sword_3.wav", 0.0],
	&"hit": ["res://assets/audio/chakram/chakram_isabet.mp3", -8.0],
	&"stray": ["res://assets/audio/assasin_swing1.mp3", -10.0],
}
const SOUND_PITCH := {&"back": 1.35, &"stray": 1.2}


static func is_ninja(char_id: int) -> bool:
	return char_id == CHAR_ID


static func sound_path(key: StringName) -> String:
	return str((SOUNDS[key] as Array)[0])


static func sound_db(key: StringName) -> float:
	return float((SOUNDS[key] as Array)[1])


static func wears_katana(spr: Node) -> bool:
	return spr is AnimatedSprite2D and (spr as AnimatedSprite2D).sprite_frames != null \
			and (spr as AnimatedSprite2D).sprite_frames.resource_path == FRAMES_PATH


static func hand_offset(face: String, frame: int) -> Vector2:
	var row: Array = HANDS.get(face, HANDS["down"])
	return row[HAND_KEYS[frame] if frame < HAND_KEYS.size() else 3]


static func slot_offset(index: int, count: int, radius: float = R_RADIUS) -> Vector2:
	return Vector2.from_angle((float(index) + 0.5) * TAU / float(maxi(1, count))) * radius


static func gap_offset(index: int, count: int, radius: float = R_RADIUS) -> Vector2:
	return Vector2.from_angle(float(index) * TAU / float(maxi(1, count))) * radius


static func out_ratio(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t / R_OUT_TIME, 0.0, 1.0), 2.2)


static func back_time(distance: float) -> float:
	return clampf(R_BACK_TIME + maxf(0.0, distance - R_RADIUS) / R_BACK_SPEED, R_BACK_TIME, R_BACK_MAX)


static func dash_cooldown_left(full: float, elapsed: float) -> float:
	return maxf(0.1, full - elapsed)
