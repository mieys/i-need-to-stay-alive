extends Control


const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const LOAD_SHARE := 95.0
const HANDOFF_VALUE := 97.0
const FILL_SPEED := 160.0
const NO_DEP_SCAN_EXT: Array[String] = ["png", "jpg", "webp", "svg", "wav", "mp3", "ogg", "ttf", "otf", "gdshader"]
const OverlayScript: GDScript = preload("res://scripts/loading_overlay.gd")
const HitchLogScript := preload("res://scripts/hitch_log.gd")
const LOAD_WEIGHT_PER_KB := {"gd": 1.0, "tscn": 0.25, "scn": 0.25, "tres": 0.02, "res": 0.02}
const LOAD_WEIGHT_FALLBACK := {"gd": 20.0, "tscn": 10.0, "scn": 10.0}
const LOAD_WEIGHT_DEFAULT := 0.05
const STEP_CREEP_MAX := 0.85
const STEP_CREEP_RATE := 0.5
const WAIT_FOR_OTHERS_TIMEOUT := 30.0
const WAIT_FOR_HOST_TIMEOUT := 120.0

@onready var progress_bar: ProgressBar = $ProgressBar
@onready var status_label: Label = $StatusLabel

var _elapsed: float = 0.0
var _local_load_done: bool = false
var _proceeded: bool = false
var _disconnected: bool = false
var _leave_path: String = ""
var _quitting: bool = false
var _wait_elapsed: float = 0.0

var _thread: Thread = null
var _mutex := Mutex.new()
var _abort: bool = false
var _t_scan_done: bool = false
var _t_scan_seen: int = 0
var _t_scan_pending: int = 0
var _t_weight_total: float = 0.0
var _t_weight_done: float = 0.0
var _t_cur_weight: float = 0.0
var _t_cur_msec: int = 0
var _loaded_refs: Array = []
const WARM_LIST_PATH := "res://scripts/fx_warmup_list.gd"
const FX_WARMUP_PATH := "res://scripts/fx_warmup.gd"
var _warm_paths: Dictionary = {}
var _warm_refs: Array = []
const BootPreloadList := preload("res://scripts/boot_preload_list.gd")
const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const MapProfilesScript: GDScript = preload("res://scripts/map_profiles.gd")
const BOOT_EXTENSIONS: Array[String] = ["png", "tres", "tscn", "res", "wav", "ogg", "mp3", "gdshader", "gd"]
var _boot_extra: Array[String] = []
var _boot_extra_set: Dictionary = {}
var autostart_loader: bool = true
var main_scene_path: String = MAIN_SCENE_PATH

const PotpourriLogo := preload("res://scripts/potpourri_logo.gd")
const LOGO_TOP := -375.0
const HudTheme := preload("res://scripts/hud_theme.gd")
const ShopsFlag := preload("res://scripts/shops_flag.gd")
const FONT_TEXT: Font = preload("res://assets/fonts/m5x7.ttf")
const FONT_NUM: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const CHAR_BASE_SCALE := 2.2368375
const PARTY_PX := 4.0
const PARTY_STEP := 129.0
const PARTY_FOOT_Y := -24.0
const PARTY_MAX := 8
const STATUS_RECT := Rect2(-600.0, 36.0, 1200.0, 56.0)
const BAR_RECT := Rect2(-300.0, 102.0, 600.0, 24.0)
const PCT_RECT := Rect2(-300.0, 141.0, 600.0, 30.0)
const TIP_BOTTOM := 108.0
const STATUS_FONT := 48
const TIP_FONT := 32
const PCT_FONT := 18
const ARRIVE_RUN_TIME := 0.35
const SHOP_TIP := "Satıcının güvenli bölgesinde zaman durur - yaratıklar güçlenmez."
const TIPS: Array[String] = [
	"%s tuşu ruhani yeteneğini kullanır.",
	"Bir kademenin boss'u yaşadıkça yeni kademe başlamaz.",
	"Evin içindeyken yaratıklar sana saldıramaz.",
	"Elit sandıklar herkese birer epik eşya verir.",
	"Normal sandıklar oyunculara sırayla verilir.",
	"Hiç can hakkın kalmazsa 5 dakikada bir kalp yenilenir.",
	"%s tuşu ile etkileşime girersin.",
	"%s, %s ve %s yeteneklerin seviye atladıkça açılır.",
]
const TIP_ACTIONS := {
	"%s tuşu ruhani yeteneğini kullanır.": ["skill4"],
	"%s tuşu ile etkileşime girersin.": ["interact"],
	"%s, %s ve %s yeteneklerin seviye atladıkça açılır.": ["skill", "skill2", "skill3"],
}

var _overlay: CanvasLayer = null
var _stage: Control = null
var _party: Array[AnimatedSprite2D] = []
var _pct_label: Label = null
var _tip_label: Label = null


func _ready() -> void:
	_build_scene()
	status_label.text = "YÜKLENİYOR"
	progress_bar.value = 0.0
	NetworkManager.host_left_game.connect(_on_disconnected)
	NetworkManager.server_disconnected.connect(_on_disconnected)
	get_tree().auto_accept_quit = false
	if autostart_loader:
		start_loader()


func start_loader() -> void:
	if main_scene_path == MAIN_SCENE_PATH:
		MapProfilesScript.apply_forced_map()
		_boot_extra = boot_extra_paths(GameManager.selected_char_id, str(GameManager.selected_spiritual))
		for mp: String in MapProfilesScript.preload_paths():
			if not _boot_extra.has(mp):
				_boot_extra.append(mp)
		for bp: String in _boot_extra:
			_boot_extra_set[bp] = true
	_thread = Thread.new()
	_thread.start(_load_worker, Thread.PRIORITY_LOW)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		_quit_when_loader_stops()


func _exit_tree() -> void:
	_request_abort()
	_join_loader()
	if not NetworkManager.is_closing_for_quit():
		get_tree().auto_accept_quit = true


func _build_scene() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "LoadingOverlay"
	_overlay.set_script(OverlayScript)
	add_child(_overlay)
	var holder := Control.new()
	holder.name = "Holder"
	holder.theme = theme
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(holder)
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = HudTheme.DEEP
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(bg)
	for n: String in ["StatusLabel", "ProgressBar"]:
		var c: Node = get_node_or_null(n)
		if c:
			c.reparent(holder, false)

	_stage = Control.new()
	_stage.name = "PartyStage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	holder.add_child(_stage)
	_build_party()

	var logo: Control = PotpourriLogo.new()
	logo.name = "Logo"
	holder.add_child(logo)
	var lsz: Vector2 = logo.custom_minimum_size
	_center_anchor(logo, Rect2(-roundf(lsz.x * 0.5), LOGO_TOP, lsz.x, lsz.y))

	var trough := StyleBoxFlat.new()
	trough.bg_color = HudTheme.WIN_INSET
	trough.border_color = HudTheme.WIN_LINE
	trough.set_border_width_all(3)
	trough.anti_aliasing = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = HudTheme.ACCENT
	fill.border_color = Color(0, 0, 0, 0)
	fill.set_border_width_all(6)
	fill.anti_aliasing = false
	progress_bar.add_theme_stylebox_override("background", trough)
	progress_bar.add_theme_stylebox_override("fill", fill)
	progress_bar.show_percentage = false
	_center_anchor(progress_bar, BAR_RECT)

	_style_label(status_label, FONT_TEXT, STATUS_FONT, HudTheme.TEXT)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_anchor(status_label, STATUS_RECT)

	_pct_label = Label.new()
	_pct_label.name = "PercentLabel"
	_pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_pct_label, FONT_NUM, PCT_FONT, HudTheme.PRICE)
	holder.add_child(_pct_label)
	_center_anchor(_pct_label, PCT_RECT)
	progress_bar.value_changed.connect(_on_bar_value)
	_on_bar_value(progress_bar.value)

	var row := HBoxContainer.new()
	row.name = "TipRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.anchor_left = 0.0
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_top = -TIP_BOTTOM
	row.offset_bottom = -TIP_BOTTOM + 40.0
	holder.add_child(row)
	var head := Label.new()
	head.text = "İPUCU  "
	_style_label(head, FONT_TEXT, TIP_FONT, HudTheme.ACCENT)
	row.add_child(head)
	_tip_label = Label.new()
	_tip_label.name = "TipLabel"
	var pool: Array[String] = tip_pool()
	_tip_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_tip_label.text = tip_text(pool[randi() % pool.size()])
	_style_label(_tip_label, FONT_TEXT, TIP_FONT, HudTheme.DIM)
	row.add_child(_tip_label)


static func tip_text(pattern: String) -> String:
	var text: String = TranslationServer.translate(pattern)
	var actions: Array = TIP_ACTIONS.get(pattern, [])
	if actions.is_empty():
		return text
	return text % actions.map(func(a: String) -> String: return GameManager.get_action_hint_label(a))


static func tip_pool() -> Array[String]:
	var pool: Array[String] = TIPS.duplicate()
	if ShopsFlag.merchant_enabled:
		pool.push_front(SHOP_TIP)
	return pool


static func boot_extra_paths(char_id: int, spiritual: String) -> Array[String]:
	var out: Array[String] = []
	var seen: Dictionary = {}
	var add := func(p: Variant) -> void:
		if p is String and (p as String).begins_with("res://") and BOOT_EXTENSIONS.has((p as String).get_extension().to_lower()) and not seen.has(p):
			seen[p] = true
			out.append(p)
	var def: Dictionary = Characters.get_def(char_id)
	for k: Variant in def:
		var v: Variant = def[k]
		if v is Array:
			for e: Variant in v:
				add.call(e)
		else:
			add.call(v)
	var sp: Dictionary = SpiritualSkillsScript.get_def(spiritual)
	add.call(sp.get("icon", ""))
	for bp: String in BootPreloadList.PATHS:
		add.call(bp)
	return out


static func party_chars(local_char: int, lobby: Dictionary, me: int, mp: bool) -> Array[int]:
	var out: Array[int] = [local_char]
	if not mp:
		return out
	var ids: Array = lobby.keys()
	ids.sort()
	for id: Variant in ids:
		if int(id) == me or out.size() >= PARTY_MAX:
			continue
		var info: Variant = lobby[id]
		if info is Dictionary and (info as Dictionary).has("char_id"):
			out.append(int((info as Dictionary)["char_id"]))
	return out


func _build_party() -> void:
	var me: int = multiplayer.get_unique_id() if multiplayer and multiplayer.has_multiplayer_peer() else 1
	var chars: Array[int] = party_chars(GameManager.selected_char_id, NetworkManager.lobby_players, me, NetworkManager.is_multiplayer_active)
	var n: int = chars.size()
	for i in range(n):
		var x: float = roundf((float(n - 1) * 0.5 - float(i)) * PARTY_STEP / 3.0) * 3.0
		var s: AnimatedSprite2D = _party_sprite(chars[i], Vector2(x, PARTY_FOOT_Y))
		if s:
			s.frame = (i * 3) % maxi(1, s.sprite_frames.get_frame_count(s.animation))
			_party.append(s)


func _party_sprite(char_id: int, foot: Vector2) -> AnimatedSprite2D:
	var def: Dictionary = Characters.get_def(char_id)
	var path: String = str(def.get("frames", ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var frames: SpriteFrames = load(path) as SpriteFrames
	if frames == null:
		return null
	var anim: String = "walk_right" if frames.has_animation("walk_right") else ("run_right" if frames.has_animation("run_right") else "")
	if anim == "":
		return null
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ratio: float = (def.get("scale", Vector2.ONE * CHAR_BASE_SCALE) as Vector2).x / CHAR_BASE_SCALE
	s.scale = Vector2.ONE * maxf(1.0, roundf(PARTY_PX * ratio))
	s.set_meta("foot", foot)
	_stage.add_child(s)
	_play_on_foot(s, anim)
	return s


func _play_on_foot(s: AnimatedSprite2D, anim: String) -> void:
	s.play(anim)
	var foot: Vector2 = s.get_meta("foot", Vector2.ZERO)
	s.position = Vector2(foot.x, foot.y - _foot_offset(s.sprite_frames.get_frame_texture(anim, 0)) * s.scale.y).round()


func _style_label(l: Label, font: Font, size: int, color: Color) -> void:
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)


func _on_bar_value(v: float) -> void:
	if is_instance_valid(_pct_label):
		_pct_label.text = "%" + str(int(round(v)))


func _center_anchor(c: Control, r: Rect2) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = r.position.x
	c.offset_right = r.end.x
	c.offset_top = r.position.y
	c.offset_bottom = r.end.y


static func _foot_offset(tex: Texture2D, region: Rect2i = Rect2i()) -> float:
	if tex == null:
		return 0.0
	var img: Image = tex.get_image()
	if img == null:
		return 0.0
	if img.is_compressed():
		img.decompress()
	if region.size != Vector2i.ZERO:
		img = img.get_region(region)
	var used: Rect2i = img.get_used_rect()
	if used.size.y <= 0:
		return img.get_height() * 0.5
	return float(used.end.y) - img.get_height() * 0.5


func _process(delta: float) -> void:
	if _proceeded or _disconnected:
		return

	if not _local_load_done:
		_elapsed += delta
		var target: float = _load_progress() * LOAD_SHARE
		progress_bar.value = move_toward(progress_bar.value, target, FILL_SPEED * delta)

		if _loader_finished() and progress_bar.value >= LOAD_SHARE - 0.01:
			_join_loader()
			_local_load_done = true
			NetworkManager.mark_local_loading_done()
		return

	if NetworkManager.is_multiplayer_active and not NetworkManager.all_players_loading_done():
		_wait_elapsed += delta

		var host_ready: bool = NetworkManager.is_host_loading_done()
		var wait_limit: float = WAIT_FOR_OTHERS_TIMEOUT if host_ready else WAIT_FOR_HOST_TIMEOUT
		status_label.text = "DİĞER OYUNCULAR BEKLENİYOR" if host_ready else "HOST BEKLENİYOR"

		if _wait_elapsed >= wait_limit:
			push_warning("[LoadingScreen] Diğer oyuncular %.0f sn içinde hazır olmadı, yine de devam ediliyor." % wait_limit)
			_proceed()
		return

	_proceed()


func _load_worker() -> void:
	var root_path: String = main_scene_path
	var stack: Array = [root_path]
	var seen: Dictionary = {}
	var order: Array = []
	var roots: Array = []
	while not stack.is_empty():
		if _aborted():
			return
		var path: String = stack.pop_back()
		if seen.has(path):
			continue
		seen[path] = true
		if not NO_DEP_SCAN_EXT.has(path.get_extension().to_lower()):
			for d: String in ResourceLoader.get_dependencies(path):
				var dp: String = _dep_path(d)
				if path == root_path and dp.get_extension() == "gd":
					roots.append(dp)
				if dp != "" and not seen.has(dp):
					stack.append(dp)
		order.append(path)
		_mutex.lock()
		_t_scan_seen = seen.size()
		_t_scan_pending = stack.size()
		_mutex.unlock()
	var plan: Array = load_plan(order, roots, root_path)
	if root_path == MAIN_SCENE_PATH and ResourceLoader.exists(WARM_LIST_PATH):
		var wl: Script = ResourceLoader.load(WARM_LIST_PATH) as Script
		var paths: Variant = wl.get_script_constant_map().get("PATHS", []) if wl else []
		for wp: String in paths:
			if not seen.has(wp):
				seen[wp] = true
				_warm_paths[wp] = true
				plan.append(wp)
	for ep: String in _boot_extra:
		if not seen.has(ep):
			seen[ep] = true
			plan.append(ep)
	var weights: Array = []
	var total: float = 0.0
	for p: String in plan:
		var w: float = _estimate_weight(p)
		weights.append(w)
		total += w
	_mutex.lock()
	_t_weight_total = total
	_t_scan_done = true
	_mutex.unlock()
	for i in range(plan.size()):
		if _aborted():
			return
		var p: String = plan[i]
		if not ResourceLoader.has_cached(p) and ResourceLoader.exists(p):
			_mutex.lock()
			_t_cur_weight = float(weights[i])
			_t_cur_msec = Time.get_ticks_msec()
			_mutex.unlock()
			var r: Resource = ResourceLoader.load(p)
			if r:
				if _warm_paths.has(p):
					_warm_refs.append(r)
				else:
					_loaded_refs.append(r)
		_mutex.lock()
		_t_weight_done += float(weights[i])
		_t_cur_weight = 0.0
		_mutex.unlock()
	if _aborted():
		return
	var main_res: Resource = ResourceLoader.load(root_path)
	if main_res:
		_loaded_refs.append(main_res)


static func load_plan(scan_order: Array, root_scripts: Array, root_path: String = MAIN_SCENE_PATH) -> Array:
	var plan: Array = scan_order.duplicate()
	plan.reverse()
	plan.erase(root_path)
	for rp: String in root_scripts:
		if plan.has(rp):
			plan.erase(rp)
			plan.append(rp)
	return plan


func _aborted() -> bool:
	_mutex.lock()
	var a: bool = _abort
	_mutex.unlock()
	return a


func _loader_finished() -> bool:
	return _thread == null or not _thread.is_alive()


func _join_loader() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null


func _load_progress() -> float:
	if _loader_finished():
		return 1.0
	_mutex.lock()
	var scan_done: bool = _t_scan_done
	var seen: int = _t_scan_seen
	var pending: int = _t_scan_pending
	var total: float = _t_weight_total
	var done: float = _t_weight_done
	var cur_w: float = _t_cur_weight
	var cur_ms: int = _t_cur_msec
	_mutex.unlock()
	if not scan_done:
		return 0.05 * float(seen) / float(seen + pending + 1)
	if total <= 0.0:
		return 1.0
	if cur_w > 0.0:
		done += cur_w * minf(STEP_CREEP_MAX, (Time.get_ticks_msec() - cur_ms) / 1000.0 * STEP_CREEP_RATE)
	return 0.05 + 0.95 * clampf(done / total, 0.0, 1.0)


static func _dep_path(d: String) -> String:
	var parts: PackedStringArray = d.split("::")
	var p: String = parts[parts.size() - 1] if parts.size() >= 3 else parts[0]
	if p.begins_with("uid://"):
		var id: int = ResourceUID.text_to_id(p)
		p = ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
	return p


static func _estimate_weight(path: String) -> float:
	var ext: String = path.get_extension().to_lower()
	if not LOAD_WEIGHT_PER_KB.has(ext):
		return LOAD_WEIGHT_DEFAULT
	var bytes: int = _file_size(path)
	if bytes <= 0:
		return float(LOAD_WEIGHT_FALLBACK.get(ext, LOAD_WEIGHT_DEFAULT))
	return maxf(LOAD_WEIGHT_DEFAULT, float(LOAD_WEIGHT_PER_KB[ext]) * bytes / 1024.0)


static func _file_size(path: String) -> int:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f:
		return f.get_length()
	var remap: FileAccess = FileAccess.open(path + ".remap", FileAccess.READ)
	if remap == null:
		return 0
	var txt: String = remap.get_as_text()
	var i: int = txt.find("path=\"")
	if i < 0:
		return 0
	var target: String = txt.substr(i + 6, txt.find("\"", i + 6) - (i + 6))
	var t: FileAccess = FileAccess.open(target, FileAccess.READ)
	return t.get_length() if t else 0


func _proceed() -> void:
	_proceeded = true
	HitchLogScript.mark("yukleme_proceed")
	var packed: PackedScene = load(main_scene_path) as PackedScene
	status_label.text = "OYUN BAŞLIYOR"
	get_tree().call_group("menu_music", "release_map_music")
	await _arrive()
	if not is_inside_tree() or _disconnected:
		return
	set_process(false)
	await get_tree().process_frame
	if not is_inside_tree() or _disconnected:
		return
	if not _warm_refs.is_empty():
		var fw: Script = load(FX_WARMUP_PATH) as Script
		if fw:
			fw.call("adopt", _warm_refs)
		_warm_refs = []
	if is_instance_valid(_overlay):
		_overlay.reparent(get_tree().root)
		_overlay.call("begin_handoff", progress_bar)
	HitchLogScript.mark("yukleme_sahne_degisiyor")
	if packed:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(main_scene_path)


func _arrive() -> void:
	var tw := create_tween()
	tw.tween_property(progress_bar, "value", HANDOFF_VALUE, ARRIVE_RUN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	if not is_inside_tree():
		return
	_stop_party()


func _stop_party() -> void:
	for s: AnimatedSprite2D in _party:
		if is_instance_valid(s) and s.sprite_frames.has_animation("idle_right"):
			_play_on_foot(s, "idle_right")


func _on_disconnected() -> void:
	if _proceeded or _disconnected:
		return
	_disconnected = true
	status_label.text = "BAĞLANTI KESİLDİ. ANA MENÜYE DÖNÜLÜYOR..."
	var timer: SceneTreeTimer = get_tree().create_timer(1.6)
	timer.timeout.connect(func():
		if is_inside_tree():
			leave_to("res://scenes/main_menu.tscn")
	)


func leave_to(path: String) -> void:
	var waiting: bool = _leave_path != ""
	_leave_path = path
	_disconnected = true
	_request_abort()
	if waiting:
		return
	while not _loader_finished():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_join_loader()
	GameManager.change_scene_file(_leave_path)


func _quit_when_loader_stops() -> void:
	if _quitting:
		return
	_quitting = true
	_disconnected = true
	_request_abort()
	while not _loader_finished():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_join_loader()
	if not NetworkManager.is_closing_for_quit():
		get_tree().quit()


func is_loader_busy() -> bool:
	return not _loader_finished()


func _request_abort() -> void:
	_mutex.lock()
	_abort = true
	_mutex.unlock()
