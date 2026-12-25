extends Control


const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const LobbyUI := preload("res://scripts/menu_lobby_ui.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const RandomCharacter := preload("res://scripts/random_character.gd")
const Loc := preload("res://scripts/localization.gd")
const DesktopScript: GDScript = preload("res://scripts/lobby_select_desktop.gd")
const HearthBg := preload("res://scripts/menu_hearth_bg.gd")
const WorldMapScript: GDScript = preload("res://scripts/world_map_screen.gd")
const SoulPathScript: GDScript = preload("res://scripts/ruh_yolu_screen.gd")
const MetaUpgradesScript: GDScript = preload("res://scripts/meta_upgrades.gd")


var _desk: Control = null


var selected_char_id: int = 1
var _viewing_locked: bool = false

var _leaving: bool = false


func _ready() -> void:
	theme = MenuKit.theme()
	HearthBg.add_to(self, 0.0 if MobileUIScript.enabled else HearthBg.DIM_DESKTOP)
	if LobbyUI.leave_if_disconnected(self):
		_leaving = true
		return
	_build_desktop()

	NetworkManager.lobby_updated.connect(_update_lobby_ui)
	NetworkManager.lobby_phase_changed.connect(_on_phase_changed)
	NetworkManager.connection_status_changed.connect(_on_status_changed)
	NetworkManager.soul_path_changed.connect(_on_soul_path_changed)
	NetworkManager.soul_path_finished.connect(_on_soul_path_finished)
	NetworkManager.world_map_changed.connect(_on_world_map_changed)
	NetworkManager.world_map_votes_changed.connect(_on_world_map_votes_changed)
	NetworkManager.world_map_vote_resolved.connect(_on_world_map_vote_resolved)
	NetworkManager.world_map_vote_finished.connect(_on_world_map_vote_finished)
	NetworkManager.character_refused.connect(_on_character_refused)
	if NetworkManager.world_map_open and not NetworkManager.is_host:
		_open_world_map.call_deferred(true, NetworkManager.world_map_pick)
	elif NetworkManager.soul_path_open and not NetworkManager.is_host:
		_open_soul_path.call_deferred(true)

	selected_char_id = NetworkManager.local_char_id if Characters.DEFS.has(NetworkManager.local_char_id) \
			and MetaProgressScript.is_unlocked(MetaProgressScript.CHAR, NetworkManager.local_char_id) else 1
	if NetworkManager.local_char_id < 0:
		selected_char_id = RandomCharacter.ID
	selected_char_id = _open_choice(selected_char_id)
	_on_character_pressed(selected_char_id)
	_update_lobby_ui()
	if NetworkManager.restart_returned_to_lobby:
		NetworkManager.restart_returned_to_lobby = false
		_set_status("Yeniden başlatma onaylandı: karakterini yeniden seç ve hazır ol, host oyunu başlatsın.")

	UISound.connect_all_buttons(self)


func _process(_delta: float) -> void:
	if not _leaving and LobbyUI.leave_if_disconnected(self):
		_leaving = true


func _build_desktop() -> void:
	_desk = DesktopScript.new()
	add_child(_desk)
	_desk.call("build")
	_desk.connect("character_picked", _on_character_pressed)
	_desk.connect("start_pressed", _on_start_game_pressed)
	_desk.connect("ready_pressed", _on_ready_pressed)
	_desk.connect("leave_pressed", _on_close_room_pressed)


func _my_peer() -> int:
	return multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0


func _open_choice(wanted: int) -> int:
	if not NetworkManager.char_blocked_for(_my_peer(), wanted):
		return wanted
	for id in Characters.display_ids():
		if MetaProgressScript.is_unlocked(MetaProgressScript.CHAR, int(id)) and not NetworkManager.char_blocked_for(_my_peer(), int(id)):
			return int(id)
	return RandomCharacter.ID


func _on_character_refused() -> void:
	var id: int = NetworkManager.local_char_id
	selected_char_id = id if id > 0 else RandomCharacter.ID
	_viewing_locked = false
	if _desk:
		_desk.call("show_character", selected_char_id, false)
	_set_status("Bu karakteri başka biri seçti.")
	_update_lobby_ui()


func _on_character_pressed(char_id: int) -> void:
	if NetworkManager.char_blocked_for(_my_peer(), char_id):
		var holder: int = NetworkManager.char_holder(char_id)
		if holder > 0:
			_set_status(Loc.t("%s bu karakteri seçti.") % str(NetworkManager.lobby_players[holder].get("name", "Oyuncu")))
		else:
			_set_status("Bu karakteri başka biri seçti.")
		return
	selected_char_id = char_id
	var rnd: bool = RandomCharacter.is_random(char_id)
	_viewing_locked = not rnd and not MetaProgressScript.is_unlocked(MetaProgressScript.CHAR, char_id)
	if _desk:
		_desk.call("show_character", char_id, _viewing_locked)
	if not _viewing_locked:
		NetworkManager.update_local_character(RandomCharacter.net_token() if rnd else char_id)
	_update_lobby_ui()


func _local_ready() -> bool:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return bool(NetworkManager.lobby_players.get(my_id, {}).get("is_ready", false))


var _world_map: Control = null
var _soul_path: CanvasLayer = null


func _on_start_game_pressed() -> void:
	if not NetworkManager.is_host or not NetworkManager.all_players_ready() or _world_map != null or _soul_path != null:
		return
	var forced: String = preload("res://scripts/map_profiles.gd").forced_map()
	if forced != "":
		_on_world_map_chosen(forced)
		return
	if MetaUpgradesScript.path_active() and NetworkManager.world_map_vote_needed():
		_open_soul_path(true)
		NetworkManager.host_begin_soul_path()
		return
	if NetworkManager.local_char_id > 0 and _soul_path_needed(NetworkManager.local_char_id):
		_open_soul_path(false)
		return
	_begin_world_map()


func _soul_path_needed(char_id: int) -> bool:
	return char_id > 0 and bool(MetaUpgradesScript.path_check_needed())


func _open_soul_path(vote: bool) -> void:
	if _soul_path != null:
		return
	_soul_path = SoulPathScript.new()
	_soul_path.set("check", true)
	_soul_path.set("timed", vote)
	_soul_path.set("char_id", NetworkManager.local_char_id)
	_soul_path.set("can_cancel", NetworkManager.is_host)
	_soul_path.connect("confirmed", _on_soul_path_finished)
	_soul_path.connect("cancelled", _close_soul_path)
	add_child(_soul_path)


func _close_soul_path() -> void:
	if _soul_path == null:
		return
	_soul_path.queue_free()
	_soul_path = null
	NetworkManager.host_close_soul_path()


func _on_soul_path_changed(open: bool) -> void:
	if NetworkManager.is_host:
		return
	if open:
		_open_soul_path(true)
	else:
		_close_soul_path()


func _on_soul_path_finished() -> void:
	if not NetworkManager.is_host or _soul_path == null:
		return
	_close_soul_path()
	if not NetworkManager.all_players_ready():
		_set_status("Herkes hazır değil: harita seçimi kapandı.")
		return
	_begin_world_map()


func _begin_world_map() -> void:
	var vote: bool = NetworkManager.world_map_vote_needed()
	_open_world_map(vote, GameManager.selected_map)
	if vote:
		NetworkManager.host_begin_world_map_vote(GameManager.selected_map)


func _open_world_map(vote: bool, map_id: String) -> void:
	if _world_map != null:
		return
	_world_map = WorldMapScript.new()
	_world_map.set("voting", vote)
	_world_map.set("initial_map", map_id)
	if vote:
		_world_map.set("can_cancel", NetworkManager.is_host)
		_world_map.connect("voted", NetworkManager.cast_world_map_vote)
	_world_map.connect("chosen", _on_world_map_chosen)
	_world_map.connect("cancelled", _close_world_map.bind(true))
	add_child(_world_map)
	UISound.connect_all_buttons(_world_map)
	if vote:
		_on_world_map_votes_changed()
		if NetworkManager.world_map_vote_winner != "":
			_world_map.call("show_winner", NetworkManager.world_map_vote_winner, NetworkManager.world_map_vote_tie)


func _on_world_map_votes_changed() -> void:
	if _world_map == null or not bool(_world_map.get("voting")):
		return
	var me: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	_world_map.call("set_votes", NetworkManager.world_map_votes, me, NetworkManager.lobby_players.size())


func _on_world_map_vote_resolved(map_id: String, tie: bool) -> void:
	if _world_map == null or not bool(_world_map.get("voting")):
		return
	_on_world_map_votes_changed()
	_world_map.call("show_winner", map_id, tie)


func _on_world_map_vote_finished(map_id: String) -> void:
	if _world_map == null:
		return
	_on_world_map_chosen(map_id)


func _close_world_map(broadcast: bool = false) -> void:
	if _world_map == null:
		return
	_world_map.queue_free()
	_world_map = null
	if broadcast:
		NetworkManager.broadcast_world_map(false)


func _on_world_map_chosen(map_id: String) -> void:
	if not NetworkManager.is_host:
		return
	if not NetworkManager.all_players_ready():
		_close_world_map(true)
		_set_status("Herkes hazır değil: harita seçimi kapandı.")
		return
	GameManager.selected_map = map_id
	NetworkManager.start_multiplayer_game()


func _on_world_map_changed(open: bool, map_id: String) -> void:
	if NetworkManager.is_host:
		return
	if not open:
		_close_world_map()
	elif _world_map == null:
		_open_world_map(true, map_id)


func _on_ready_pressed() -> void:
	NetworkManager.set_local_ready(not _local_ready())


func _on_close_room_pressed() -> void:
	_leaving = true
	if NetworkManager.is_host:
		NetworkManager.close_room()
	else:
		NetworkManager.disconnect_from_room(false)
	NetworkManager.last_status_message = ""
	GameManager.change_scene_file("res://scenes/room_browser.tscn")


func _on_phase_changed(phase: String) -> void:
	if phase == NetworkManager.PHASE_ROOM and is_inside_tree():
		GameManager.change_scene_file.call_deferred("res://scenes/room_lobby.tscn")


func _on_status_changed(status_text: String) -> void:
	_set_status(status_text)


func _set_status(text: String) -> void:
	if _desk:
		_desk.call("set_status", text)


func _update_lobby_ui() -> void:
	if _desk:
		_desk.call("refresh")
