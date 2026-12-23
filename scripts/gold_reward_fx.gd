extends Node


const KillGold := preload("res://scripts/kill_gold.gd")
const PICKUP_SOUND := preload("res://assets/audio/gold_pickup.mp3")
const SOUND_DB := -5.0
const HOLD_TIMEOUT := 3.0

static var _inst: Node = null

var _held: Dictionary = {}
var _pending: int = 0
var _voice: AudioStreamPlayer = null
var _pulse_tw: Tween = null


static func give(tree: SceneTree, amount: int, from_world: Vector2, with_text: bool = false) -> void:
	if amount <= 0:
		return
	GameManager.gold += amount
	if with_text:
		KillGold.show_at(tree, amount, from_world)
	else:
		KillGold.play_sound_at(tree, KillGold.resolve_pos(tree, from_world))


static func give_direct(tree: SceneTree, amount: int) -> void:
	if amount <= 0:
		return
	var inst: Node = _ensure(tree)
	GameManager.gold += amount
	if inst != null:
		inst.call("_play_direct")


static func notify_gain(tree: SceneTree) -> void:
	var inst: Node = _ensure(tree)
	if inst != null:
		inst.call("_play_direct")


static func hold(tree: SceneTree, amount: int, key: StringName) -> void:
	if amount <= 0:
		return
	var inst: Node = _ensure(tree)
	GameManager.gold += amount
	if inst != null:
		inst.call("_add_held", amount, key)


static func held_amount(key: StringName) -> int:
	if _inst != null and is_instance_valid(_inst):
		return int(_inst.call("_held_amount", key))
	return 0


static func release(key: StringName) -> void:
	if _inst != null and is_instance_valid(_inst):
		_inst.call("_release", key)


static func display_gold() -> int:
	if _inst != null and is_instance_valid(_inst):
		return int(_inst.call("_display_value"))
	return GameManager.gold


static func _ensure(tree: SceneTree) -> Node:
	if _inst != null and is_instance_valid(_inst) and _inst.is_inside_tree():
		return _inst
	if tree == null or tree.current_scene == null or DisplayServer.get_name() == "headless":
		return null
	var node: Node = (load("res://scripts/gold_reward_fx.gd") as GDScript).new()
	node.name = "GoldRewardFx"
	tree.current_scene.add_child(node)
	_inst = node
	return node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_voice = AudioStreamPlayer.new()
	_voice.stream = PICKUP_SOUND
	_voice.volume_db = SOUND_DB
	add_child(_voice)


func _exit_tree() -> void:
	if _inst == self:
		_inst = null


func _play_direct() -> void:
	_voice.pitch_scale = randf_range(0.97, 1.05)
	_voice.play()
	_pulse_panel()


func _add_held(amount: int, key: StringName) -> void:
	_pending += amount
	var h: Dictionary = _held.get(key, {"amount": 0, "t": 0.0})
	h["amount"] = int(h["amount"]) + amount
	_held[key] = h


func _held_amount(key: StringName) -> int:
	return int((_held.get(key, {}) as Dictionary).get("amount", 0))


func _release(key: StringName) -> void:
	if not _held.has(key):
		return
	_pending = maxi(0, _pending - int((_held[key] as Dictionary)["amount"]))
	_held.erase(key)
	_play_direct()


func _display_value() -> int:
	return maxi(0, GameManager.gold - _pending)


func _process(delta: float) -> void:
	_pending = mini(_pending, GameManager.gold)
	for key in _held.keys():
		var h: Dictionary = _held[key]
		h["t"] = float(h["t"]) + delta
		if float(h["t"]) >= HOLD_TIMEOUT:
			_release(key)
	if get_tree().paused:
		var scene: Node = get_tree().current_scene
		var hud: Node = scene.get_node_or_null("HUD") if scene else null
		if hud and "gold_indicator_label" in hud:
			var lbl: Label = hud.get("gold_indicator_label") as Label
			if lbl:
				lbl.text = str(_display_value())


func _gold_panel() -> Control:
	var scene: Node = get_tree().current_scene
	var hud: Node = scene.get_node_or_null("HUD") if scene else null
	if hud == null or not ("gold_indicator" in hud):
		return null
	return hud.get("gold_indicator") as Control


func _pulse_panel() -> void:
	var panel: Control = _gold_panel()
	if panel == null:
		return
	if _pulse_tw and _pulse_tw.is_valid():
		_pulse_tw.kill()
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * 1.08
	panel.modulate = Color(1.25, 1.18, 0.9)
	_pulse_tw = panel.create_tween().set_parallel(true)
	_pulse_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_pulse_tw.tween_property(panel, "scale", Vector2.ONE, 0.14)
	_pulse_tw.tween_property(panel, "modulate", Color.WHITE, 0.18)
