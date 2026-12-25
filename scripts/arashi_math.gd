extends RefCounted


const CHAR_ID := 18
const Q_SKILL_ID := 60
const E_SKILL_ID := 61
const R_SKILL_ID := 62

const FEET := Vector2(0.0, 15.0)

const PASSIVE_CAST_SHIELD := 0.02
const PASSIVE_DAMAGE_SHIELD := 0.01

const Q_PRESSES := 3
const Q_WINDOW := 3.0
const Q_COOLDOWN := 12.0
const Q_MIN_COOLDOWN := 0.5
const Q_HIT_DELAY := 0.11
const Q_RECOVER := 0.22
const Q_CLAP_DELAY := 0.17
const Q_CLAP_RECOVER := 0.2
const Q_FIST_REACH := 118.0
const Q_FIST_HALF_WIDTH := 36.0
const Q_FIST_AP := 1.3
const Q_FIST_PUSH := 26.0
const Q_CLAP_FORWARD := 58.0
const Q_CLAP_RADIUS := 130.0
const Q_CLAP_AP := 2.0
const Q_CLAP_PUSH := 55.0

const E_COOLDOWN := 3.0
const E_DISTANCE := 125.0
const E_TIME := 0.42
const E_WIDTH := 36.0
const E_AP := 0.8
const E_CANCEL_AFTER := 0.10
const E_LATE_WINDOW := 0.18
const E_BUFFER := 0.5

const AIR_FX_LIFT := Vector2(0.0, -17.0)
const KICK_DISTANCE := 110.0
const KICK_TIME := 0.24
const KICK_RECOVER := 0.08
const KICK_WIDTH := 44.0
const KICK_REACH := 26.0
const KICK_AP := 1.5
const KICK_PUSH := 40.0

const SPIN_DISTANCE := 45.0
const SPIN_TIME := 0.40
const SPIN_HIT_AT := 0.12
const SPIN_RADIUS := 82.0
const SPIN_AP := 1.5
const SPIN_PUSH := 45.0

const SLAM_DISTANCE := 100.0
const SLAM_TIME := 0.30
const SLAM_RECOVER := 0.22
const SLAM_RADIUS := 130.0
const SLAM_AP := 2.4
const SLAM_PUSH := 60.0

const R_DURATION := 8.0
const R_COOLDOWN := 80.0
const R_MOVE_BONUS := 0.30
const R_RADIUS := 95.0
const R_CAPACITY := 80
const R_TICK := 1.0
const R_TICK_AP := 0.4
const R_BOSS_TICK_AP := 2.0
const R_BOSS_REACH := 40.0
const R_LAND_AP := 1.0
const R_FALL_TIME := 1.5
const R_LAND_STUN := 0.4

const EVO_Q1_WIDTH_MULT := 1.4
const EVO_Q2_DAMAGE_MULT := 1.25
const EVO_Q3_COOLDOWN := 9.0
const EVO_Q4_RADIUS_MULT := 1.35
const EVO_QF_STUN := 1.5
const EVO_E1_DAMAGE_MULT := 1.25
const EVO_E2_COOLDOWN := 2.1
const EVO_E4_DISTANCE_MULT := 1.4
const EVO_R1_DURATION := 11.0
const EVO_R2_RADIUS_MULT := 1.3
const EVO_RF_PULL_RADIUS := 260.0
const EVO_RF_PULL_STEP := 12.0

const NET_R_ON := 1
const NET_R_WIDE := 2
const NET_R_PULL := 4

const ACTION_PUNCH_RIGHT := "punchr_"
const ACTION_PUNCH_LEFT := "punchl_"
const ACTION_CLAP := "clap_"
const ACTION_FLIP := "flip_"
const SPIN_CLIP := "spin_down"
const ACTION_KICK := "kick_"
const ACTION_KICK_SPIN := "spink_"
const ACTION_SLAM := "slam_"

const SOUND_DIR := "res://assets/audio/skills/arashi_ken/"
const SOUNDS := {
	&"q1": ["q1_sag_yumruk/Wind Spell Impact 5.wav", 1.0],
	&"q1_hit": ["q1_sag_yumruk/isabet/punch 2.wav", -2.0],
	&"q2": ["q2_sol_yumruk/Wind Spell Impact 1.wav", 1.0],
	&"q2_hit": ["q2_sol_yumruk/isabet/punch 9.wav", 0.0],
	&"q3": ["q3_alkis/slap 7.wav", 3.0],
	&"flip": ["e_takla/15_human_dash_2.wav", 0.0],
	&"kick": ["hava_q1_ucan_tekme/Wind Spell Impact 4.wav", 2.0],
	&"kick_hit": ["hava_q1_ucan_tekme/isabet/table hit 1.wav", -2.0],
	&"spin": ["hava_q2_donen_tekme/17_orc_atk_sword_3.wav", 2.0],
	&"spin_hit": ["hava_q2_donen_tekme/isabet/punch soft thud 8.wav", 0.0],
	&"slam": ["hava_q3_yere_carpma/swoosh 8.wav", 3.0],
	&"r_start": ["r_baslangic/Wind Spell Impact 4.wav", 0.0],
	&"r_loop": ["r_dongu/Ambiance_Wind_Forest_Loop_Stereo.wav", -10.0],
	&"r_end": ["r_bitis/Wind Spell Impact 3.wav", 0.0],
	&"r_land": ["r_bitis/dusus/body fall 6.wav", -2.0],
}

const AIR_Z := 2
const LIFTS := {
	"flip_": [0, 9, 17, 23, 26, 26, 23, 17, 9, 0],
	"kick_": [22, 23, 21, 17, 11, 3, 0],
	"spink_": [18, 20, 21, 20, 17, 12, 7, 2],
	"slam_": [17, 23, 27, 28, 25, 16, 0, 0, 0, 0, 0],
}
const OverheadBarScript := preload("res://scripts/overhead_bar.gd")


static func lift_art(anim: AnimatedSprite2D) -> float:
	var clip: String = String(anim.animation)
	var cut: int = clip.rfind("_") + 1
	var row: Variant = LIFTS.get(clip.substr(0, cut))
	if row == null:
		return 0.0
	return float((row as Array)[clampi(anim.frame, 0, (row as Array).size() - 1)])


static func apply_lift(host: Node, anim: AnimatedSprite2D, applied: float) -> float:
	var art: float = lift_art(anim)
	var lift: float = -art * absf(anim.scale.y)
	var z: int = AIR_Z if art > 0.0 else 0
	if anim.z_index != z and (z > 0 or applied != 0.0):
		anim.z_index = z
	if is_equal_approx(lift, applied):
		return lift
	var bar: Node = host.get_node_or_null("OverheadBar")
	if bar != null and bar.has_method("set_offset"):
		bar.call("set_offset", OverheadBarScript.CHARACTER_Y_OFFSET + lift)
	var label: Control = host.get_node_or_null("NameLabel") as Control
	if label != null:
		if not label.has_meta(&"leap_base_y"):
			label.set_meta(&"leap_base_y", label.position.y)
		label.position.y = float(label.get_meta(&"leap_base_y")) + lift
	return lift


static func sound_path(key: StringName) -> String:
	return SOUND_DIR + String(SOUNDS[key][0])


static func sound_db(key: StringName) -> float:
	return float(SOUNDS[key][1])


static func is_arashi(char_id: int) -> bool:
	return char_id == CHAR_ID


static func snap8(v: Vector2) -> Vector2:
	return Vector2.from_angle(roundf(v.angle() / (PI / 4.0)) * (PI / 4.0))


static func q_remaining_cooldown(full: float, since_first_press: float) -> float:
	return maxf(Q_MIN_COOLDOWN, full - since_first_press)


static func fist_half_width(wide: bool) -> float:
	return Q_FIST_HALF_WIDTH * (EVO_Q1_WIDTH_MULT if wide else 1.0)


static func burst_radius(base: float, wide: bool) -> float:
	return base * (EVO_Q4_RADIUS_MULT if wide else 1.0)


static func tornado_radius(wide: bool) -> float:
	return R_RADIUS * (EVO_R2_RADIUS_MULT if wide else 1.0)


static func in_fist(p: Vector2, from: Vector2, dir: Vector2, body_r: float, wide: bool = false) -> bool:
	var half: float = fist_half_width(wide)
	var along: float = clampf((p - from).dot(dir), 0.0, Q_FIST_REACH - half)
	return p.distance_to(from + dir * along) <= half + body_r
