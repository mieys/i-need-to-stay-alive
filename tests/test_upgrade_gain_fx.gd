extends Node


const FxScene := preload("res://scenes/fx_upgrade_gain.tscn")
const FxScript := preload("res://scripts/fx_upgrade_gain.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")


func _host() -> Node2D:
	var host: Node2D = Node2D.new()
	var body := AnimatedSprite2D.new()
	body.name = "AnimatedSprite2D"
	body.sprite_frames = load("res://assets/characters/elara_frames.tres")
	host.add_child(body)
	add_child(host)
	return host


func test_tier_colors_follow_card_tiers() -> void:
	assert(HudTheme.LEVEL_TIER_GLOW.size() == HudTheme.LEVEL_TIER_EDGE.size())
	assert(FxScript.tier_color(0) == HudTheme.LEVEL_GAIN_GOLD)
	for t in range(1, 5):
		assert(FxScript.tier_color(t) == HudTheme.LEVEL_TIER_GLOW[t - 1])


func test_second_pick_replaces_first_and_fx_frees_itself() -> void:
	var host: Node2D = _host()
	var a: Node = FxScene.instantiate()
	a.set("tier", 2)
	host.add_child(a)
	var b: Node = FxScene.instantiate()
	b.set("tier", 4)
	host.add_child(b)
	assert(a.is_queued_for_deletion())
	assert(not b.is_queued_for_deletion())
	for i in 30:
		b.call("_process", 0.03)
	assert(not b.is_queued_for_deletion())
	for i in 15:
		b.call("_process", 0.03)
	assert(b.is_queued_for_deletion())
	host.free()


func test_sound_is_one_per_host_and_outlives_the_fx() -> void:
	var host: Node2D = _host()
	var a: Node = FxScene.instantiate()
	host.add_child(a)
	var p: AudioStreamPlayer2D = host.get_meta(FxScript.SOUND_META)
	assert(p.get_parent() == host)
	assert(p.stream == FxScript.SOUND)
	assert(p.volume_db == FxScript.SOUND_DB)
	var b: Node = FxScene.instantiate()
	host.add_child(b)
	assert(host.get_meta(FxScript.SOUND_META) == p)
	b.free()
	assert(is_instance_valid(p))
	host.free()


func test_remote_players_accept_the_scene() -> void:
	assert(NetworkManager.call("_vfx_scene_ok", FxScene.resource_path))
	var remote: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	assert(remote.get_node_or_null("AnimatedSprite2D") is AnimatedSprite2D)
	remote.free()
