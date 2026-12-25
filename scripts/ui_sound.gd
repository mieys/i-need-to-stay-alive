extends Node


const CLICK_SOUND := preload("res://assets/audio/ui_click.wav")
const SETTINGS_PATH := "user://audio_settings.cfg"
const MASTER_BUS_NAME := "Master"

const AudioBuses := preload("res://scripts/audio_buses.gd")
const LocalizationScript := preload("res://scripts/localization.gd")

var _player: AudioStreamPlayer
var master_volume_percent: float = 100.0
var music_volume_percent: float = 100.0

const DISPLAY_SETTINGS_PATH := "user://display_settings.cfg"
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]
const DEFAULT_RESOLUTION_INDEX := 2

var is_fullscreen: bool = true
var resolution_index: int = DEFAULT_RESOLUTION_INDEX
var show_fps: bool = false
const UI_OPACITY_GROUP := &"ui_opacity"
const UI_OPACITY_MIN_PERCENT := 25.0
var ui_opacity_percent: float = 100.0
var camera_shake_percent: float = 100.0
const UiAnimScript := preload("res://scripts/ui_anim.gd")
var ui_anim_enabled: bool = true
signal touch_settings_changed
const TOUCH_BUTTON_SCALE_MIN := 80.0
const TOUCH_BUTTON_SCALE_MAX := 130.0
var touch_joystick_fixed: bool = false
var touch_button_scale_percent: float = 100.0
var touch_vibration: bool = true
func set_touch_joystick_fixed(on: bool) -> void:
	touch_joystick_fixed = on
	_save_display_settings()
	touch_settings_changed.emit()
func set_touch_button_scale_percent(percent: float) -> void:
	touch_button_scale_percent = clampf(snappedf(percent, 5.0), TOUCH_BUTTON_SCALE_MIN, TOUCH_BUTTON_SCALE_MAX)
	_save_display_settings()
	touch_settings_changed.emit()
func set_touch_vibration(on: bool) -> void:
	touch_vibration = on
	_save_display_settings()
	touch_settings_changed.emit()
const GameCursorScript := preload("res://scripts/game_cursor.gd")
const UiHideScript := preload("res://scripts/ui_hide.gd")

signal graphics_changed
enum GfxPreset { LOW, MEDIUM, HIGH, CUSTOM }
const GFX_PRESET_NAMES: Array[String] = ["Düşük", "Orta", "Yüksek", "Özel"]
const GFX_PRESET_VALUES := {
	GfxPreset.LOW: [false, false, 0.75],
	GfxPreset.MEDIUM: [false, true, 1.0],
	GfxPreset.HIGH: [true, true, 1.0],
}
const RENDER_SCALES: Array[float] = [1.0, 0.75, 0.5]
const FPS_LIMITS: Array[int] = [30, 60, 120, 0]
var gfx_preset: int = GfxPreset.HIGH
var gfx_sun_clouds: bool = true
var gfx_ground_detail: bool = true
var gfx_wind_fx: bool = true
var gfx_render_scale: float = 1.0
var fps_limit: int = 0


func _ready() -> void:
	_load_audio_settings()
	_load_display_settings()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_player.stream = CLICK_SOUND
	_player.volume_db = -6.0
	add_child(_player)
	add_child(preload("res://scripts/menu_music.gd").new())
	add_child(UiAnimScript.new())
	add_child(GameCursorScript.new())
	add_child(UiHideScript.new())


func play_click() -> void:
	if not _player:
		return
	_player.pitch_scale = randf_range(0.9, 1.1)
	_player.play()


func set_master_volume_percent(percent: float) -> void:
	master_volume_percent = clamp(percent, 0.0, 100.0)
	var bus_index: int = AudioServer.get_bus_index(MASTER_BUS_NAME)
	if bus_index < 0:
		return
	var linear_volume: float = master_volume_percent / 100.0
	var volume_db: float = -80.0 if linear_volume <= 0.0 else linear_to_db(linear_volume)
	AudioServer.set_bus_volume_db(bus_index, volume_db)
	_save_audio_settings()


func set_music_volume_percent(percent: float) -> void:
	music_volume_percent = clamp(percent, 0.0, 100.0)
	var bus_index: int = AudioServer.get_bus_index(AudioBuses.music_bus())
	if bus_index >= 0:
		var linear_volume: float = music_volume_percent / 100.0
		AudioServer.set_bus_volume_db(bus_index, -80.0 if linear_volume <= 0.0 else linear_to_db(linear_volume))
	_save_audio_settings()


func _save_audio_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "master_volume_percent", master_volume_percent)
	config.set_value("audio", "music_volume_percent", music_volume_percent)
	config.save(SETTINGS_PATH)


func _load_audio_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		master_volume_percent = float(config.get_value("audio", "master_volume_percent", 100.0))
		music_volume_percent = float(config.get_value("audio", "music_volume_percent", 100.0))
	set_master_volume_percent(master_volume_percent)
	set_music_volume_percent(music_volume_percent)


func connect_all_buttons(root: Node) -> void:
	_connect_recursive(root)


func _connect_recursive(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(play_click):
		node.pressed.connect(play_click)
	for child in node.get_children():
		_connect_recursive(child)


func apply_wood_buttons(root: Node) -> void:
	_apply_wood_recursive(root)


func _looks_like_icon_slot(btn: Button) -> bool:
	var sz: Vector2 = btn.custom_minimum_size
	return sz.x > 0.0 and sz.y > 0.0 and sz.y > sz.x * 0.6


func _apply_wood_recursive(node: Node) -> void:
	if node is Button and not _looks_like_icon_slot(node):
		ShopPanel._apply_wood_button_style(node)
	for child in node.get_children():
		_apply_wood_recursive(child)


func set_fullscreen(enabled: bool) -> void:
	is_fullscreen = enabled
	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_apply_resolution()
	_save_display_settings()


func set_resolution(index: int) -> void:
	resolution_index = clamp(index, 0, RESOLUTIONS.size() - 1)
	if not is_fullscreen:
		_apply_resolution()
	_save_display_settings()


signal player_names_changed
var show_player_names: bool = false


func set_show_player_names(enabled: bool) -> void:
	show_player_names = enabled
	_save_display_settings()
	player_names_changed.emit()


func set_show_fps(enabled: bool) -> void:
	show_fps = enabled
	_save_display_settings()


var auto_pick_cards: bool = false
var story_every_run: bool = false


func set_story_every_run(enabled: bool) -> void:
	story_every_run = enabled
	_save_display_settings()


func set_auto_pick_cards(enabled: bool) -> void:
	auto_pick_cards = enabled
	_save_display_settings()


# TUŞ İPUÇLARI (madde 1121, kullanıcı 2026-12-10): seviye panelindeki 1-2-3 / Space kulakları ve yetenek çubuğundaki Q-E-R-F
# etiketleri yeni oyuncuda AÇIK; ayarlardan kapatılır. Hepsi TEK ayar: ya hepsi görünür ya hiçbiri ("tek tek değil").
# Öğrenme: KEY_HINT_IDS'in HER BİRİ en az KEY_HINT_LEARN_USES kez kullanılınca ayar KOMPLE kendiliğinden kapanır.
# Oyuncu ayarı kendisi açarsa (key_hints_manual) bir daha kendiliğinden kapanmaz, sayılmaz. key_hints_save: testler
# kullanıcının ayar dosyasına yazmasın diye kapatır.
signal key_hints_changed
const KEY_HINT_LEARN_USES := 10
const KEY_HINT_IDS: Array[String] = ["pick1", "pick2", "pick3", "reroll", "skill", "skill2", "skill3", "skill4"]
var key_hints_enabled: bool = true
var key_hints_manual: bool = false
var key_hint_uses: Dictionary = {}
var key_hints_save: bool = true


## Ayarlar ekranından (oyuncunun kendi seçimi): açarsa kalıcı (kendiliğinden kapanmaz), kapatırsa kapalı.
func set_key_hints_enabled(on: bool) -> void:
	key_hints_enabled = on
	key_hints_manual = on
	key_hint_uses.clear()
	if key_hints_save:
		_save_display_settings()
	key_hints_changed.emit()


func key_hint_visible(_id: String = "") -> bool:
	return key_hints_enabled


func key_hints_learned() -> bool:
	for id: String in KEY_HINT_IDS:
		if int(key_hint_uses.get(id, 0)) < KEY_HINT_LEARN_USES:
			return false
	return true


func note_key_hint_use(id: String) -> void:
	if not key_hints_enabled or key_hints_manual or not KEY_HINT_IDS.has(id):
		return
	var n: int = int(key_hint_uses.get(id, 0))
	if n >= KEY_HINT_LEARN_USES:
		return
	key_hint_uses[id] = n + 1
	if n + 1 >= KEY_HINT_LEARN_USES and key_hints_learned():
		key_hints_enabled = false
		key_hints_changed.emit()
	if key_hints_save:
		_save_display_settings()


const DAMAGE_NUMBER_MODES: Array = ["Hepsi", "Yalnız Kritik", "Kapalı"]
var damage_numbers_mode: int = 0


func set_damage_numbers_mode(mode: int) -> void:
	damage_numbers_mode = clampi(mode, 0, DAMAGE_NUMBER_MODES.size() - 1)
	_save_display_settings()


func damage_number_allowed(is_crit: bool) -> bool:
	return damage_numbers_mode == 0 or (damage_numbers_mode == 1 and is_crit)


const ALLY_FX_MODES: Array = ["Tam", "Azaltılmış", "Minimal"]
var ally_fx_mode: int = 1


func set_ally_fx_mode(mode: int) -> void:
	ally_fx_mode = clampi(mode, 0, ALLY_FX_MODES.size() - 1)
	_save_display_settings()


var language: String = "tr"


func set_language(code: String) -> void:
	LocalizationScript.apply(code)
	language = LocalizationScript.current()
	_save_display_settings()


func set_camera_shake_percent(percent: float) -> void:
	camera_shake_percent = clampf(percent, 0.0, 100.0)
	_save_display_settings()


func set_ui_anim_enabled(enabled: bool) -> void:
	ui_anim_enabled = enabled
	_save_display_settings()


func set_ui_opacity_percent(percent: float) -> void:
	ui_opacity_percent = clampf(percent, UI_OPACITY_MIN_PERCENT, 100.0)
	_save_display_settings()
	if is_inside_tree():
		for n: Node in get_tree().get_nodes_in_group(UI_OPACITY_GROUP):
			_apply_ui_opacity(n)


func register_ui_opacity(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.add_to_group(UI_OPACITY_GROUP)
	_apply_ui_opacity(node)


func _apply_ui_opacity(node: Node) -> void:
	var ci := node as CanvasItem
	if ci == null:
		return
	var c: Color = ci.modulate
	c.a = ui_opacity_percent / 100.0
	ci.modulate = c


func set_gfx_preset(preset: int) -> void:
	if not GFX_PRESET_VALUES.has(preset):
		return
	var v: Array = GFX_PRESET_VALUES[preset]
	gfx_sun_clouds = bool(v[0])
	gfx_ground_detail = bool(v[1])
	gfx_render_scale = float(v[2])
	gfx_preset = preset
	_save_display_settings()
	graphics_changed.emit()


func set_gfx_option(key: String, value: Variant) -> void:
	match key:
		"sun_clouds": gfx_sun_clouds = bool(value)
		"ground_detail": gfx_ground_detail = bool(value)
		"wind_fx": gfx_wind_fx = bool(value)
		"render_scale": gfx_render_scale = _nearest_render_scale(float(value))
		_: return
	gfx_preset = _matching_preset()
	_save_display_settings()
	graphics_changed.emit()


func set_fps_limit(limit: int) -> void:
	fps_limit = limit if FPS_LIMITS.has(limit) else _default_fps_limit()
	_apply_fps_limit()
	_save_display_settings()


func _matching_preset() -> int:
	for p: int in GFX_PRESET_VALUES:
		var v: Array = GFX_PRESET_VALUES[p]
		if bool(v[0]) == gfx_sun_clouds and bool(v[1]) == gfx_ground_detail and is_equal_approx(float(v[2]), gfx_render_scale):
			return p
	return GfxPreset.CUSTOM


func _nearest_render_scale(v: float) -> float:
	var best: float = RENDER_SCALES[0]
	for r: float in RENDER_SCALES:
		if absf(r - v) < absf(best - v):
			best = r
	return best


func _default_fps_limit() -> int:
	return 60 if (OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")) else 0


func _apply_fps_limit() -> void:
	Engine.max_fps = fps_limit


func get_resolution_labels() -> Array[String]:
	var labels: Array[String] = []
	for r in RESOLUTIONS:
		labels.append("%dx%d" % [r.x, r.y])
	return labels


func _apply_resolution() -> void:
	var size: Vector2i = RESOLUTIONS[resolution_index]
	DisplayServer.window_set_size(size)
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	DisplayServer.window_set_position((screen_size - size) / 2)


func _save_display_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("display", "is_fullscreen", is_fullscreen)
	config.set_value("display", "resolution_index", resolution_index)
	config.set_value("display", "show_fps", show_fps)
	config.set_value("display", "show_player_names", show_player_names)
	config.set_value("display", "ui_opacity_percent", ui_opacity_percent)
	config.set_value("display", "camera_shake_percent", camera_shake_percent)
	config.set_value("display", "ui_anim_enabled", ui_anim_enabled)
	config.set_value("display", "gfx_sun_clouds", gfx_sun_clouds)
	config.set_value("display", "gfx_ground_detail", gfx_ground_detail)
	config.set_value("display", "gfx_wind_fx", gfx_wind_fx)
	config.set_value("display", "gfx_render_scale", gfx_render_scale)
	config.set_value("display", "fps_limit", fps_limit)
	config.set_value("display", "touch_joystick_fixed", touch_joystick_fixed)
	config.set_value("display", "touch_button_scale_percent", touch_button_scale_percent)
	config.set_value("display", "touch_vibration", touch_vibration)
	config.set_value("display", "auto_pick_cards", auto_pick_cards)
	config.set_value("display", "story_every_run", story_every_run)
	config.set_value("display", "key_hints_enabled", key_hints_enabled)
	config.set_value("display", "key_hint_uses", key_hint_uses)
	config.set_value("display", "key_hints_manual", key_hints_manual)
	config.set_value("display", "damage_numbers_mode", damage_numbers_mode)
	config.set_value("display", "ally_fx_mode", ally_fx_mode)
	config.set_value("display", "language", language)
	config.save(DISPLAY_SETTINGS_PATH)


func _load_display_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(DISPLAY_SETTINGS_PATH) == OK:
		is_fullscreen = bool(config.get_value("display", "is_fullscreen", true))
		resolution_index = clamp(int(config.get_value("display", "resolution_index", DEFAULT_RESOLUTION_INDEX)), 0, RESOLUTIONS.size() - 1)
		show_fps = bool(config.get_value("display", "show_fps", false))
		show_player_names = bool(config.get_value("display", "show_player_names", false))
		ui_opacity_percent = clampf(float(config.get_value("display", "ui_opacity_percent", 100.0)), UI_OPACITY_MIN_PERCENT, 100.0)
		camera_shake_percent = clampf(float(config.get_value("display", "camera_shake_percent", 100.0)), 0.0, 100.0)
		ui_anim_enabled = bool(config.get_value("display", "ui_anim_enabled", true))
		gfx_sun_clouds = bool(config.get_value("display", "gfx_sun_clouds", true))
		gfx_ground_detail = bool(config.get_value("display", "gfx_ground_detail", true))
		gfx_wind_fx = bool(config.get_value("display", "gfx_wind_fx", true))
		gfx_render_scale = _nearest_render_scale(float(config.get_value("display", "gfx_render_scale", 1.0)))
		fps_limit = int(config.get_value("display", "fps_limit", _default_fps_limit()))
		touch_joystick_fixed = bool(config.get_value("display", "touch_joystick_fixed", false))
		touch_button_scale_percent = clampf(float(config.get_value("display", "touch_button_scale_percent", 100.0)), TOUCH_BUTTON_SCALE_MIN, TOUCH_BUTTON_SCALE_MAX)
		touch_vibration = bool(config.get_value("display", "touch_vibration", true))
		auto_pick_cards = bool(config.get_value("display", "auto_pick_cards", false))
		story_every_run = bool(config.get_value("display", "story_every_run", false))
		key_hints_enabled = bool(config.get_value("display", "key_hints_enabled", true))
		key_hints_manual = bool(config.get_value("display", "key_hints_manual", false))
		var uses: Variant = config.get_value("display", "key_hint_uses", {})
		key_hint_uses = (uses as Dictionary).duplicate() if uses is Dictionary else {}
		damage_numbers_mode = clampi(int(config.get_value("display", "damage_numbers_mode", 0)), 0, DAMAGE_NUMBER_MODES.size() - 1)
		ally_fx_mode = clampi(int(config.get_value("display", "ally_fx_mode", 1)), 0, ALLY_FX_MODES.size() - 1)
		language = str(config.get_value("display", "language", LocalizationScript.os_default()))
	else:
		fps_limit = _default_fps_limit()
		language = LocalizationScript.os_default()
	var dev_lang: String = OS.get_environment("DIL")
	LocalizationScript.apply(dev_lang if dev_lang != "" else language)
	if dev_lang == "":
		language = LocalizationScript.current()
	if not FPS_LIMITS.has(fps_limit):
		fps_limit = _default_fps_limit()
	gfx_preset = _matching_preset()
	_apply_fps_limit()
	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_apply_resolution()
