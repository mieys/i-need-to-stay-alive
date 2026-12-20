extends Node


const PadScript := preload("res://scripts/rune_pad.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const CastleWavesScript := preload("res://scripts/castle_waves.gd")
const HT := preload("res://scripts/hud_theme.gd")
const FONT: Font = preload("res://assets/fonts/m5x7.ttf")
const Loc := preload("res://scripts/localization.gd")

const GROUP := &"rune_pads_mgr"
const FILL_SECONDS := 10.0
const RESET_SECONDS := 240.0
const DRAIN_RATE := 0.5
const NORMAL_TIER := 1
const GREAT_TIER := 4
const BOON_TIMES := 1
const FEET := Vector2(0.0, 12.75)
const SYNC_BUSY := 0.25
const SYNC_IDLE := 3.0
const SOURCE_NORMAL := "rune"
const SOURCE_GREAT := "rune_great"
const FOE_GROUP := &"kale_sampiyonlari"

var pads: Array[Dictionary] = []
var _sync: float = 0.0
var _prompt: Label = null


static func spawn_for_map(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null or tree.get_first_node_in_group(GROUP) != null:
		return null
	var spots: Array = MapProfilesScript.current().get("run_kaldirimlari", [])
	if spots.is_empty():
		return null
	var m: Node = (load("res://scripts/rune_pads.gd") as GDScript).new()
	m.name = "RunKaldirimlari"
	tree.current_scene.add_child(m)
	for s: Array in spots:
		m.call("add_pad", str(s[0]), s[1])
	return m


static func contest_step(progress: float, players_on: bool, foes_on: bool, delta: float) -> float:
	if players_on and foes_on:
		return progress
	if foes_on:
		if progress > 0.0:
			return step(progress, false, delta)
		return -step(-progress, true, delta)
	if progress < 0.0:
		return -step(-progress, false, delta * (1.0 if not players_on else 2.0))
	return step(progress, players_on, delta)


static func is_authority() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


static func on_pad(body_pos: Vector2, pad_pos: Vector2, half: Vector2) -> bool:
	return ((body_pos + FEET - pad_pos) / half).length_squared() <= 1.0


static func step(progress: float, occupied: bool, delta: float) -> float:
	return clampf(progress + delta / FILL_SECONDS * (1.0 if occupied else -DRAIN_RATE), 0.0, 1.0)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_build_prompt()


func add_pad(key: String, pos: Vector2) -> void:
	var node: Node2D = PadScript.new()
	node.call("setup", key)
	node.set("rest_total", RESET_SECONDS)
	var ground: Node = get_tree().current_scene.get_node_or_null("Harita/Yer") if get_tree().current_scene != null else null
	(ground if ground != null else self).add_child(node)
	node.global_position = pos
	pads.append({"key": key, "pos": pos, "half": PadScript.half_of(key), "great": key == PadScript.GREAT_KEY, "progress": 0.0, "rest": 0.0, "node": node})


func _process(delta: float) -> void:
	if GameManager.is_game_over:
		_show_prompt("")
		return
	tick(delta, _standing_players())
	_show_prompt(prompt_text())


func tick(delta: float, players: Array) -> void:
	var host: bool = is_authority()
	var busy: bool = false
	var done: bool = false
	for pad: Dictionary in pads:
		if float(pad["rest"]) > 0.0:
			pad["rest"] = maxf(0.0, float(pad["rest"]) - delta)
		else:
			var occupied: bool = players.any(func(p: Node) -> bool: return on_pad((p as Node2D).global_position, pad["pos"], pad["half"]))
			var foes: bool = _foes_on(pad)
			pad["progress"] = contest_step(float(pad["progress"]), occupied, foes, delta)
			busy = busy or absf(float(pad["progress"])) > 0.0
			if float(pad["progress"]) >= 1.0 and host:
				_complete(pad)
				done = true
			elif float(pad["progress"]) <= -1.0 and host:
				_complete_foe(pad)
				done = true
		_refresh(pad)
	if not host:
		return
	_sync -= delta
	if done or _sync <= 0.0:
		_sync = SYNC_BUSY if busy else SYNC_IDLE
		_send_state()
	elif busy:
		_sync = minf(_sync, SYNC_BUSY)


func _complete(pad: Dictionary) -> void:
	pad["progress"] = 0.0
	pad["rest"] = RESET_SECONDS
	_flash(pad)
	var great: bool = bool(pad["great"])
	var id: String = str(CastleWavesScript.BOONS.keys().pick_random())
	NetworkManager.broadcast_team_boon.rpc(id, GREAT_TIER if great else NORMAL_TIER, BOON_TIMES, SOURCE_GREAT if great else SOURCE_NORMAL)


func _foes_on(pad: Dictionary) -> bool:
	if not is_inside_tree():
		return false
	for f: Node in get_tree().get_nodes_in_group(FOE_GROUP):
		if f is Node2D and f.get("is_dead") != true and on_pad((f as Node2D).global_position, pad["pos"], pad["half"]):
			return true
	return false


func _complete_foe(pad: Dictionary) -> void:
	pad["progress"] = 0.0
	pad["rest"] = RESET_SECONDS
	_flash(pad)
	var war: Node = get_tree().get_first_node_in_group(&"koridor_savasi")
	if war != null:
		war.call("champions_took_rune", bool(pad["great"]))


func _flash(pad: Dictionary) -> void:
	var node: Variant = pad["node"]
	if is_instance_valid(node):
		(node as Node).call("flash")


func _refresh(pad: Dictionary) -> void:
	var node: Variant = pad["node"]
	if is_instance_valid(node):
		(node as Node).set("foe", float(pad["progress"]) < 0.0)
		(node as Node).set("progress", absf(float(pad["progress"])))
		(node as Node).set("rest_left", float(pad["rest"]))


func state() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for pad: Dictionary in pads:
		out.append(float(pad["progress"]))
		out.append(float(pad["rest"]))
	return out


func apply_state(data: PackedFloat32Array) -> void:
	if data.size() != pads.size() * 2:
		return
	for i in pads.size():
		var pad: Dictionary = pads[i]
		var rest: float = clampf(data[i * 2 + 1], 0.0, RESET_SECONDS)
		if float(pad["rest"]) <= 0.0 and rest > RESET_SECONDS - 2.0:
			_flash(pad)
		pad["progress"] = clampf(data[i * 2], -1.0, 1.0)
		pad["rest"] = rest
		_refresh(pad)


func _send_state() -> void:
	if not NetworkManager.net_active(self):
		return
	var data: PackedFloat32Array = state()
	for t: int in NetworkManager.main_rpc_targets():
		NetworkManager._rpc_rune_state.rpc_id(t, data)


func _standing_players() -> Array:
	var out: Array = get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players")
	return out.filter(func(p: Node) -> bool:
		return p is Node2D and is_instance_valid(p) and p.get("is_dead") != true and p.get("is_downed") != true and not HouseSiege.in_house(p))


func marks() -> Array:
	var out: Array = []
	for pad: Dictionary in pads:
		if float(pad["rest"]) <= 0.0:
			out.append([pad["pos"], PadScript.COLOR_GREAT if bool(pad["great"]) else PadScript.COLOR_NORMAL])
	return out


func prompt_text() -> String:
	var p: Node = get_tree().get_first_node_in_group("player")
	if not (p is Node2D) or p.get("is_dead") == true or p.get("is_downed") == true or HouseSiege.in_house(p) or GameManager.is_any_blocking_panel_open():
		return ""
	for pad: Dictionary in pads:
		if not on_pad((p as Node2D).global_position, pad["pos"], pad["half"]):
			continue
		var rest: int = ceili(float(pad["rest"]))
		if rest <= 0 and float(pad["progress"]) < 0.0:
			return Loc.t("Rün düşmanın elinde!")
		if rest > 0:
			@warning_ignore("integer_division")
			return Loc.t("Rün yenileniyor: %d:%02d") % [rest / 60, rest % 60]
		return Loc.t("Rün doluyor: %d sn") % ceili((1.0 - float(pad["progress"])) * FILL_SECONDS)
	return ""


func _show_prompt(text: String) -> void:
	if _prompt == null:
		return
	_prompt.visible = not text.is_empty()
	if _prompt.visible and _prompt.text != text:
		_prompt.text = text


func _build_prompt() -> void:
	var layer := CanvasLayer.new()
	layer.name = "RunIpucu"
	layer.layer = 50
	add_child(layer)
	_prompt = Label.new()
	_prompt.add_theme_font_override("font", FONT)
	_prompt.add_theme_font_size_override("font_size", 32)
	_prompt.add_theme_color_override("font_color", HT.TEXT)
	_prompt.add_theme_color_override("font_outline_color", HT.OUTLINE)
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -220.0
	_prompt.offset_right = 220.0
	_prompt.offset_top = -262.0
	_prompt.offset_bottom = -222.0
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	layer.add_child(_prompt)
