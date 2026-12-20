extends Node


const StandScript := preload("res://scripts/weapon_stand.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const HT := preload("res://scripts/hud_theme.gd")
const FONT: Font = preload("res://assets/fonts/m5x7.ttf")
const Loc := preload("res://scripts/localization.gd")
const GROUP := "weapon_stands_mgr"
const INTERACT_RANGE := 44.0
const TOWER_REACH := 52.0

const HINT_WAITING := "Silah yuvaların dolu, yuva boşalınca silahın geri gelecek"
const WAITING_GAP := 0.5
const R_TAKEN := "Bu stand dolu"
const R_HAND_FULL := "Silah yuvaların dolu"
const R_GONE := "Stand bulunamadı"
const R_NOT_YOURS := "Bu silah başka bir oyuncunun"
const HINT_PLACE := "1-3: Silahı standa koy"
const HINT_PLACE_TOWER := "1-3: Silahı kuleye koy"
const R_TAKEN_TOWER := "Bu kulede silah var"
const R_RUIN := "Yıkık kuleye silah konamaz"
const HINT_TAKE := "1-3: Silahı geri al"

var stands: Dictionary = {}
var nodes: Dictionary = {}
var my_entries: Dictionary = {}
var _pending: Dictionary = {}
var _waiting: Array[Dictionary] = []
var _waiting_left: float = 0.0
var _late: Dictionary = {}
var _prompt_layer: CanvasLayer = null
var _prompt: Label = null


static func get_mgr(tree: SceneTree, create: bool = false) -> Node:
	if tree == null:
		return null
	var found: Node = tree.get_first_node_in_group(GROUP)
	if found != null or not create or tree.current_scene == null:
		return found
	var m: Node = (load("res://scripts/weapon_stands.gd") as GDScript).new()
	m.name = "SilahStandlari"
	tree.current_scene.add_child(m)
	return m


static func spawn_for_map(tree: SceneTree) -> Node:
	var spots: Array = MapProfilesScript.current().get("silah_standlari", [])
	if (spots.is_empty() and not MapProfilesScript.current().has("bizim_kuleler")) or tree == null or tree.current_scene == null:
		return null
	var m: Node = get_mgr(tree, true)
	for i in spots.size():
		m.call("add_stand", i + 1, spots[i])
	return m


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host and multiplayer.has_multiplayer_peer():
		NetworkManager._rpc_stand_request_snapshot.rpc_id(NetworkManager._host_peer_id())
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_build_prompt()


func add_stand(id: int, pos: Vector2) -> void:
	if stands.has(id):
		return
	stands[id] = {"pos": pos, "w_owner": 0, "w_key": "", "w_tier": 1}
	var node: Node2D = StandScript.new()
	node.setup(id)
	get_tree().current_scene.add_child(node)
	node.global_position = pos
	nodes[id] = node


func add_tower_slot(id: int, tower: Node2D, mount: Node2D) -> void:
	if stands.has(id) or not is_instance_valid(tower):
		return
	stands[id] = {"pos": tower.global_position, "w_owner": 0, "w_key": "", "w_tier": 1, "tower": tower}
	nodes[id] = mount
	if _late.has(id):
		var row: Array = _late[id]
		_late.erase(id)
		apply_snapshot([row])


func remove_slot(id: int, tower: Node) -> void:
	if not stands.has(id) or not is_same(stands[id].get("tower"), tower):
		return
	stands.erase(id)
	nodes.erase(id)
	_pending.erase(id)
	my_entries.erase(id)


func slot_closed(id: int) -> bool:
	if not stands.has(id) or not (stands[id] as Dictionary).has("tower"):
		return false
	var t: Variant = stands[id]["tower"]
	return not is_instance_valid(t) or (t as Node).get("is_dead") == true


func host_drop(id: int) -> void:
	if not stands.has(id) or str(stands[id]["w_key"]).is_empty():
		return
	apply_weapon(id, 0, "", 1)
	_broadcast("_rpc_stand_weapon", [id, 0, "", 1])


func taken_text(id: int) -> String:
	return R_TAKEN_TOWER if (stands[id] as Dictionary).has("tower") else R_TAKEN


static func my_peer() -> int:
	if NetworkManager.net_active_scene() and Engine.get_main_loop() is SceneTree:
		var mp: MultiplayerAPI = (Engine.get_main_loop() as SceneTree).get_multiplayer()
		if mp != null and mp.has_multiplayer_peer():
			return mp.get_unique_id()
	return 1


static func is_authority() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


func nearest_stand(pos: Vector2, max_dist: float = INTERACT_RANGE) -> int:
	var best: int = -1
	var best_d: float = INF
	for id: int in stands:
		if slot_closed(id):
			continue
		var d: float = ((stands[id]["pos"] as Vector2) + Vector2(0, -6)).distance_to(pos)
		var reach: float = maxf(max_dist, TOWER_REACH) if (stands[id] as Dictionary).has("tower") else max_dist
		if d <= reach and d < best_d:
			best_d = d
			best = id
	return best


func request_weapon(id: int, player: Node, slot: int) -> String:
	if not stands.has(id) or not is_instance_valid(player):
		return R_GONE
	if slot_closed(id):
		return R_RUIN
	if not str(stands[id]["w_key"]).is_empty() or _pending.has(id):
		return taken_text(id)
	var entry: Dictionary = player.call("take_weapon_for_stand", slot)
	if entry.is_empty():
		return "-"
	_pending[id] = entry
	var key: String = str(entry.get("key", ""))
	var tier: int = int(entry.get("level", 1))
	if is_authority():
		host_set_weapon(my_peer(), id, key, tier)
	else:
		NetworkManager._rpc_stand_request_weapon.rpc_id(NetworkManager._host_peer_id(), id, key, tier)
	return ""


func request_clear(id: int, player: Node) -> String:
	if not stands.has(id):
		return R_GONE
	if not my_entries.has(id):
		return R_NOT_YOURS
	var held: int = (player.get("owned_weapon_nodes") as Array).size() - (player.get("_talon_mirror_copies") as Array).size()
	if int(player.call("get_max_owned_weapons")) <= held:
		return R_HAND_FULL
	if is_authority():
		host_clear(my_peer(), id)
	else:
		NetworkManager._rpc_stand_request_clear.rpc_id(NetworkManager._host_peer_id(), id)
	return ""


func host_set_weapon(peer: int, id: int, key: String, tier: int) -> void:
	var reason: String = ""
	if not stands.has(id) or key.is_empty():
		reason = R_GONE
	elif slot_closed(id):
		reason = R_RUIN
	elif not str(stands[id]["w_key"]).is_empty():
		reason = taken_text(id)
	if not reason.is_empty():
		_send_reject(peer, reason, id)
		return
	apply_weapon(id, peer, key, tier)
	_broadcast("_rpc_stand_weapon", [id, peer, key, tier])


func host_clear(peer: int, id: int) -> void:
	if not stands.has(id) or int(stands[id]["w_owner"]) != peer:
		return
	apply_weapon(id, 0, "", 1)
	_broadcast("_rpc_stand_weapon", [id, 0, "", 1])


func apply_weapon(id: int, w_owner: int, key: String, tier: int) -> void:
	if not stands.has(id):
		return
	var b: Dictionary = stands[id]
	var prev_owner: int = int(b["w_owner"])
	b["w_owner"] = w_owner
	b["w_key"] = key
	b["w_tier"] = tier
	var node: Node2D = nodes.get(id)
	var me: int = my_peer()
	var player: Node = _local_player()
	if key.is_empty():
		if is_instance_valid(node) and is_instance_valid(node.real_weapon) and is_instance_valid(player):
			player.call("release_stand_weapon", node.real_weapon)
		if is_instance_valid(node):
			node.set_weapon_view("", 0, 1, null)
		if prev_owner == me and my_entries.has(id):
			var entry: Dictionary = my_entries[id]
			my_entries.erase(id)
			_return_to_hand(entry, player)
		return
	var local_w: Node = null
	if w_owner == me and _pending.has(id) and is_instance_valid(node) and is_instance_valid(player):
		var entry2: Dictionary = _pending[id]
		_pending.erase(id)
		local_w = player.call("make_stand_weapon", entry2, node.anchor)
		if is_instance_valid(local_w):
			my_entries[id] = entry2
			node.anchor.set("owner_player", player)
		else:
			_return_to_hand(entry2, player)
	if is_instance_valid(node):
		node.set_weapon_view(key, w_owner, tier, local_w)


func apply_reject(reason: String, id: int) -> void:
	if _pending.has(id):
		var entry: Dictionary = _pending[id]
		_pending.erase(id)
		_return_to_hand(entry, _local_player())
	notify(reason)


func _return_to_hand(entry: Dictionary, player: Node) -> void:
	if entry.is_empty():
		return
	if is_instance_valid(player) and bool(player.call("return_weapon_from_stand", entry)):
		return
	_waiting.append(entry)
	notify(HINT_WAITING)


func _give_waiting(delta: float) -> void:
	if _waiting.is_empty():
		return
	_waiting_left -= delta
	if _waiting_left > 0.0:
		return
	_waiting_left = WAITING_GAP
	var player: Node = _local_player()
	if is_instance_valid(player) and bool(player.call("return_weapon_from_stand", _waiting[0])):
		_waiting.pop_front()


func snapshot() -> Array:
	var out: Array = []
	for id: int in stands:
		var b: Dictionary = stands[id]
		out.append([id, int(b["w_owner"]), str(b["w_key"]), int(b["w_tier"])])
	return out


func apply_snapshot(list: Array) -> void:
	for row: Variant in list:
		if not (row is Array) or (row as Array).size() < 4:
			continue
		var r: Array = row
		var id: int = int(r[0])
		if not stands.has(id):
			_late[id] = r
			continue
		if stands.has(id) and not str(r[2]).is_empty() and str(stands[id]["w_key"]).is_empty():
			apply_weapon(id, int(r[1]), str(r[2]), int(r[3]))


func _on_peer_disconnected(pid: int) -> void:
	if not is_authority():
		return
	for id: int in stands.keys():
		if int(stands[id]["w_owner"]) == pid:
			apply_weapon(id, 0, "", 1)
			_broadcast("_rpc_stand_weapon", [id, 0, "", 1])


func puppet_for(id: int) -> Node:
	var node: Node = nodes.get(id)
	return node.call("puppet") if is_instance_valid(node) else null


func _send_reject(peer: int, reason: String, id: int) -> void:
	if peer == my_peer() or not NetworkManager.net_active(self):
		apply_reject(reason, id)
	else:
		NetworkManager._rpc_stand_reject.rpc_id(peer, reason, id)


func _broadcast(method: String, args: Array) -> void:
	if not NetworkManager.net_active(self):
		return
	for t: int in NetworkManager.main_rpc_targets():
		NetworkManager.callv("rpc_id", [t, StringName(method)] + args)


func _local_player() -> Node:
	var tree: SceneTree = get_tree()
	return tree.get_first_node_in_group("player") if tree != null else null


func notify(text: String) -> void:
	if text.is_empty() or text == "-":
		return
	var tree: SceneTree = get_tree()
	var main: Node = tree.current_scene if tree != null else null
	if main != null and main.has_method("_show_notice"):
		main.call("_show_notice", "info", Loc.t(text), "", 1.8)


func _input_blocked(player: Node) -> bool:
	if not is_instance_valid(player) or GameManager.is_any_blocking_panel_open() or get_tree().paused:
		return true
	for prop: String in ["is_dead", "is_downed", "is_indoors", "is_chat_typing", "in_limbo"]:
		if player.get(prop) == true:
			return true
	if player.has_method("_skill_keys_blocked") and bool(player.call("_skill_keys_blocked")):
		return true
	for n: Node in get_tree().get_nodes_in_group("reading_ui"):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and n.has_method("_on_card_press") and n.get("_has_chosen") != true:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var slot: int = -1
	match (event as InputEventKey).keycode:
		KEY_1:
			slot = 0
		KEY_2:
			slot = 1
		KEY_3:
			slot = 2
	if slot < 0:
		return
	var player: Node = _local_player()
	if _input_blocked(player):
		return
	var id: int = nearest_stand((player as Node2D).global_position)
	if id < 0:
		return
	get_viewport().set_input_as_handled()
	var r: String = ""
	if my_entries.has(id):
		r = request_clear(id, player)
	elif not str(stands[id]["w_key"]).is_empty() or _pending.has(id):
		r = taken_text(id)
	else:
		r = request_weapon(id, player, slot)
	notify(r)


func _build_prompt() -> void:
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "SilahStandiIpucu"
	_prompt_layer.layer = 50
	add_child(_prompt_layer)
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
	_prompt_layer.add_child(_prompt)


func prompt_text() -> String:
	var player: Node = _local_player()
	if _input_blocked(player):
		return ""
	var id: int = nearest_stand((player as Node2D).global_position)
	if id < 0:
		return ""
	if my_entries.has(id):
		return HINT_TAKE
	if not str(stands[id]["w_key"]).is_empty():
		return taken_text(id)
	return HINT_PLACE_TOWER if (stands[id] as Dictionary).has("tower") else HINT_PLACE


func _process(delta: float) -> void:
	_give_waiting(delta)
	if _prompt == null:
		return
	var t: String = prompt_text()
	_prompt.visible = not t.is_empty()
	if _prompt.visible:
		_prompt.text = Loc.t(t)
