extends Node


const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")
const WorkerScript := preload("res://scripts/kale_isci.gd")
const TorchScript := preload("res://scripts/kale_mesale.gd")
const TowerScript := preload("res://scripts/ally_tower.gd")
const FloatingTextScene: PackedScene = preload("res://scenes/floating_text.tscn")
const HT := preload("res://scripts/hud_theme.gd")
const FONT: Font = preload("res://assets/fonts/m5x7.ttf")
const Loc := preload("res://scripts/localization.gd")
const TENT_TEX: Texture2D = preload("res://assets/map/kale_kampi/cadir.png")
const BARRACKS_TEX: Texture2D = preload("res://assets/map/kale_kampi/uretici.png")
const CRATES_TEX: Texture2D = preload("res://assets/map/kale_kampi/depo_sandik.png")
const WOOD_TEX: Texture2D = preload("res://assets/map/kale_kampi/odun.png")
const CART_TEX: Texture2D = preload("res://assets/map/kale_kampi/araba.png")
const GATE_SHUT: Texture2D = preload("res://assets/map/kale_kampi/kapi_kapali.png")
const GATE_OPEN: Texture2D = preload("res://assets/map/kale_kampi/kapi_acik.png")
const ICON_TEX: Texture2D = preload("res://assets/map/kale_kampi/kaynak_ikon.png")

const GROUP := &"kale_kampi_mgr"
const START_WORKERS := 2
const WORKERS_PER_TENT := 2
const WORKER_COST := 20
const WORKER_COST_STEP := 10
const DELIVERY := 5
const TREE_GAIN := 10
const SELL_PACK := 20
const SELL_PRICE := 2
const SYNC_EVERY := 3.0
const SNAP_SECONDS := 0.6
const DEPTH_EVERY := 3
const GATE_NEAR := 44.0
const REACH := {"uretici": 92.0, "araba": 66.0, "cadir": 58.0}
const FEET := Vector2(0.0, 12.75)
const ACT_WORKER := 1
const ACT_SELL := 2
const ACT_SELL_ALL := 3
const ACT_SQUAD := 4
const ACT_SQUAD_LANE := 30
const OrduScript := preload("res://scripts/kale_ordu.gd")
const ACT_TOWER_FIX := 10
const ACT_TOWER_UP := 20
const LANE_X := 718.0

static var pending: PackedFloat32Array = PackedFloat32Array()

var info: Dictionary = {}
var kaynak: int = 0
var workers: Array[Node2D] = []
var _pieces: Array = []
var _extras: Array[Node] = []
var _gate: Sprite2D = null
var _sync: float = 0.0
var _prompt: Label = null
var _badge: HBoxContainer = null
var _count: Label = null


static func get_mgr(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(GROUP) if tree != null else null


static func spawn_for_map(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null or get_mgr(tree) != null:
		return null
	var data: Dictionary = MapProfilesScript.current().get("kamp", {})
	if data.is_empty():
		return null
	var m: Node = (load("res://scripts/kale_kampi.gd") as GDScript).new()
	m.name = "KaleKampi"
	m.set("info", data)
	tree.current_scene.add_child(m)
	m.call("build", tree.current_scene, MapProfilesScript.current().get("mesaleler", []), MapProfilesScript.current().get("bizim_kuleler", []))
	if pending.size() > 0:
		m.call("apply_state", pending, true)
		pending = PackedFloat32Array()
	else:
		for i in START_WORKERS:
			m.call("add_worker", 0.0)
	OrduScript.spawn(tree, (data["uretici"] as Vector2))
	return m


static func is_authority() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_build_ui()


func build(root: Node, torches: Array, towers: Array) -> void:
	for p: Vector2 in info["cadirlar"]:
		_prop(root, "Cadir", TENT_TEX, p, 26.0)
	_prop(root, "AskerUretici", BARRACKS_TEX, info["uretici"], 44.0)
	var depot: Vector2 = info["depo"]
	_prop(root, "DepoSandik", CRATES_TEX, depot + Vector2(-20, 0), 16.0)
	_prop(root, "DepoOdun", WOOD_TEX, depot + Vector2(20, -4), 14.0)
	_prop(root, "SatisArabasi", CART_TEX, info["araba"], 24.0)
	_gate = Sprite2D.new()
	_gate.name = "OrmanKapisi"
	_gate.texture = GATE_SHUT
	_gate.centered = false
	_gate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(_gate)
	_gate.global_position = (info["kapi"] as Vector2) - Vector2(35, 40)
	_sortable(_gate, _gate, 0.0)
	_extras.append(_gate)
	for p: Vector2 in torches:
		var t: Node2D = TorchScript.new()
		t.name = "Mesale_%d_%d" % [int(p.x), int(p.y)]
		t.position = p
		root.add_child(t)
		_sortable(t, t, 0.0)
		_piece(t, p, 5.0, 54.0)
	for i in towers.size():
		var tower: Node2D = TowerScript.new()
		tower.call("setup", i)
		tower.position = towers[i]
		root.add_child(tower)
		_sortable(tower, tower, 0.0)
		_piece(tower, towers[i], 25.0, 93.0)


func _prop(root: Node, label: String, tex: Texture2D, foot: Vector2, radius: float) -> void:
	var s := Sprite2D.new()
	s.name = label
	s.texture = tex
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(s)
	s.global_position = (foot - Vector2(tex.get_width() * 0.5, tex.get_height())).floor()
	_sortable(s, s, float(tex.get_height()))
	_piece(s, foot, tex.get_width() * 0.5, float(tex.get_height()))
	var b := Blocker.new()
	b.name = label + "Engel"
	b.block_radius = radius
	b.position = foot - Vector2(0, radius * 0.6)
	root.add_child(b)
	_extras.append(b)


static func _sortable(node: Node2D, visual: Node2D, foot: float) -> void:
	node.add_to_group("ysort_props")
	node.set_meta("_foot_visual", visual)
	node.set_meta("_foot_local", foot)


func _piece(node: Node2D, foot: Vector2, half: float, height: float) -> void:
	_pieces.append({"node": node, "x": foot.x, "base": foot.y, "top": foot.y - height, "half": half})


func _exit_tree() -> void:
	for p: Dictionary in _pieces:
		if is_instance_valid(p["node"]):
			(p["node"] as Node).queue_free()
	for n: Node in _extras:
		if is_instance_valid(n):
			n.queue_free()
	for w: Node2D in workers:
		if is_instance_valid(w):
			w.queue_free()


func max_workers() -> int:
	return mini((info.get("cadirlar", []) as Array).size() * WORKERS_PER_TENT, (info.get("agaclar", []) as Array).size())


static func worker_cost(have: int) -> int:
	return WORKER_COST + WORKER_COST_STEP * maxi(0, have - START_WORKERS)


func paths_for(i: int) -> Array:
	var tents: Array = info["cadirlar"]
	var trees: Array = info["agaclar"]
	@warning_ignore("integer_division")
	var tent: Vector2 = tents[(i / WORKERS_PER_TENT) % tents.size()]
	var tree: Vector2 = trees[i % trees.size()]
	var gate: Vector2 = info["kapi"]
	var lane: float = gate.y + float(i % 3) * 7.0 - 5.0
	var spot := tree + Vector2(0, 11)
	var drop: Vector2 = (info["depo"] as Vector2) + Vector2(-16.0 + float(i % 4) * 14.0, -54.0)
	var door := tent + Vector2(0, 9)
	var first := PackedVector2Array([door, Vector2(LANE_X, door.y + 16.0), Vector2(LANE_X, lane), Vector2(gate.x, lane), Vector2(spot.x, lane), spot])
	var out_p := PackedVector2Array([drop, Vector2(drop.x - 10.0, lane), Vector2(gate.x, lane), Vector2(spot.x, lane), spot])
	var back := PackedVector2Array([spot, Vector2(spot.x, lane), Vector2(gate.x, lane), Vector2(drop.x - 10.0, lane), drop])
	return [first, out_p, back]


func add_worker(at_t: float) -> Node2D:
	if workers.size() >= max_workers():
		return null
	var i: int = workers.size()
	var paths: Array = paths_for(i)
	var w: Node2D = WorkerScript.new()
	w.name = "Isci_%d" % i
	w.call("setup", i % 2, paths[0], paths[1], paths[2], at_t)
	get_tree().current_scene.add_child(w)
	_sortable(w, w, 0.0)
	workers.append(w)
	return w


func _process(delta: float) -> void:
	_sort_depth()
	if GameManager.is_game_over:
		_show_prompt("")
		return
	tick(delta)
	_show_prompt(prompt_text())
	if _count != null:
		_count.text = str(kaynak)
		_badge.visible = true


func tick(delta: float) -> void:
	var open: bool = false
	var gate: Vector2 = info["kapi"]
	for w: Node2D in workers:
		var n: int = int(w.call("advance", delta))
		if n > 0:
			show_gain((info["depo"] as Vector2) + Vector2(0, -50), DELIVERY * n)
			if is_authority():
				kaynak += DELIVERY * n
				_sync = 0.0
		open = open or w.global_position.distance_to(gate) < GATE_NEAR
	if _gate != null:
		_gate.texture = GATE_OPEN if open else GATE_SHUT
	if not is_authority():
		return
	_sync -= delta
	if _sync <= 0.0:
		send_state()


func state() -> PackedFloat32Array:
	var out := PackedFloat32Array([float(kaynak)])
	for w: Node2D in workers:
		out.append(float(w.get("t")))
	return out


func apply_state(data: PackedFloat32Array, force: bool = false) -> void:
	if data.is_empty() or data.size() - 1 > max_workers():
		return
	kaynak = maxi(0, int(data[0]))
	for i in range(1, data.size()):
		var at: float = maxf(0.0, data[i])
		if i > workers.size():
			add_worker(at)
		elif force or absf(float(workers[i - 1].get("t")) - at) > SNAP_SECONDS:
			workers[i - 1].set("t", at)


func send_state() -> void:
	_sync = SYNC_EVERY
	if not NetworkManager.net_active(self) or not NetworkManager.is_host:
		return
	var data: PackedFloat32Array = state()
	for t: int in NetworkManager.main_rpc_targets():
		NetworkManager._rpc_kamp_state.rpc_id(t, data)


func add_resource(amount: int) -> void:
	if not is_authority() or amount <= 0:
		return
	kaynak += amount
	send_state()


func request(act: int) -> void:
	if is_authority():
		host_request(act)
	elif NetworkManager.net_active(self):
		NetworkManager._rpc_kamp_request.rpc_id(NetworkManager._host_peer_id(), act)


func host_request(act: int) -> bool:
	if not is_authority() or GameManager.is_game_over:
		return false
	match act:
		ACT_WORKER:
			var cost: int = worker_cost(workers.size())
			if kaynak < cost or add_worker(0.0) == null:
				return false
			kaynak -= cost
		ACT_SELL, ACT_SELL_ALL:
			var n: int = kaynak if act == ACT_SELL_ALL else mini(SELL_PACK, kaynak)
			if n <= 0:
				return false
			kaynak -= n
			NetworkManager.host_split_equal_gold(n * SELL_PRICE, info["araba"] + Vector2(0, -20))
		ACT_SQUAD, ACT_SQUAD_LANE, ACT_SQUAD_LANE + 1:
			var army: Node = OrduScript.get_mgr(get_tree())
			if army == null or kaynak < OrduScript.SQUAD_COST or not army.can_hire():
				return false
			kaynak -= OrduScript.SQUAD_COST
			army.hire_squad(-1 if act == ACT_SQUAD else act - ACT_SQUAD_LANE)
		_:
			if not _tower_request(act):
				return false
	send_state()
	return true


func _tower_request(act: int) -> bool:
	var kind: int = act - act % 10
	if kind != ACT_TOWER_FIX and kind != ACT_TOWER_UP:
		return false
	for t: Node in get_tree().get_nodes_in_group(TowerScript.GROUP):
		if int(t.get("index")) != act % 10:
			continue
		var cost: int = int(t.call("fix_cost" if kind == ACT_TOWER_FIX else "upgrade_cost"))
		if cost <= 0 or kaynak < cost:
			return false
		kaynak -= cost
		t.call("restore" if kind == ACT_TOWER_FIX else "upgrade")
		var war: Node = get_tree().get_first_node_in_group(&"koridor_savasi")
		if war != null:
			war.set("_sync", 0.0)
		return true
	return false


static func share_of(total: int, people: int) -> int:
	return 0 if total <= 0 else maxi(1, int(floor(float(total) / float(maxi(1, people)))))


func show_gain(at: Vector2, amount: int) -> void:
	var p: Node = _local_player()
	if not (p is Node2D) or (p as Node2D).global_position.distance_to(at) > 420.0:
		return
	var ft: Node2D = FloatingTextScene.instantiate()
	get_tree().current_scene.add_child(ft)
	ft.global_position = at
	ft.call("setup", "+%d" % amount, HT.PRICE)
	var lbl: Label = ft.get("label") as Label
	if lbl != null:
		var icon := Sprite2D.new()
		icon.texture = ICON_TEX
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.scale = Vector2.ONE * 0.5
		icon.position = Vector2(lbl.position.x + lbl.size.x * 0.5 + lbl.get_minimum_size().x * 0.5 + 6.0, lbl.position.y + lbl.get_minimum_size().y * 0.5)
		ft.add_child(icon)


func _sort_depth() -> void:
	if Engine.get_process_frames() % DEPTH_EVERY != 0:
		return
	var chars: Array[Vector4] = DepthOccludersScript.collect_characters(get_tree())
	for p: Dictionary in _pieces:
		if is_instance_valid(p["node"]):
			(p["node"] as CanvasItem).z_index = 2 if _covered(chars, p["x"], p["base"], p["top"], p["half"]) else 0
	for w: Node2D in workers:
		var at: Vector2 = w.global_position
		w.z_index = 2 if _covered(chars, at.x, at.y, at.y - 33.0, 8.0) else 0


static func _covered(chars: Array[Vector4], x: float, base: float, top: float, half: float) -> bool:
	for c: Vector4 in chars:
		if c.y < base and c.y > top and absf(c.x - x) < half + c.z:
			return true
	return false


func _local_player() -> Node:
	return get_tree().get_first_node_in_group("player")


func spot_near(body: Vector2) -> String:
	var feet: Vector2 = body + FEET
	if feet.distance_to((info["uretici"] as Vector2) + Vector2(0, -20)) < float(REACH["uretici"]):
		return "uretici"
	if feet.distance_to((info["araba"] as Vector2) + Vector2(0, -10)) < float(REACH["araba"]):
		return "araba"
	for i in (info["cadirlar"] as Array).size():
		if feet.distance_to((info["cadirlar"][i] as Vector2) + Vector2(0, -10)) < float(REACH["cadir"]):
			return "cadir%d" % i
	return ""


func prompt_text() -> String:
	var p: Node = _local_player()
	if _input_blocked(p):
		return ""
	var spot: String = spot_near((p as Node2D).global_position)
	match spot:
		"":
			return ""
		"uretici":
			var first: String = Loc.t("İşçi sayısı dolu (%d/%d)") % [workers.size(), max_workers()]
			if workers.size() < max_workers():
				first = Loc.t("1: Toplayıcı - %d Kaynak (%d/%d)") % [worker_cost(workers.size()), workers.size(), max_workers()]
			return first + "\n" + squad_prompt()
		"araba":
			if kaynak <= 0:
				return Loc.t("Satılacak Kaynak yok")
			return Loc.t("1: %d Kaynak sat (+%d altın, takıma eşit)") % [mini(SELL_PACK, kaynak), mini(SELL_PACK, kaynak) * SELL_PRICE] \
					+ "\n" + Loc.t("2: Hepsini sat (+%d altın)") % (kaynak * SELL_PRICE)
	var tent: int = int(spot.trim_prefix("cadir"))
	return Loc.t("İşçi çadırı: %d/%d işçi") % [clampi(workers.size() - tent * WORKERS_PER_TENT, 0, WORKERS_PER_TENT), WORKERS_PER_TENT]


func squad_prompt() -> String:
	var army: Node = OrduScript.get_mgr(get_tree())
	var count: int = army.alive_count() if army != null else 0
	if army != null and not army.can_hire():
		return Loc.t("Ordu dolu (%d/%d)") % [count, OrduScript.MAX_SOLDIERS]
	return Loc.t("2: Asker mangası - %d Kaynak (%d/%d)") % [OrduScript.SQUAD_COST, count, OrduScript.MAX_SOLDIERS]


func _input_blocked(player: Node) -> bool:
	if not (player is Node2D) or GameManager.is_game_over or GameManager.is_any_blocking_panel_open() or get_tree().paused or HouseSiege.in_house(player):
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
	var key: int = (event as InputEventKey).keycode
	if key != KEY_1 and key != KEY_2:
		return
	var p: Node = _local_player()
	if _input_blocked(p):
		return
	var spot: String = spot_near((p as Node2D).global_position)
	if spot != "uretici" and spot != "araba":
		return
	get_viewport().set_input_as_handled()
	press(spot, 1 if key == KEY_1 else 2)


func press(spot: String, slot: int) -> void:
	if spot == "araba":
		if kaynak <= 0:
			notify("Satılacak Kaynak yok")
		else:
			request(ACT_SELL if slot == 1 else ACT_SELL_ALL)
	elif slot == 2:
		var army: Node = OrduScript.get_mgr(get_tree())
		if army == null or not army.can_hire():
			notify("Ordu dolu")
		elif kaynak < OrduScript.SQUAD_COST:
			notify("Yeterli Kaynak yok")
		else:
			request(ACT_SQUAD)
	elif workers.size() >= max_workers():
		notify("Çadırlar dolu")
	elif kaynak < worker_cost(workers.size()):
		notify("Yeterli Kaynak yok")
	else:
		request(ACT_WORKER)


func notify(text: String) -> void:
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("_show_notice"):
		main.call("_show_notice", "info", Loc.t(text), "", 1.8)


func _show_prompt(text: String) -> void:
	if _prompt == null:
		return
	_prompt.visible = not text.is_empty()
	if _prompt.visible and _prompt.text != text:
		_prompt.text = text


static func _style(l: Label) -> void:
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", HT.TEXT)
	l.add_theme_color_override("font_outline_color", HT.OUTLINE)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "KampArayuz"
	layer.layer = 41
	add_child(layer)
	_prompt = Label.new()
	_style(_prompt)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -320.0
	_prompt.offset_right = 320.0
	_prompt.offset_top = -302.0
	_prompt.offset_bottom = -222.0
	_prompt.visible = false
	layer.add_child(_prompt)
	_badge = HBoxContainer.new()
	_badge.name = "KaynakSayaci"
	_badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_badge.offset_top = 44.0
	_badge.add_theme_constant_override("separation", 6)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.visible = false
	layer.add_child(_badge)
	var icon := TextureRect.new()
	icon.texture = ICON_TEX
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_child(icon)
	var title := Label.new()
	_style(title)
	title.text = Loc.t("Kaynak")
	_badge.add_child(title)
	_count = Label.new()
	_style(_count)
	_count.add_theme_color_override("font_color", HT.PRICE)
	_badge.add_child(_count)


class Blocker extends Node2D:
	var block_radius: float = 20.0

	func _ready() -> void:
		add_to_group("move_blockers")

	func block_center() -> Vector2:
		return global_position
