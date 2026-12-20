extends RefCounted


const META := &"kalkan_guard"
const META_GUARDED := &"kalkan_guarded"
const DAMAGE_REDUCTION := 0.3
const MAX_REDUCTION := 0.9
const GROUP := &"ranged_shots"
const RADIUS := 40.0
const HALF_ARC_DEG := 65.0
const TTL_MSEC := 250
const THREAT_RANGE := 260.0
const THREAT_AIM_DOT := 0.7
const THREAT_MISS := 22.0
const BLOCK_SCENE_PATH := "res://scenes/fx_evo_talon_block.tscn"

const BLOCK_SOUNDS: Array = [preload("res://assets/audio/kalkan_isabet_1.wav"), preload("res://assets/audio/kalkan_isabet_2.wav")]
const BLOCK_SOUND_DB := -15.0
const BLOCK_SOUND_PITCH := Vector2(0.88, 1.02)
const BLOCK_SOUND_GAP_MSEC := 110
const BLOCK_SOUND_LIFE := 0.6
const RECOIL_WORLD_PX := 8.0
const RECOIL_IN := 0.035
const RECOIL_OUT := 0.2
const RECOIL_SQUASH := 0.82
const FLASH := 2.3
const FLASH_TIME := 0.14
const SPARK_WORLD_PX := 24.0
const SHAKE_TRAUMA := 0.3
const NET_VFX := "kalkan_block"

const COVER_WORLD_PX := 20.0
const COVER_DOWN_Y := 0.25
const COVER_IN_RATE := 9.0
const COVER_OUT_RATE := 3.5
const COVER_HOLD := 0.4
const COVER_TURN_RATE := 14.0
const IMMINENT_DIST := 140.0
const POSTPONE_MAX_MSEC := 700

static var _block_scene: PackedScene = null
static var _last_sound_msec: int = -100000


static func sector_dir(sector: int) -> Vector2:
	var a: float = deg_to_rad(float(posmod(sector, 8)) * 45.0)
	return Vector2(sin(a), cos(a))


static func publish(player: Node, dir: Vector2, react: Callable = Callable(), reduction: float = DAMAGE_REDUCTION) -> void:
	if player == null or not is_instance_valid(player) or dir.length() < 0.0001:
		return
	player.set_meta(META, [dir.normalized(), Time.get_ticks_msec() + TTL_MSEC, react, reduction])


static func reduction_of(player: Node) -> float:
	if player == null or not is_instance_valid(player) or not player.has_meta(META):
		return DAMAGE_REDUCTION
	var g: Array = player.get_meta(META)
	return clampf(float(g[3]), 0.0, MAX_REDUCTION) if g.size() >= 4 else DAMAGE_REDUCTION


static func guard_shot(player: Node, shot: Node) -> bool:
	if shot == null or not is_instance_valid(shot) or not (shot is Node2D) or shot.has_meta(META_GUARDED):
		return false
	if not try_block(player, (shot as Node2D).global_position):
		return false
	shot.set_meta(META_GUARDED, true)
	var d: Variant = shot.get("damage")
	if d is float or d is int:
		shot.set("damage", float(d) * (1.0 - reduction_of(player)))
	return true


static func clear(player: Node) -> void:
	if player != null and is_instance_valid(player) and player.has_meta(META):
		player.remove_meta(META)


static func guard_dir(player: Node) -> Vector2:
	if player == null or not is_instance_valid(player) or not player.has_meta(META):
		return Vector2.ZERO
	var g: Array = player.get_meta(META)
	if Time.get_ticks_msec() > int(g[1]):
		return Vector2.ZERO
	return g[0] as Vector2


static func blocks(player: Node, pos: Vector2) -> bool:
	var dir: Vector2 = guard_dir(player)
	if dir == Vector2.ZERO or not (player is Node2D):
		return false
	var to: Vector2 = pos - (player as Node2D).global_position
	var d: float = to.length()
	if d > RADIUS or d < 1.0:
		return false
	return dir.dot(to / d) >= cos(deg_to_rad(HALF_ARC_DEG))


static func try_block(player: Node, pos: Vector2) -> bool:
	if not blocks(player, pos):
		return false
	var center: Vector2 = (player as Node2D).global_position
	var to_shot: Vector2 = pos - center
	var fx_pos: Vector2 = spark_pos(center, to_shot)
	play_block_fx(player.get_tree(), fx_pos)
	react(player, to_shot)
	_broadcast_block(player, fx_pos, to_shot)
	if player.is_in_group("player"):
		_shake(fx_pos)
	return true


static func spark_pos(center: Vector2, to_shot: Vector2) -> Vector2:
	if to_shot.length() < 0.0001:
		return center
	return center + to_shot.normalized() * minf(SPARK_WORLD_PX, to_shot.length())


static func cover_step(st: Dictionary, threat: Vector2, delta: float) -> void:
	var hold: float = float(st.get("hold", 0.0))
	var dir: Vector2 = st.get("dir", Vector2.ZERO)
	if threat != Vector2.ZERO:
		hold = COVER_HOLD
		if dir == Vector2.ZERO or float(st.get("k", 0.0)) <= 0.0:
			dir = threat
		else:
			dir = Vector2.from_angle(lerp_angle(dir.angle(), threat.angle(), clampf(delta * COVER_TURN_RATE, 0.0, 1.0)))
	else:
		hold = maxf(0.0, hold - delta)
	var k: float = float(st.get("k", 0.0))
	if hold > 0.0:
		k = minf(1.0, k + delta * COVER_IN_RATE)
	else:
		k = maxf(0.0, k - delta * COVER_OUT_RATE)
	st["k"] = k
	st["dir"] = dir
	st["hold"] = hold


static func cover_hit(st: Dictionary, to_shot: Vector2) -> void:
	if to_shot.length() < 0.0001:
		return
	st["hold"] = COVER_HOLD
	if float(st.get("k", 0.0)) <= 0.0:
		st["dir"] = to_shot.normalized()


static func cover_blend(st: Dictionary) -> float:
	var k: float = clampf(float(st.get("k", 0.0)), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func cover_world(st: Dictionary) -> Vector2:
	var d: Variant = st.get("dir", Vector2.ZERO)
	if not (d is Vector2):
		return Vector2.ZERO
	var v: Vector2 = (d as Vector2) * COVER_WORLD_PX
	if v.y > 0.0:
		v.y *= COVER_DOWN_Y
	return v


static func play_block_fx(tree: SceneTree, pos: Vector2) -> void:
	_spawn_spark(tree, pos)
	_play_block_sound(tree, pos)


static func react(player: Node, to_shot: Vector2) -> void:
	if player == null or not is_instance_valid(player) or not player.has_meta(META):
		return
	var g: Array = player.get_meta(META)
	if g.size() >= 3 and g[2] is Callable and (g[2] as Callable).is_valid():
		(g[2] as Callable).call(to_shot)


static func recoil(host: Node, icon: Node2D, to_shot: Vector2, rest_pos: Vector2, base_scale: Vector2) -> Tween:
	if host == null or icon == null or not is_instance_valid(icon) or not icon.is_inside_tree():
		return null
	var kick: Vector2 = Vector2.ZERO
	if to_shot.length() > 0.0001:
		kick = -to_shot.normalized() * RECOIL_WORLD_PX
		var parent := icon.get_parent() as Node2D
		if parent != null:
			kick = parent.global_transform.affine_inverse().basis_xform(kick)
	var tw: Tween = host.create_tween()
	tw.tween_property(icon, "position", rest_pos + kick, RECOIL_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(icon, "scale", base_scale * RECOIL_SQUASH, RECOIL_IN)
	tw.tween_property(icon, "position", rest_pos, RECOIL_OUT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(icon, "scale", base_scale, RECOIL_OUT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if "self_modulate" in icon:
		icon.set("self_modulate", Color(FLASH, FLASH, FLASH, 1.0))
		var fl: Tween = host.create_tween()
		fl.tween_property(icon, "self_modulate", Color.WHITE, FLASH_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw


static func _shake(pos: Vector2) -> void:
	var cs: Script = load("res://scripts/camera_shake.gd") as Script
	if cs != null:
		cs.call("add_limited", "kalkan_block", SHAKE_TRAUMA, 0.15, pos)


static func _play_block_sound(tree: SceneTree, pos: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	if tree == null or tree.current_scene == null or now - _last_sound_msec < BLOCK_SOUND_GAP_MSEC:
		return
	_last_sound_msec = now
	var p := AudioStreamPlayer2D.new()
	p.stream = BLOCK_SOUNDS[randi() % BLOCK_SOUNDS.size()]
	p.volume_db = BLOCK_SOUND_DB
	p.pitch_scale = randf_range(BLOCK_SOUND_PITCH.x, BLOCK_SOUND_PITCH.y)
	p.max_distance = 1500.0
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.play()
	var tw: Tween = p.create_tween()
	tw.tween_interval(BLOCK_SOUND_LIFE * 0.6)
	tw.tween_property(p, "volume_db", -40.0, BLOCK_SOUND_LIFE * 0.4)
	tw.tween_callback(p.queue_free)


static func _broadcast_block(player: Node, pos: Vector2, to_shot: Vector2) -> void:
	if not player.is_in_group("player"):
		return
	var tree: SceneTree = player.get_tree()
	var nm: Node = tree.root.get_node_or_null("NetworkManager") if tree != null else null
	if nm == null or nm.call("net_active", player) != true:
		return
	var my_id: int = tree.get_multiplayer().get_unique_id()
	if nm.should_throttle("kalkan_block_%d" % my_id, 0.12):
		return
	nm.send_player_vfx(my_id, NET_VFX, pos, {"dx": to_shot.x, "dy": to_shot.y})


static func _spawn_spark(tree: SceneTree, pos: Vector2) -> void:
	if tree == null or tree.current_scene == null:
		return
	if _block_scene == null and ResourceLoader.exists(BLOCK_SCENE_PATH):
		_block_scene = load(BLOCK_SCENE_PATH) as PackedScene
	if _block_scene == null:
		return
	var fx: Node2D = _block_scene.instantiate() as Node2D
	tree.current_scene.add_child(fx)
	fx.global_position = pos


static func _shot_dir(n: Node) -> Vector2:
	var v: Variant = n.get("_dir")
	if not (v is Vector2):
		v = n.get("direction")
	return (v as Vector2) if v is Vector2 else Vector2.ZERO


static func threat_dir(owner: Node2D) -> Vector2:
	return threat(owner)[0] as Vector2


static func threat(owner: Node2D) -> Array:
	if owner == null or not owner.is_inside_tree():
		return [Vector2.ZERO, INF]
	var o: Vector2 = owner.global_position
	var best_d: float = INF
	var best: Vector2 = Vector2.ZERO
	for n in owner.get_tree().get_nodes_in_group(GROUP):
		if not is_instance_valid(n) or not (n is Node2D):
			continue
		var v: Vector2 = _shot_dir(n)
		if v == Vector2.ZERO:
			continue
		var to_o: Vector2 = o - (n as Node2D).global_position
		var d: float = to_o.length()
		if d > THREAT_RANGE or d < 1.0 or d >= best_d:
			continue
		if v.dot(to_o / d) < THREAT_AIM_DOT or absf(v.cross(to_o)) > THREAT_MISS:
			continue
		best_d = d
		best = -to_o / d
	return [best, best_d]
