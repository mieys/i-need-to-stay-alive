extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const FloatingText := preload("res://scenes/floating_text.tscn")
const VisionFogScript := preload("res://scripts/vision_fog.gd")
const BalanceLog := preload("res://scripts/balance_log.gd")
const SOUND: AudioStream = preload("res://assets/audio/gold_pickup.mp3")
const SOUND_DB := -4.0
const TEXT_COLOR := Color(1.0, 0.85, 0.25)
const TEAM_KIND := 4
const TEXT_OFFSET := Vector2(0.0, -26.0)
const SHOW_PICKUP_TEXT := false
const COIN_FRAMES := preload("res://assets/pickups/gold/gold_coin_frames.tres")
const ICON_SCALE := 0.8
const ICON_GAP := 3.0
const MIN_SOUND_GAP_MSEC := 55

static var _last_sound_msec: int = -100000

const INCOME_MULT := 1.15
const MIN_COIN := 15
static var _pool: int = 0


const PICKER_SHARE_WEIGHT := 1.5
static var _share_carry: Dictionary = {}


static func reset_pool() -> void:
	_pool = 0
	_share_carry.clear()


static func split_shares(amount: int, peer_ids: Array, picker_id: int) -> Dictionary:
	var out: Dictionary = {}
	if amount <= 0 or peer_ids.is_empty():
		return out
	if peer_ids.size() == 1:
		out[int(peer_ids[0])] = amount
		return out
	var total_w: float = 0.0
	for pid in peer_ids:
		total_w += PICKER_SHARE_WEIGHT if int(pid) == picker_id else 1.0
	for pid in peer_ids:
		var id: int = int(pid)
		var exact: float = float(amount) * (PICKER_SHARE_WEIGHT if id == picker_id else 1.0) / total_w + float(_share_carry.get(id, 0.0))
		var pay: int = int(floor(exact + 0.000001))
		_share_carry[id] = maxf(0.0, exact - float(pay))
		out[id] = pay
	return out


static func scale_amount(amount: int) -> int:
	if amount <= 0:
		return 0
	var v: float = float(amount) * INCOME_MULT
	var whole: int = int(floor(v))
	return whole + (1 if randf() < v - float(whole) else 0)


static func pool_take(amount: int) -> int:
	_pool += maxi(amount, 0)
	if _pool < MIN_COIN:
		return 0
	var out: int = _pool
	_pool = 0
	return out


static func amount_for(gold_min: int, gold_max: int, chance: float, chance_roll: bool = false) -> int:
	var lo: int = maxi(gold_min, 1)
	var hi: int = maxi(gold_max, lo)
	if chance_roll:
		return randi_range(lo, hi) if randf() <= chance else 0
	if chance >= 1.0:
		return randi_range(lo, hi)
	return maxi(1, int(round(chance * 0.5 * float(lo + hi))))


static func resolve_pos(tree: SceneTree, world_pos: Vector2) -> Vector2:
	var p: Node = tree.get_first_node_in_group("player") if tree else null
	if p == null or not is_instance_valid(p) or not (p is Node2D):
		return world_pos
	var me: Vector2 = (p as Node2D).global_position
	if VisionFogScript.own_vision_contains(tree, me, world_pos):
		return world_pos
	return me + Vector2(0.0, -8.0)


static func show_at(tree: SceneTree, amount: int, world_pos: Vector2) -> void:
	if amount <= 0:
		return
	BalanceLog.on_kill_gold(amount, 0)
	if tree == null or tree.current_scene == null:
		return
	world_pos = resolve_pos(tree, world_pos)
	if not SHOW_PICKUP_TEXT:
		_play_sound(tree, world_pos)
		return
	var ft: Node = FloatingText.instantiate()
	tree.current_scene.add_child(ft)
	ft.global_position = world_pos + TEXT_OFFSET
	var text: String = "+%d" % amount
	if ft.has_method("setup"):
		ft.setup(text, TEXT_COLOR)
	_add_coin_icon(ft, text)
	_play_sound(tree, world_pos)


static func _add_coin_icon(ft: Node, _text: String) -> void:
	var lbl: Label = ft.get("label") as Label
	if lbl == null:
		return
	var size: Vector2 = lbl.get_minimum_size()
	var icon := Sprite2D.new()
	icon.texture = COIN_FRAMES.get_frame_texture("spin", 0)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.scale = Vector2.ONE * ICON_SCALE
	icon.position = Vector2(lbl.position.x + lbl.size.x * 0.5 - size.x * 0.5 - ICON_GAP - 8.0 * ICON_SCALE, lbl.position.y + size.y * 0.5)
	ft.add_child(icon)


static func play_sound_at(tree: SceneTree, world_pos: Vector2) -> void:
	if tree != null and tree.current_scene != null:
		_play_sound(tree, world_pos)


static func _play_sound(tree: SceneTree, world_pos: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_sound_msec < MIN_SOUND_GAP_MSEC:
		return
	_last_sound_msec = now
	var s := AudioStreamPlayer2D.new()
	s.stream = SOUND
	s.volume_db = SOUND_DB
	s.max_distance = 1500.0
	s.pitch_scale = randf_range(0.97, 1.05)
	tree.current_scene.add_child(s)
	s.global_position = world_pos
	s.finished.connect(s.queue_free)
	s.play()


static func credit(tree: SceneTree, amount: int, world_pos: Vector2) -> void:
	if amount <= 0:
		return
	var p: Node = tree.get_first_node_in_group("player") if tree != null else null
	if p != null and p.has_method("meta_gold_mult"):
		amount = int(round(float(amount) * float(p.meta_gold_mult())))
	GameManager.gold += amount
	show_at(tree, amount, world_pos)
