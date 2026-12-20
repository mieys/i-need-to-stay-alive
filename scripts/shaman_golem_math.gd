extends RefCounted


const CHAR_ID := 12
const R_SKILL_ID := 49
const DURATION := 20.0
const COOLDOWN := 90.0

const ANIM_PREFIX := "golem_"
const IDLE := "golem_idle_"
const WALK := "golem_walk_"
const SLAM := "golem_slam_"
const SLAM_ALT := "golem_slam2_"
const JUMP := "golem_jump_"
const FORM := "donusum_"
const DIRS: Array[String] = ["down", "left", "right", "up"]
const FORM_FPS := 30.0
const FORM_FRAMES := 41
const FORM_TIME := FORM_FRAMES / FORM_FPS
const FORM_GROW_FRAME := 27
const UNFORM := "cozulme_"
const UNFORM_FRAMES := 24
const UNFORM_TIME := UNFORM_FRAMES / FORM_FPS
const UNFORM_SHRINK_FRAME := 10
const FIRST_SLAM_DELAY := 0.1
const SLAM_FPS := 14.0
const SLAM_FRAMES := 9
const SLAM_IMPACT_FRAME := 5
const SLAM_FRAME_DURATIONS: Array[float] = [0.6, 0.6, 0.6, 0.6, 0.6, 0.75, 0.75, 0.75, 0.75]
const JUMP_FPS := 20.0
const JUMP_FRAME_DURATIONS: Array[float] = [1.4, 1.0, 1.6, 1.6, 1.6, 1.0, 1.6, 1.4]
const JUMP_TAKEOFF_FRAME := 1
const JUMP_LAND_FRAME := 6

const DAMAGE_TAKEN_MULT := 0.6
const EVO_DAMAGE_TAKEN_MULT := 0.4
const EVO_HEAL_MISSING_PER_KILL := 0.01
const EVO_BIG_SCALE_MULT := 1.3
const EVO_BIG_AP_BONUS := 0.15
const EVO_BIG_AREA_MULT := 1.3


static func damage_taken_mult(r1: bool) -> float:
	return EVO_DAMAGE_TAKEN_MULT if r1 else DAMAGE_TAKEN_MULT

const AUTO_BASE_INTERVAL := 1.0
const AUTO_MIN_INTERVAL := 0.25
const AUTO_DAMAGE_RATIO := 1.2
const AUTO_RADIUS := 90.0

const Q_DAMAGE_RATIO := 2.5
const Q_STUN_TIME := 1.0
const Q_COOLDOWN := 3.0
const Q_RADIUS := 140.0

const E_DAMAGE_RATIO := 1.5
const E_COOLDOWN := 8.0
const E_DISTANCE := 170.0
const E_RADIUS := 150.0
const E_PULL_KEEP := 16.0

const FEET_LOCAL_Y := 32.0
const FORM_SPRITE_SCALE := 1.52325 / (2.2368375 * 0.5)
const SHADOW_SCALE := Vector2(3.5, 3.0)
const JUMP_SHADOW_BY_FRAME: Array[float] = [1.05, 0.9, 0.7, 0.6, 0.66, 0.85, 1.15, 1.05]
const OVERHEAD_LIFT := -50.0


static func is_golem_anim(anim_name: String) -> bool:
	return anim_name.begins_with(ANIM_PREFIX)


static func is_form_anim(anim_name: String) -> bool:
	return anim_name.begins_with(FORM)


static func is_unform_anim(anim_name: String) -> bool:
	return anim_name.begins_with(UNFORM)


static func form_lifted(anim_name: String, frame: int) -> bool:
	return is_golem_anim(anim_name) or (is_form_anim(anim_name) and frame >= FORM_GROW_FRAME) \
			or (is_unform_anim(anim_name) and frame < UNFORM_SHRINK_FRAME)


static func is_jump_anim(anim_name: String) -> bool:
	return anim_name.begins_with(JUMP)


static func is_slam_anim(anim_name: String) -> bool:
	return anim_name.begins_with(SLAM) or anim_name.begins_with(SLAM_ALT)


static func is_golem_action_anim(anim_name: String) -> bool:
	return is_slam_anim(anim_name) or is_jump_anim(anim_name)


static func jump_time_to_frame(frame: int) -> float:
	var t: float = 0.0
	for i in range(mini(frame, JUMP_FRAME_DURATIONS.size())):
		t += JUMP_FRAME_DURATIONS[i]
	return t / JUMP_FPS


static func jump_total_time() -> float:
	return jump_time_to_frame(JUMP_FRAME_DURATIONS.size())


static func slam_time_to_frame(frame: int) -> float:
	var t: float = 0.0
	for i in range(mini(frame, SLAM_FRAME_DURATIONS.size())):
		t += SLAM_FRAME_DURATIONS[i]
	return t / SLAM_FPS


static func slam_impact_time() -> float:
	return slam_time_to_frame(SLAM_IMPACT_FRAME)


static func slam_total_time() -> float:
	return slam_time_to_frame(SLAM_FRAMES)


static func form_sprite_scale(big: bool) -> float:
	return FORM_SPRITE_SCALE * (EVO_BIG_SCALE_MULT if big else 1.0)


static func shadow_scale_for(anim_name: String, frame: int) -> Vector2:
	if is_form_anim(anim_name):
		return Vector2.ONE.lerp(SHADOW_SCALE, snappedf(smoothstep(0.0, float(FORM_FRAMES - 4), float(frame)), 0.1))
	if is_unform_anim(anim_name):
		return SHADOW_SCALE.lerp(Vector2.ONE, snappedf(smoothstep(0.0, 11.0, float(frame)), 0.1))
	if not is_golem_anim(anim_name):
		return Vector2.ONE
	var s: Vector2 = SHADOW_SCALE
	if is_jump_anim(anim_name) and frame >= 0 and frame < JUMP_SHADOW_BY_FRAME.size():
		s *= JUMP_SHADOW_BY_FRAME[frame]
	return s


const OverheadBarScript := preload("res://scripts/overhead_bar.gd")


static func apply_overhead_lift(host: Node, golem: bool, size_mult: float = 1.0) -> void:
	var lift: float = OVERHEAD_LIFT * size_mult if golem else 0.0
	if host == null or is_equal_approx(float(host.get_meta("golem_overhead_lift", 0.0)), lift):
		return
	host.set_meta("golem_overhead_lift", lift)
	var bar: Node = host.get_node_or_null("OverheadBar")
	if bar != null and bar.has_method("set_offset"):
		bar.set_offset(OverheadBarScript.CHARACTER_Y_OFFSET + lift)
	var label: Control = host.get_node_or_null("NameLabel") as Control
	if label != null:
		if not label.has_meta("golem_base_y"):
			label.set_meta("golem_base_y", label.position.y)
		label.position.y = float(label.get_meta("golem_base_y")) + lift
