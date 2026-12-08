extends Node2D


const AudioBuses := preload("res://scripts/audio_buses.gd")
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const DomeSoundRouter := preload("res://scripts/dome_sound_router.gd")

var radius: float = 126.0
var elliptic: bool = false
var _registered: bool = false

static var _domes_with_player_inside: Dictionary = {}


func _process(_delta: float) -> void:
	var local_player := get_tree().get_first_node_in_group("player") as Node2D
	var inside: bool = local_player != null and is_instance_valid(local_player) and local_player.get("is_dead") != true 		and (PaladinDome.contains(global_position, radius, local_player.global_position) if elliptic 			else local_player.global_position.distance_to(global_position) <= radius)
	if inside:
		if not _registered:
			_registered = true
			_domes_with_player_inside[get_instance_id()] = true
			AudioBuses.set_ambient_muffled(true)
		DomeSoundRouter.set_dome(get_tree(), get_instance_id(), global_position, radius, elliptic)
	elif _registered:
		_unregister()


func _exit_tree() -> void:
	_unregister()


func _unregister() -> void:
	if not _registered:
		return
	_registered = false
	DomeSoundRouter.clear_dome(get_instance_id())
	if _domes_with_player_inside.erase(get_instance_id()) and _domes_with_player_inside.is_empty():
		AudioBuses.set_ambient_muffled(false)
