extends Control


const LastLoadoutScript := preload("res://scripts/last_loadout.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const RandomCharacter := preload("res://scripts/random_character.gd")
const DesktopScript: GDScript = preload("res://scripts/lobby_select_desktop.gd")
const HearthBg := preload("res://scripts/menu_hearth_bg.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")

var selected_char: int = -1
var _desk: Control = null


func _ready() -> void:
	theme = MenuKit.theme()
	var mobile: bool = MobileUIScript.enabled
	HearthBg.add_to(self, 0.0 if mobile else HearthBg.DIM_DESKTOP)
	_desk = DesktopScript.new()
	_desk.set("solo", true)
	add_child(_desk)
	_desk.call("build")
	_desk.connect("character_picked", _on_character_pressed)
	_desk.connect("start_pressed", _on_start_pressed)
	_desk.connect("leave_pressed", _on_back_pressed)
	var first: int = _first_character()
	_on_character_pressed(first)
	UISound.connect_all_buttons(self)
	_desk.call("focus_character", first)


func _first_character() -> int:
	var prev: int = GameManager.selected_char_id
	return prev if Characters.DEFS.has(prev) and MetaProgressScript.is_unlocked(MetaProgressScript.CHAR, prev) else 1


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _on_character_pressed(char_id: int) -> void:
	selected_char = char_id
	var locked: bool = not RandomCharacter.is_random(char_id) and not MetaProgressScript.is_unlocked(MetaProgressScript.CHAR, char_id)
	if _desk:
		_desk.call("show_character", char_id, locked)


func _on_back_pressed() -> void:
	GameManager.change_scene_file("res://scenes/main_menu.tscn")


func _on_start_pressed() -> void:
	var rnd: bool = selected_char == RandomCharacter.ID
	if selected_char == -1 or (not rnd and not MetaProgressScript.is_unlocked(MetaProgressScript.CHAR, selected_char)):
		return
	if _world_map != null or _soul_path != null:
		return
	if not rnd and MapProfilesScript.forced_map() == "" and MetaUpgradesScript.path_check_needed():
		_open_soul_path()
		return
	_begin_world_map()


func _open_soul_path() -> void:
	_soul_path = SoulPathScript.new()
	_soul_path.set("check", true)
	_soul_path.set("char_id", selected_char)
	_soul_path.connect("confirmed", func() -> void:
		_close_soul_path()
		_begin_world_map())
	_soul_path.connect("cancelled", _close_soul_path)
	add_child(_soul_path)


func _close_soul_path() -> void:
	if _soul_path != null:
		remove_child(_soul_path)
		_soul_path.queue_free()
	_soul_path = null


func _begin_world_map() -> void:
	if selected_char != RandomCharacter.ID:
		_commit_character(selected_char)
	var forced: String = MapProfilesScript.forced_map()
	if forced != "":
		_on_world_map_chosen(forced)
		return
	_world_map = WorldMapScript.new()
	_world_map.set("initial_map", GameManager.selected_map)
	_world_map.connect("chosen", _on_world_map_chosen)
	_world_map.connect("cancelled", func() -> void:
		_world_map.queue_free()
		_world_map = null)
	add_child(_world_map)
	UISound.connect_all_buttons(_world_map)


const WorldMapScript: GDScript = preload("res://scripts/world_map_screen.gd")
const MapProfilesScript: GDScript = preload("res://scripts/map_profiles.gd")
const SoulPathScript: GDScript = preload("res://scripts/ruh_yolu_screen.gd")
const MetaUpgradesScript: GDScript = preload("res://scripts/meta_upgrades.gd")
var _world_map: Control = null
var _soul_path: CanvasLayer = null


func _commit_character(char_id: int) -> void:
	GameManager.set_run_character(char_id)
	LastLoadoutScript.save()


func _on_world_map_chosen(map_id: String) -> void:
	if selected_char == RandomCharacter.ID:
		_commit_character(RandomCharacter.pick())
	GameManager.selected_map = map_id
	GameManager.change_scene_file("res://scenes/loading_screen.tscn")
