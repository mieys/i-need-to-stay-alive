extends SceneTree
## Hikaye betiklerinin derlendiğini hızlıca denetler.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	for p: String in ["story/story_actor", "story/story_ship", "story/story_sea", "story/story_birds", "story/story_season", "story/story_director", "story/story_dort_kose", "house_intro", "house_interior", "meta_progress", "ui_sound", "settings_screen", "player", "main", "game_manager"]:
		var s: GDScript = load("res://scripts/%s.gd" % p)
		print(p, " ", s != null and s.can_instantiate())
	quit(0)
