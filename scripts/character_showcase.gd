extends TextureRect

const PreloadScript := preload("res://scripts/showcase_preload.gd")
const MAIN_PATH := PreloadScript.MAIN_PATH
const MAP_PATH := PreloadScript.MAP_PATH
const BootArtScript := preload("res://scripts/boot_art.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const CreatureDepthScript := preload("res://scripts/creature_depth.gd")
const FxWarmupScript := preload("res://scripts/fx_warmup.gd")
const DirectorScript := preload("res://scripts/showcase_director.gd")
const DummyScript := preload("res://scripts/showcase_dummy.gd")
const FoesScript := preload("res://scripts/showcase_foes.gd")
const AllyScript := preload("res://scripts/showcase_ally.gd")
const PhysicsInterpScript := preload("res://scripts/physics_interp.gd")
const ScenesScript := preload("res://scripts/showcase_scenes.gd")
const ScenariosScript := preload("res://scripts/showcase_scenarios.gd")
const RandomCharacter := preload("res://scripts/random_character.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const EnchantDefsScript := preload("res://scripts/enchant_defs.gd")
const WORLD_BIT := 1 << 19
const LOBBY_BIT := 1 << 18
const CAMERA_ZOOM := 2.0
const CENTER := Vector2(320, 200)
const HOME := Vector2(288, 218)
const CAM_LEAD := CENTER - HOME
const FOLLOW_PRIORITY := 1000
const FACE_DIR := Vector2.RIGHT
const DUMMY_SPOTS: Array[Vector2] = [Vector2(350, 233), Vector2(378, 213), Vector2(380, 246)]
const ALLY_SPOT := Vector2(330, 224)
const FALLBACK_CHAR := 1
const RING_SCALE := 3
const BUILD_WAIT_FRAMES := 2
const KEEP_KEYS := ["selected_map", "selected_start_weapon", "selected_spiritual", "selected_pet", "selected_char_id",
		"selected_character", "run_character_serial"]

var _vp: SubViewport = null
var _cam: Camera2D = null
var _ear: AudioListener2D = null
var _ring: TextureRect = null
var _ring_tex: AtlasTexture = null
var _main_ps: PackedScene = null
var _active: bool = false
var _ready_world: bool = false
var _building: bool = false
var _req: Dictionary = {}
var _running: Dictionary = {}
var _session: bool = false
var _main: Node2D = null
var _gm_snap: Dictionary = {}
var _saved_serial: int = 0
var _real_scene: Node = null
var _lobby_layer: int = 1
var _root_mask: int = 0
var _exiting: bool = false
var _warming: bool = false
var _warm_done: bool = false


func _init() -> void:
	process_priority = FOLLOW_PRIORITY
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	self_modulate.a = 0.0
	_vp = SubViewport.new()
	_vp.name = "AntrenmanVP"
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.handle_input_locally = false
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vp.snap_2d_transforms_to_pixel = bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", false))
	_vp.snap_2d_vertices_to_pixel = bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", false))
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.canvas_cull_mask = 1 | WORLD_BIT
	_vp.size = Vector2i(16, 16)
	_cam = Camera2D.new()
	_cam.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cam.position = CENTER
	_vp.add_child(_cam)
	_ring_tex = AtlasTexture.new()
	_ring_tex.atlas = BootArtScript.RING
	_ring_tex.region = Rect2(0, 0, BootArtScript.RING_SIZE, BootArtScript.RING_SIZE)
	_ring = TextureRect.new()
	_ring.name = "Halka"
	_ring.texture = _ring_tex
	_ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.custom_minimum_size = Vector2.ONE * BootArtScript.RING_SIZE * RING_SCALE
	add_child(_ring)


func _ready() -> void:
	if PreloadScript.enabled():
		# Önizlemeyi bu ekran BEKLİYOR: hızlı dilim bütçesi (iş parçacığı yok, madde 1411).
		PreloadScript.set_foreground(true)
		PreloadScript.start(get_tree())
	else:
		_main_ps = load(MAIN_PATH) as PackedScene
		set_meta(&"harita", load(MAP_PATH))
		_ready_world = _main_ps != null
	_mount_viewport.call_deferred()
	_vp.world_2d = get_tree().root.world_2d
	texture = _vp.get_texture()
	resized.connect(_fit_viewport)
	get_window().size_changed.connect(_fit_viewport)
	_fit_viewport()
	set_process(true)
	visibility_changed.connect(_sync_active)
	_sync_active()


func _mount_viewport() -> void:
	if is_inside_tree() and not _exiting and is_instance_valid(_vp) and _vp.get_parent() == null:
		get_tree().root.add_child(_vp)


func _pixel_ratio() -> float:
	var win: Window = get_window()
	if win == null:
		return 1.0
	var vis: Vector2 = win.get_visible_rect().size
	if vis.x <= 0.0:
		return 1.0
	return clampf(float(win.size.x) / vis.x, 0.25, 4.0)


func _fit_viewport() -> void:
	var k: float = _pixel_ratio()
	_vp.size = Vector2i(maxi(1, roundi(size.x * k)), maxi(1, roundi(size.y * k)))
	_cam.zoom = Vector2.ONE * CAMERA_ZOOM * k
	var rs: Vector2 = _ring.custom_minimum_size
	_ring.size = rs
	_ring.position = ((size - rs) * 0.5).round()


func _finish_warm() -> void:
	_warming = false
	_warm_done = true
	FxWarmupScript.force_covered = false


func _exit_tree() -> void:
	_exiting = true
	FxWarmupScript.force_covered = false
	PreloadScript.set_foreground(false)
	PreloadScript.pause(get_tree())
	_end_session()
	if is_instance_valid(_vp) and not _vp.is_queued_for_deletion():
		_vp.queue_free()


func _follow_player() -> void:
	var p: Node2D = demo_player()
	if p == null or not p.is_inside_tree():
		return
	var at: Vector2 = PhysicsInterpScript.visual_position(p) + CAM_LEAD
	_cam.position = at
	if is_instance_valid(_ear):
		_ear.position = at


func _process(_delta: float) -> void:
	_follow_player()
	if _warming and FxWarmupScript.is_finished():
		_finish_warm()
		_refresh_demo()
	if not _ready_world and PreloadScript.is_done() and PreloadScript.main_scene() != null:
		_main_ps = PreloadScript.main_scene()
		set_meta(&"harita", PreloadScript.map_scene())
		_ready_world = true
		_refresh_demo()
	var spin: bool = _active and (not _ready_world or _building or _warming)
	_ring.visible = spin
	if spin:
		var f: int = BootArtScript.ring_frame(Time.get_ticks_msec())
		_ring_tex.region = Rect2(f * BootArtScript.RING_SIZE, 0, BootArtScript.RING_SIZE, BootArtScript.RING_SIZE)
	if _ready_world and not _active and not _warming:
		set_process(false)


func show_character(def: Dictionary) -> void:
	show_demo(int(def.get("id", FALLBACK_CHAR)), "char", "")


func show_demo(char_id: int, kind: String, key: String, set_idx: int = 0) -> void:
	_req = {"char": char_id, "kind": kind, "key": key, "set": set_idx}
	_refresh_demo()


func _refresh_demo() -> void:
	if not _ready_world or not _active or _req.is_empty() or _building:
		return
	if _running == _req and is_instance_valid(_main):
		return
	if not _warm_done:
		if not _warming:
			preload("res://scripts/hitch_log.gd").mark("fx_isitma_basladi")
			_warming = true
			FxWarmupScript.force_covered = true
			FxWarmupScript.start(get_tree())
			set_process(true)
		return
	_building = true
	set_process(true)
	_clear_stage()
	for _i in range(BUILD_WAIT_FRAMES):
		await get_tree().process_frame
	_building = false
	if not is_inside_tree() or _exiting or not _active or _req.is_empty():
		return
	_running = _req.duplicate()
	var cid: int = int(_req["char"])
	var kind: String = str(_req["kind"])
	var rnd: bool = RandomCharacter.is_random(cid)
	_start_demo(FALLBACK_CHAR if rnd else cid, kind, str(_req["key"]), int(_req.get("set", 0)), rnd and kind == "char")
	if _running != _req:
		_refresh_demo()


func _start_demo(cid: int, kind: String, key: String, set_idx: int, empty: bool) -> void:
	preload("res://scripts/hitch_log.gd").mark("gosteri_basliyor %d %s" % [cid, kind])
	_begin_session()
	GameManager.preview_character(cid)
	var wkey: String = key if kind == "weapon" else WeaponCatalog.selected()
	var wentry: Dictionary = EnchantDefsScript.new_weapon_entry(wkey, 1, 0) if wkey != "" else {}
	var char_kind: bool = kind == "char" or kind == "skill"
	var first_slot: String = key if kind == "skill" else "skill"
	var story: Dictionary = ScenariosScript.get_for(kind, key)
	var wants: bool = ScenesScript.wants_weapon(cid, first_slot) if char_kind else (story.is_empty() or bool(story.get("silah", false)))
	var armed: bool = not empty and not wentry.is_empty() and wants
	GameManager.owned_weapons = [wentry.duplicate(true)] if armed else []
	GameManager.shield_standart_level = 1
	var dir: Node = DirectorScript.new()
	dir.name = "Yonetici"
	dir.mode = {"weapon": DirectorScript.Mode.WEAPON, "pet": DirectorScript.Mode.PET, "spirit": DirectorScript.Mode.SPIRIT}.get(kind, DirectorScript.Mode.CHAR)
	if empty:
		dir.mode = DirectorScript.Mode.IDLE
	if kind == "skill":
		dir.slots = [key]
	dir.char_id = cid
	dir.set_idx = set_idx
	if kind == "char":
		dir.weapon_entry = wentry
	dir.home = HOME
	dir.face_dir = FACE_DIR
	dir.pet = key if kind == "pet" else ""
	dir.spirit = key if kind == "spirit" else ""
	dir.story = story
	var m: Node2D = _main_ps.instantiate() as Node2D
	m.set("showcase", true)
	m.visibility_layer = WORLD_BIT
	var p: Node2D = m.get_node("Player") as Node2D
	var pcam: Camera2D = p.get_node_or_null("Camera2D") as Camera2D
	if pcam:
		pcam.enabled = false
	p.set("level", _unlock_level(cid))
	p.set("input_override", dir)
	if "buyucu_variation_set" in p:
		p.set("buyucu_variation_set", set_idx)
	_main = m
	NetworkManager.offline_root = m
	_bind_layers(m)
	m.tree_entered.connect(_on_main_entered.bind(m), CONNECT_ONE_SHOT)
	get_tree().root.add_child(m)
	_mute_input(m)
	var hud: Node = m.get_node_or_null("HUD")
	if hud is CanvasLayer:
		(hud as CanvasLayer).visible = false
		hud.process_mode = Node.PROCESS_MODE_DISABLED
	for layer_name: String in ["MerchantArrowLayer", "WorldEventBannerLayer", "BossBarLayer"]:
		var l: Node = m.get_node_or_null(layer_name)
		if l is CanvasLayer:
			(l as CanvasLayer).visible = false
	var ear := AudioListener2D.new()
	ear.name = "GosteriKulak"
	ear.position = CENTER
	m.add_child(ear)
	ear.make_current()
	_ear = ear
	var plan: Dictionary = ScenesScript.stage_for(cid, kind, dir.slots, set_idx, key)
	if empty:
		plan = {"foes": {}, "hp": 1.0, "ally": 0, "kukla": false}
	if bool(plan["kukla"]):
		var spots: Array = (story["kukla"] as Array).map(func(o: Vector2) -> Vector2: return HOME + o) if story.has("kukla") else DUMMY_SPOTS
		for spot: Vector2 in spots:
			var d: Node2D = DummyScript.new()
			d.position = spot
			m.add_child(d)
			dir.dummies.append(d)
	if not (plan["foes"] as Dictionary).is_empty():
		var foes: Node2D = FoesScript.new()
		foes.name = "Yaratiklar"
		var opening: Dictionary = ScenesScript.scene_of(ScenesScript.for_slot(cid, first_slot, set_idx)) if char_kind else plan
		foes.want = opening["foes"]
		foes.hp_mult = float(opening["hp"])
		foes.staged = not story.is_empty()
		m.add_child(foes)
		dir.foes = foes
	if int(plan["ally"]) > 0:
		var ally: Node2D = AllyScript.create(int(plan["ally"]), HOME + (story["muttefik"] as Vector2) if story.has("muttefik") else ALLY_SPOT)
		ally.z_index = CreatureDepthScript.base_z_of(p)
		m.add_child(ally)
		var rps: Variant = m.get("_remote_players")
		if rps is Dictionary:
			(rps as Dictionary)[AllyScript.FAKE_PEER] = ally
		dir.ally = ally
	m.add_child(dir)
	p.global_position = HOME
	p.reset_physics_interpolation()
	p.call("refresh_shield_stats")
	p.set("item_shield_hp", p.get("item_shield_max"))
	p.emit_signal("item_shield_changed", p.get("item_shield_hp"), p.get("item_shield_max"))
	if not bool(p.get("mana_shield_on")):
		p.call("set_mana_shield", true)
	if empty:
		p.visible = false
		p.process_mode = Node.PROCESS_MODE_DISABLED
	dir.player = p
	_follow_player()
	_cam.make_current()
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	self_modulate.a = 1.0


func _on_main_entered(m: Node) -> void:
	if is_instance_valid(m) and m.get_parent() == get_tree().root:
		get_tree().current_scene = m


func _on_node_added(n: Node) -> void:
	if not is_instance_valid(_main) or not (n == _main or _main.is_ancestor_of(n)):
		return
	if n is CanvasLayer and (n as CanvasLayer).custom_viewport != _vp:
		_bind_late.call_deferred(n)
	if n is CanvasItem and ((n as CanvasItem).visibility_layer & 1) != 0:
		(n as CanvasItem).visibility_layer = ((n as CanvasItem).visibility_layer & ~1) | WORLD_BIT
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not n.is_node_ready():
		n.ready.connect(_mute_one.bind(n), CONNECT_ONE_SHOT)
	_mute_one(n)


func _bind_late(n: Variant) -> void:
	if is_instance_valid(n) and n is CanvasLayer and (n as CanvasLayer).custom_viewport != _vp and is_instance_valid(_vp):
		n.tree_exiting.connect(_unbind_one.bind(n), CONNECT_ONE_SHOT)
		(n as CanvasLayer).custom_viewport = _vp
		n.set_meta(&"gosteri_gec", true)


func _unbind_one(n: Node) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and is_instance_valid(n) and n.is_inside_tree():
		(n as CanvasLayer).visible = false
		(n as CanvasLayer).custom_viewport = tree.root


static func _unbind_layers(n: Node, home: Viewport) -> void:
	if n is CanvasLayer:
		(n as CanvasLayer).visible = false
		if n.is_inside_tree() and n.has_meta(&"gosteri_gec"):
			(n as CanvasLayer).custom_viewport = home
	for c: Node in n.get_children():
		_unbind_layers(c, home)


func _bind_layers(n: Node) -> void:
	if n is CanvasLayer:
		(n as CanvasLayer).custom_viewport = _vp
	for c: Node in n.get_children():
		_bind_layers(c)


func _mute_one(n: Node) -> void:
	if not is_instance_valid(n):
		return
	n.set_process_input(false)
	n.set_process_unhandled_input(false)
	n.set_process_unhandled_key_input(false)
	n.set_process_shortcut_input(false)


func _mute_input(n: Node) -> void:
	_mute_one(n)
	for c: Node in n.get_children():
		_mute_input(c)


static func _unlock_level(cid: int) -> int:
	var lv: int = 1
	for slot: String in ["skill", "skill2", "skill3"]:
		lv = maxi(lv, Characters.skill_unlock_level(cid, slot))
	return lv


func _begin_session() -> void:
	if _session:
		return
	_session = true
	var tree: SceneTree = get_tree()
	_real_scene = tree.current_scene
	if not GameManager.scene_leaving.is_connected(_end_session):
		GameManager.scene_leaving.connect(_end_session)
	for sig: Signal in [GameManager.run_character_committing, GameManager.run_about_to_reset]:
		if not sig.is_connected(_end_session):
			sig.connect(_end_session)
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	_gm_snap = _snapshot(GameManager)
	_saved_serial = GameManager.run_character_serial
	if _real_scene is CanvasItem:
		_lobby_layer = (_real_scene as CanvasItem).visibility_layer
		(_real_scene as CanvasItem).visibility_layer = LOBBY_BIT
	_root_mask = tree.root.canvas_cull_mask
	tree.root.canvas_cull_mask = (_root_mask & ~WORLD_BIT) | LOBBY_BIT
	MapProfilesScript.showcase_on = true
	GameManager.invalidate_map_caches()


func _end_session() -> void:
	_clear_stage()
	_running = {}
	if not _session:
		return
	_session = false
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if GameManager.scene_leaving.is_connected(_end_session):
		GameManager.scene_leaving.disconnect(_end_session)
	for sig: Signal in [GameManager.run_character_committing, GameManager.run_about_to_reset]:
		if sig.is_connected(_end_session):
			sig.disconnect(_end_session)
	if tree != null and tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
	if is_instance_valid(_real_scene) and _real_scene is CanvasItem:
		(_real_scene as CanvasItem).visibility_layer = _lobby_layer
	if tree != null:
		tree.root.canvas_cull_mask = _root_mask
	_real_scene = null
	MapProfilesScript.showcase_on = false
	var keep_sel: bool = GameManager.run_character_serial == _saved_serial
	_restore(GameManager, _gm_snap, keep_sel)
	_gm_snap = {}
	GameManager.invalidate_map_caches()


func _clear_stage() -> void:
	self_modulate.a = 0.0
	if is_instance_valid(_vp):
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if is_instance_valid(_main):
		var p: Node = _main.get_node_or_null("Player")
		if p:
			p.set("input_override", null)
		if tree != null and tree.current_scene == _main:
			tree.current_scene = _real_scene if is_instance_valid(_real_scene) else null
		_main.process_mode = Node.PROCESS_MODE_DISABLED
		_main.visible = false
		if tree != null:
			_unbind_layers(_main, tree.root)
		var par: Node = _main.get_parent()
		if par != null and not _exiting:
			par.remove_child(_main)
		_main.queue_free()
		if _session:
			_restore(GameManager, _gm_snap, true)
	_main = null
	if NetworkManager.offline_root != null and not is_instance_valid(NetworkManager.offline_root):
		NetworkManager.offline_root = null
	elif NetworkManager.offline_root != null and NetworkManager.offline_root.is_queued_for_deletion():
		NetworkManager.offline_root = null


static func _snapshot(o: Object) -> Dictionary:
	var out: Dictionary = {}
	for prop: Dictionary in o.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = o.get(prop["name"])
		out[prop["name"]] = v.duplicate(true) if v is Array or v is Dictionary else v
	return out


static func _restore(o: Object, snap: Dictionary, with_selection: bool) -> void:
	for k: String in snap:
		if KEEP_KEYS.has(k) and not (with_selection and (k == "selected_char_id" or k == "selected_character")):
			continue
		var v: Variant = snap[k]
		if typeof(o.get(k)) == typeof(v) and o.get(k) == v:
			continue
		o.set(k, v.duplicate(true) if v is Array or v is Dictionary else v)


func _sync_active() -> void:
	_active = is_visible_in_tree()
	if _active:
		set_process(true)
		_refresh_demo()
	else:
		FxWarmupScript.force_covered = false
		_warming = false
		_end_session()


func is_ready_world() -> bool:
	return _ready_world


func demo_main() -> Node2D:
	return _main if is_instance_valid(_main) else null


func demo_player() -> Node2D:
	return _main.get_node_or_null("Player") as Node2D if is_instance_valid(_main) else null


func demo_dummies() -> Array:
	var out: Array = []
	if is_instance_valid(_main):
		for c: Node in _main.get_children():
			if c.get_script() == DummyScript:
				out.append(c)
	return out


func demo_foes() -> Array:
	var f: Node = _main.get_node_or_null("Yaratiklar") if is_instance_valid(_main) else null
	return f.call("live") if f != null else []


func demo_ally() -> Node2D:
	if not is_instance_valid(_main):
		return null
	for c: Node in _main.get_children():
		if c.is_in_group(AllyScript.GROUP):
			return c as Node2D
	return null
