extends Node2D
const Loc := preload("res://scripts/localization.gd")

const LevelUpScreenScene = preload("res://scenes/level_up_screen.tscn")
const SkillEvolutionsScript := preload("res://scripts/skill_evolutions.gd")
const DungeonDefsScript := preload("res://scripts/dungeon/dungeon_defs.gd")
const KisSogukScript := preload("res://scripts/kis_soguk.gd")
const HitchLogScript := preload("res://scripts/hitch_log.gd")
const MissionCompleteWindowScript := preload("res://scripts/mission_complete_window.gd")
const GameNoticeScript := preload("res://scripts/game_notice.gd")
const WaitOverlayScript := preload("res://scripts/wait_overlay.gd")
const ReconnectOverlayScript := preload("res://scripts/reconnect_overlay.gd")
const UiHideScript := preload("res://scripts/ui_hide.gd")
const EVO_CHOICE_PREFIX := SkillEvolutionsScript.CHOICE_PREFIX
const PauseMenuScene = preload("res://scenes/pause_menu.tscn")
const SurrenderVotePanelScript := preload("res://scripts/surrender_vote_panel.gd")
const RemotePlayerScene = preload("res://scenes/remote_player.tscn")
const ChestMenuScene = preload("res://scenes/chest_menu.tscn")
const EnchantScreenScript = preload("res://scripts/enchant_screen.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")

const MerchantArrowScript := preload("res://scripts/merchant_arrow.gd")
var _merchant_arrow: Control = null
const WorldEventBannerScript := preload("res://scripts/world_event_banner.gd")
var _world_event_banner: Control = null
var _world_event_kind_by_id: Dictionary = {}
var _world_event_label_by_id: Dictionary = {}
var _world_event_visuals: Dictionary = {}
const MissionTreeScript := preload("res://scripts/mission_tree.gd")
const MissionCollectItemScript := preload("res://scripts/mission_collect_item.gd")
const MissionPlayerCopyScript := preload("res://scripts/mission_player_copy.gd")
const MissionZoneScript := preload("res://scripts/mission_zone.gd")
const MissionNestScript := preload("res://scripts/mission_nest.gd")
const MissionRitualCrystalScript := preload("res://scripts/mission_ritual_crystal.gd")
const MissionTreasureRunnerScript := preload("res://scripts/mission_treasure_runner.gd")
const MissionRitualAltarScript := preload("res://scripts/mission_ritual_altar.gd")
const MissionLightScript := preload("res://scripts/mission_light.gd")
const MISSION_TARGET_SCRIPTS := {"close_nests": MissionNestScript, "break_ritual": MissionRitualCrystalScript, "treasure_runner": MissionTreasureRunnerScript}
const MISSION_FOLLOW_INTERVAL := 0.2
var _mission_follow_acc: float = 0.0
const MISSION_TOAST_SECONDS := 9.0
const NO_SINGLE_LOCATION_KINDS := ["kill_your_copy", "collect"]
const MISSION_DESCRIPTIONS := {
	"capture_point": "Bayrağın çevresindeki dairede durarak bayrağı direğin tepesine kadar kaldır.",
	"secure_area": "İşaretli alanın içinde süre bitmeden yeterince yaratık öldür.",
	"collect": "Haritanın dört bir yanına saçılmış kristallerden yeterince topla (minimapte işaretli).",
	"defend_tree": "Ağacı yaratıklardan koru - büyümesini tamamlayana kadar yok olmasın.",
	"kill_your_copy": "Haritada bir yerde beliren mor tonlu kopyanı bul ve öldür.",
	"close_nests": "Yaratık yuvalarını yık. Yakınındayken yuvalardan yaratık çıkar.",
	"break_ritual": "Heykelin çevresindeki kristalleri kır. Ritüel tamamlanırsa elit bir yaratık çağrılır.",
	"treasure_runner": "Altın slime kaçıyor! Vurdukça altın saçar, süre bitmeden yakala.",
	"wandering_light": "Ruh fenerinin ışığında kal. İçinde biri varken ilerler, karanlıkta kalan hasar alır.",
}
const MISSION_FAIL_TEXTS := {
	"defend_tree": ["%s BAŞARISIZ", "Ağaç yok edildi."],
	"break_ritual": ["%s BAŞARISIZ", "Ritüel tamamlandı, elit bir yaratık çağrıldı!"],
	"treasure_runner": ["%s kaçtı", "Hazine kaçtı. Saçtığı altınlar yerde."],
}

const VisionFogScript := preload("res://scripts/vision_fog.gd")
const StealthVisionScript := preload("res://scripts/stealth_vision.gd")
const PembeTintScript := preload("res://scripts/pembe_screen_tint.gd")
const LowHpScreenScript := preload("res://scripts/low_hp_screen.gd")
const AtmosphereScript := preload("res://scripts/atmosphere.gd")
const GrassSwayScript := preload("res://scripts/grass_sway.gd")
const TreeSwayScript := preload("res://scripts/tree_sway.gd")
const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")
const ForestCanopyScript := preload("res://scripts/forest_canopy.gd")
const CreatureDepthScript := preload("res://scripts/creature_depth.gd")
const HideBrushManagerScript := preload("res://scripts/hide_brush_manager.gd")
const MineWorldScript := preload("res://scripts/mine_world.gd")
const GuardCampsScript := preload("res://scripts/guard_camps.gd")
const GameModeScript := preload("res://scripts/pvp/game_mode.gd")
const TeamBasesScript := preload("res://scripts/pvp/team_bases.gd")
const PvpRulesScript := preload("res://scripts/pvp/pvp_rules.gd")
const PvpNetScript := preload("res://scripts/pvp/pvp_net.gd")
const TeamsScript := preload("res://scripts/pvp/teams.gd")
const PvpTargetsScript := preload("res://scripts/pvp/pvp_targets.gd")
const MapShadowsScript := preload("res://scripts/map_shadows.gd")
const ShopsFlag := preload("res://scripts/shops_flag.gd")
const GroundTexelPassScript := preload("res://scripts/ground_texel_pass.gd")
const MapColorGradeScript := preload("res://scripts/map_color_grade.gd")
const WaterFxScript := preload("res://scripts/water_fx.gd")
const FxWarmupScript := preload("res://scripts/fx_warmup.gd")
const WorldRenderScaleScript := preload("res://scripts/world_render_scale.gd")
const MobileUI := preload("res://scripts/mobile_ui.gd")
const SunCloudsScript := preload("res://scripts/sun_clouds.gd")
const RiverAmbienceScript := preload("res://scripts/river_ambience.gd")

const CloudShadowMaterial := preload("res://shaders/cloud_shadows_material.tres")

const MAP_ROOT_PATH := "Harita"
const MapProfilesScript: GDScript = preload("res://scripts/map_profiles.gd")
const CameraMapLimitsScript: GDScript = preload("res://scripts/camera_map_limits.gd")
const DownedSpectateScript: GDScript = preload("res://scripts/downed_spectate.gd")

const MAP_QUADRANT_SIZE := 512


@onready var player = $Player
@onready var hud = $HUD

var pause_menu_instance: Node = null
var _sync_timer: float = 0.0
var _vampir_bats_last_sent_nonempty: bool = false
const SYNC_INTERVAL := 0.05
var _remote_players: Dictionary = {}

var _death_overlay_layer: CanvasLayer = null
var _end_screen_orphaned: bool = false
var _leaving_to_menu: bool = false
var _game_over_sfx_played: bool = false
var _death_overlay_label: Label = null
var _match_stats_by_peer: Dictionary = {}
var _match_detail_by_peer: Dictionary = {}

const RunRecordsScript: GDScript = preload("res://scripts/run_records.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const RunSummaryUIScript: GDScript = preload("res://scripts/run_summary_ui.gd")
const VictoryOverlayScript: GDScript = preload("res://scripts/victory_overlay.gd")
const AchievementsScript: GDScript = preload("res://scripts/achievements.gd")
const ContractsScript: GDScript = preload("res://scripts/contracts.gd")
const MenuQuestsScript: GDScript = preload("res://scripts/menu_quests.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const KeyIconScript := preload("res://scripts/key_icon.gd")
const EndlessMathScript: GDScript = preload("res://scripts/endless_math.gd")
const BossBarTopScript: GDScript = preload("res://scripts/boss_bar_top.gd")
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")
const TierDisplayScript: GDScript = preload("res://scripts/tier_display.gd")
const CastleWavesScript := preload("res://scripts/castle_waves.gd")
const BossBarArtScript := preload("res://scripts/boss_bar_art.gd")
const GameOverBoardScript := preload("res://scripts/game_over_board.gd")
const MatchReportScript := preload("res://scripts/match_report.gd")
const PhoneGameOverScript := preload("res://scripts/phone_game_over.gd")
const ShopDarkKitScript := preload("res://scripts/shop_dark_kit.gd")
const WoodFontScript := preload("res://scripts/wood_font.gd")
const DEATH_WINDOW_TOP := 72.0
var _boss_bar_top: Control = null
var _victory_overlay: CanvasLayer = null
var _endless_label: Label = null
var _castle_wave_timer: Timer = null
var _run_results: Dictionary = {"records": [], "achievements": []}
var _run_end_recorded: bool = false

var _spectate_active: bool = false
var _spectate_camera: Camera2D = null
var _spectate_target: Node = null
var _spectate_index: int = -1
const SPECTATE_CAMERA_FOLLOW_SPEED := 900.0

var _last_sent_extra_state: Dictionary = {}
var _extra_state_tick: int = 0
const StateDeltaScript := preload("res://scripts/net/state_delta.gd")
const STATE_KEYFRAME_MSEC := 5000
const STATE_DMG_INTERVAL_MSEC := 1000
const STATE_CHANNEL := 3
var _last_sent_state_flat: Dictionary = {}
var _state_full_sent: Dictionary = {}
var _state_peer_ref: int = 0
var _state_next_keyframe_msec: int = 0
var _state_dmg_next_msec: int = 0
var _state_dmg_snap: Array = [0.0, 0.0]
var net_state_msgs: int = 0
var net_state_bytes: int = 0
var net_state_full_msgs: int = 0
var _remote_state_cache: Dictionary = {}
var showcase: bool = false


func _enter_tree() -> void:
	if MapProfilesScript.is_test_map():
		GameManager.enter_test_map()
	MapProfilesScript.install(self)
	ShopsFlag.strip_shops(self)


func _ready() -> void:
	if not showcase:
		HitchLogScript.mark("main_ready_basladi")
	FxWarmupScript.run(self)
	LimboScript.reset()
	GameManager.early_damage_softening = true
	GameManager.fast_early_tiers = false
	child_entered_tree.connect(LimboScript.on_child_added)
	player.health_changed.connect(hud.update_health)
	GameManager.team_xp_changed.connect(hud.update_xp)
	GameManager.team_xp_changed.connect(_on_team_xp_changed_for_level_up_delay)
	if not showcase: GameManager.team_leveled_up.connect(_on_team_leveled_up)
	player.stats_changed.connect(_update_stats_display)
	player.died.connect(_on_player_died)
	if player.has_signal("rose_from_permadeath"):
		player.rose_from_permadeath.connect(_on_player_rose_from_permadeath)
	if not showcase: NetworkManager.server_disconnected.connect(_on_multiplayer_server_disconnected)
	if not showcase and NetworkManager.is_multiplayer_active:
		ReconnectOverlayScript.open(self)
	if not showcase: NetworkManager.level_up_busy_state_changed.connect(_on_level_up_busy_state_changed)
	if not showcase: NetworkManager.merchant_spawned.connect(_on_merchant_spawned)
	if not showcase: NetworkManager.merchant_departed.connect(_on_merchant_departed)
	_merchant_arrow = Control.new()
	_merchant_arrow.name = "MerchantArrow"
	_merchant_arrow.set_script(MerchantArrowScript)
	var merchant_arrow_layer := CanvasLayer.new()
	merchant_arrow_layer.name = "MerchantArrowLayer"
	merchant_arrow_layer.layer = 40
	UiHideScript.mark_layer(merchant_arrow_layer)
	add_child(merchant_arrow_layer)
	merchant_arrow_layer.add_child(_merchant_arrow)
	if not showcase: NetworkManager.creature_tier_reached.connect(_on_creature_tier_reached)
	if not showcase: NetworkManager.castle_wave_changed.connect(_on_castle_wave_changed)
	if not showcase: NetworkManager.team_boon_granted.connect(_on_team_boon_granted)
	if not showcase: NetworkManager.victory_reached.connect(_on_victory_reached)
	if not showcase: GameManager.run_about_to_reset.connect(_record_run_end_once)
	var meta_timer := Timer.new()
	meta_timer.name = "MetaBankTimer"
	meta_timer.wait_time = 60.0
	meta_timer.autostart = true
	meta_timer.timeout.connect(_on_meta_bank_tick)
	if showcase:
		meta_timer.free()
	else:
		add_child(meta_timer)
	if not showcase:
		NetworkManager.announce_meta_revive_bonus()
	if not showcase:
		if not GameManager.run_record_suppressed:
			MatchReportScript.clear()
			BalanceLogScript.reset()
		GameManager.run_record_suppressed = false
		var record_skip: String = _record_skip_reason()
		_record_log("koşu başladı: kayıt %s" % ("AÇIK" if record_skip == "" else "KAPALI - " + record_skip))
	if not showcase: NetworkManager.endless_started.connect(_on_endless_started)
	if not showcase: NetworkManager.endless_layer_reached.connect(_on_endless_layer_reached)
	if not NetworkManager.net_active(self):
		GameManager.run_clock_origin = GameManager.game_time
	if not showcase: NetworkManager.world_event_started.connect(_on_world_event_started)
	if not showcase: NetworkManager.world_event_progress.connect(_on_world_event_progress)
	if not showcase: NetworkManager.world_event_completed.connect(_on_world_event_completed)
	if not showcase: NetworkManager.world_event_cancelled.connect(_clear_world_event)
	if not showcase: NetworkManager.world_event_item_collected.connect(_on_world_event_item_collected)
	if not showcase: NetworkManager.world_event_catchup.connect(_on_world_event_catchup)
	if not showcase: NetworkManager.host_migration_state.connect(_on_host_migration_state)
	_world_event_banner = Control.new()
	_world_event_banner.name = "WorldEventBanner"
	_world_event_banner.set_script(WorldEventBannerScript)
	var world_event_banner_layer := CanvasLayer.new()
	world_event_banner_layer.name = "WorldEventBannerLayer"
	world_event_banner_layer.layer = 40
	world_event_banner_layer.add_to_group(&"world_event_banner_layer")
	UiHideScript.mark_layer(world_event_banner_layer)
	add_child(world_event_banner_layer)
	world_event_banner_layer.add_child(_world_event_banner)
	UISound.register_ui_opacity(_world_event_banner)
	UISound.register_ui_opacity(_merchant_arrow)
	CameraShakeScript.reset()
	var shake_driver := Node.new()
	shake_driver.name = "CameraShakeDriver"
	shake_driver.set_script(CameraShakeScript)
	add_child(shake_driver)
	var boss_bar_layer := CanvasLayer.new()
	boss_bar_layer.name = "BossBarLayer"
	boss_bar_layer.layer = 38
	UiHideScript.mark_layer(boss_bar_layer)
	add_child(boss_bar_layer)
	_boss_bar_top = Control.new()
	_boss_bar_top.name = "BossBarTop"
	_boss_bar_top.set_script(BossBarTopScript)
	_boss_bar_top.set("top_y_getter", func() -> float:
		if not MobileUI.enabled:
			return float(BossBarTopScript.TOP_Y)
		var y: float = float(BossBarTopScript.PHONE_TOP_Y)
		if _world_event_banner and is_instance_valid(_world_event_banner):
			y = maxf(y, float(_world_event_banner.call("get_rows_bottom_y")) + 8.0)
		return y)
	boss_bar_layer.add_child(_boss_bar_top)
	UISound.register_ui_opacity(_boss_bar_top)
	var banner_anchors: Array = []
	for path: String in ["MinimapControl", "PartyPanelLayer/PartyPanel/Background"]:
		var anchor_node: Node = hud.get_node_or_null(path)
		if path == "MinimapControl" and hud.get_node_or_null("MinimapControl/TrayFrame") != null:
			anchor_node = hud.get_node("MinimapControl/TrayFrame")
		if anchor_node != null:
			banner_anchors.append(anchor_node)
	_world_event_banner.set("hud_anchor_controls", banner_anchors)
	_notice_anchor_controls = banner_anchors
	if not showcase: NetworkManager.chest_busy_state_changed.connect(_on_chest_busy_state_changed)
	if not showcase: NetworkManager.mini_shop_decision_received.connect(_on_mini_shop_decision_received)
	if not showcase: NetworkManager.restart_request_received.connect(_on_restart_request_received)
	if not showcase: NetworkManager.restart_vote_result.connect(_on_restart_vote_result)
	if not showcase: NetworkManager.host_left_game.connect(_on_host_left_game)
	if not showcase: NetworkManager.player_left_game.connect(_on_player_left_game)
	if not showcase: NetworkManager.game_over_synced.connect(_on_game_over_synced)
	if not showcase:
		NetworkManager.reset_surrender_vote()
	if not showcase: NetworkManager.surrender_passed.connect(_on_surrender_passed)
	if not showcase: NetworkManager.surrender_vote_started.connect(_on_surrender_vote_started)
	if not showcase: NetworkManager.surrender_vote_ended.connect(_on_surrender_vote_ended)
	if NetworkManager.net_active(self):
		add_child(SurrenderVotePanelScript.new())
	if not showcase: NetworkManager.local_player_granted_revive_invulnerability.connect(_on_revive_invulnerability_granted)
	if not showcase: NetworkManager.match_stats_received.connect(_on_match_stats_received)
	if not showcase: NetworkManager.match_detail_received.connect(_on_match_detail_received)
	if not showcase: NetworkManager.chat_message_received.connect(_on_chat_message_received)
	if not showcase: NetworkManager.debug_action_announced.connect(_on_debug_action_announced)
	if not showcase: NetworkManager.gold_gift_announced.connect(_on_gold_gift_announced)
	if not showcase: GameManager.keys_granted.connect(_on_keys_granted)
	_update_stats_display()
	hud.update_level(GameManager.team_level)
	hud.update_xp(GameManager.team_xp, GameManager.team_xp_needed)
	var map_spawn: Vector2 = MapProfilesScript.spawn_position()
	if map_spawn != Vector2.INF and is_instance_valid(player) and not MapProfilesScript.feature("ev_acilisi"):
		player.global_position = map_spawn
		player.reset_physics_interpolation()

	if NetworkManager.net_active(self):
		_setup_multiplayer_players()

	if GameModeScript.is_pvp_for(self):
		var team_bases: Node = TeamBasesScript.new()
		team_bases.name = "TeamBases"
		add_child(team_bases)
		var pvp_targets: Node = PvpTargetsScript.new()
		pvp_targets.name = "PvpTargets"
		add_child(pvp_targets)

	var camera_limits: Node = CameraMapLimitsScript.new()
	camera_limits.name = "CameraMapLimits"
	add_child(camera_limits)

	if NetworkManager.net_active(self):
		var downed_spectate: CanvasLayer = DownedSpectateScript.new()
		downed_spectate.name = "DownedSpectate"
		add_child(downed_spectate)

	var vision_fog: CanvasLayer = VisionFogScript.new()
	vision_fog.name = "VisionFog"
	vision_fog.set("in_game", true)
	add_child(vision_fog)
	move_child(vision_fog, hud.get_index())

	var atmosphere := AtmosphereScript.new()
	atmosphere.name = "Atmosphere"
	add_child(atmosphere)
	var atmosphere_layer: CanvasLayer = atmosphere.create_overlay_layer()
	add_child(atmosphere_layer)
	move_child(atmosphere_layer, vision_fog.get_index())
	var sun_clouds: CanvasLayer = SunCloudsScript.new()
	sun_clouds.name = "SunClouds"
	add_child(sun_clouds)
	move_child(sun_clouds, atmosphere_layer.get_index())
	var sand_layer: CanvasLayer = atmosphere.create_sand_layer()
	if sand_layer:
		add_child(sand_layer)
		move_child(sand_layer, atmosphere_layer.get_index())
	add_child(sun_clouds.light_layer)
	move_child(sun_clouds.light_layer, vision_fog.get_index() + 1)
	var stealth_vision: CanvasLayer = StealthVisionScript.new()
	stealth_vision.name = "StealthVision"
	add_child(stealth_vision)
	move_child(stealth_vision, hud.get_index())
	var pembe_tint: CanvasLayer = PembeTintScript.new()
	pembe_tint.name = "PembeTint"
	add_child(pembe_tint)
	move_child(pembe_tint, hud.get_index())
	var low_hp_screen: CanvasLayer = LowHpScreenScript.new()
	low_hp_screen.name = "LowHpScreen"
	low_hp_screen.set("player", player)
	add_child(low_hp_screen)
	move_child(low_hp_screen, hud.get_index())

	var harita_node: Node = get_node_or_null("Harita")
	if harita_node and MapProfilesScript.feature("orman_gorselleri"):
		if ResourceLoader.exists(RiverAmbienceScript.SOUND_PATH):
			var river := RiverAmbienceScript.new()
			river.name = "RiverAmbience"
			river.setup(harita_node)
			add_child(river)
		GrassSwayScript.new().setup(harita_node)
		TreeSwayScript.new().setup(harita_node)
		var depth_occ: Node = DepthOccludersScript.new()
		depth_occ.setup(harita_node)
		ForestCanopyScript.new().setup(harita_node)
		MapShadowsScript.attach(harita_node, MapProfilesScript.map_shadow_texture())
		preload("res://scripts/map_visuals.gd").color_grade(harita_node, MapProfilesScript.current(), MapProfilesScript.feature("harita_ayiklama"))
		preload("res://scripts/ev_dis_renk.gd").apply(harita_node, MapProfilesScript.current().get("ev_renk", {}))
		if MapProfilesScript.feature("su_efekti"):
			WaterFxScript.attach(harita_node)
		if MapProfilesScript.feature("su_yasami"):
			preload("res://scripts/su_yasami.gd").attach(harita_node)
		if MapProfilesScript.feature("zemin_gecisi"):
			GroundTexelPassScript.attach(harita_node)
		if MapProfilesScript.feature("bataklik_fx"):
			var swamp_fx: Node2D = preload("res://scripts/bataklik_fx.gd").new()
			swamp_fx.name = "BataklikFx"
			harita_node.add_child(swamp_fx)
		if MapProfilesScript.feature("ates_bocekleri"):
			var fireflies: CanvasLayer = preload("res://scripts/ates_bocegi_fx.gd").new()
			fireflies.name = "AtesBocekleri"
			fireflies.call("setup", harita_node, MapProfilesScript.current().get("ates_bocegi_alanlari", []))
			add_child(fireflies)
			move_child(fireflies, vision_fog.get_index())
		if MapProfilesScript.feature("kelebekler"):
			var butterflies: Node2D = preload("res://scripts/kelebek_fx.gd").new()
			butterflies.name = "Kelebekler"
			butterflies.call("setup", MapProfilesScript.current().get("kelebek_noktalari", []))
			harita_node.add_child(butterflies)
		if MapProfilesScript.feature("col_fx"):
			var desert_fx: Node2D = preload("res://scripts/col_fx.gd").new()
			desert_fx.name = "ColFx"
			harita_node.add_child(desert_fx)
		_attach_canlilik(harita_node, vision_fog)
		var sinir_karartma: Sprite2D = preload("res://scripts/sinir_karartma.gd").create(MapProfilesScript.current())
		if sinir_karartma != null:
			harita_node.add_child(sinir_karartma)
		preload("res://scripts/kale_sus.gd").attach(self, harita_node, MapProfilesScript.current())
		if MapProfilesScript.current().has("gok_arka"):
			var gok: Node2D = preload("res://scripts/gok_arka.gd").new()
			gok.name = "GokArka"
			gok.call("setup", MapProfilesScript.current())
			harita_node.add_child(gok)
		var zafer_kapisi: Node = preload("res://scripts/zafer_kapisi.gd").create(harita_node, MapProfilesScript.current())
		if zafer_kapisi != null:
			harita_node.add_child(zafer_kapisi)
		if MapProfilesScript.feature("kis_fx"):
			var winter_fx: Node2D = preload("res://scripts/kis_fx.gd").new()
			winter_fx.name = "KisFx"
			harita_node.add_child(winter_fx)
		if MapProfilesScript.cold_climate():
			add_child(KisSogukScript.new())
		if MapProfilesScript.water_walkable() or MapProfilesScript.creatures_from_sea():
			var wade: Node = preload("res://scripts/wade_fx.gd").new()
			add_child(wade)
		depth_occ.sort_buildings_with_creatures(harita_node)
	var creature_depth: Node = CreatureDepthScript.new()
	creature_depth.name = "CreatureDepth"
	add_child(creature_depth)
	var occl_sil: Node = preload("res://scripts/occlusion_silhouette.gd").new()
	occl_sil.name = "OcclusionSilhouette"
	add_child(occl_sil)
	var hide_brush: Node = HideBrushManagerScript.new()
	hide_brush.name = "HideBrushManager"
	add_child(hide_brush)
	if MapProfilesScript.feature("madenler"):
		var mine_world: Node = MineWorldScript.new()
		mine_world.name = "MineWorld"
		add_child(mine_world)
	if MapProfilesScript.feature("kenar_bekcileri") or MapProfilesScript.feature("zindan_etkilesim") \
			or not (MapProfilesScript.current().get("orman_kamplari", []) as Array).is_empty():
		var guard_camps: Node = GuardCampsScript.new()
		guard_camps.name = "GuardCamps"
		add_child(guard_camps)
	if MapProfilesScript.feature("zindan_etkilesim"):
		var dungeons: Node = preload("res://scripts/dungeon/dungeon_manager.gd").new()
		dungeons.name = "DungeonManager"
		add_child(dungeons)
	_install_draw_order_guard()
	if not showcase:
		WorldRenderScaleScript.attach(self)

	var ambient: Node = preload("res://scripts/wind_breeze_ambient.gd").new()
	ambient.name = "WindBreezeAmbient"
	add_child(ambient)
	if not MapProfilesScript.feature("hava"):
		ambient.stream_paused = true
	if not showcase:
		var boss_music: Node = preload("res://scripts/boss_music.gd").new()
		boss_music.name = "BossMusic"
		add_child(boss_music)
		var map_music: Node = preload("res://scripts/map_music.gd").new()
		map_music.name = "MapMusic"
		add_child(map_music)
		var low_hp_music: Node = preload("res://scripts/low_hp_music.gd").new()
		low_hp_music.name = "LowHpMusic"
		low_hp_music.set("player", player)
		add_child(low_hp_music)
	var dome_ring: Node = preload("res://scripts/dome_weapon_ring.gd").new()
	dome_ring.name = "DomeWeaponRing"
	add_child(dome_ring)
	var stream_ambient: Node = preload("res://scripts/stream_ambient.gd").new()
	stream_ambient.name = "StreamAmbient"
	add_child(stream_ambient)
	var fire_ambient: Node = preload("res://scripts/fire_ambient.gd").new()
	fire_ambient.name = "FireAmbient"
	add_child(fire_ambient)
	if is_instance_valid(player) and bool(player.get("is_indoors")):
		ambient.stream_paused = true

	if showcase:
		return
	if GameManager.owned_weapons.is_empty():
		_start_initial_loadout_selection.call_deferred()
	if NetworkManager.has_pending_rejoin():
		_restore_rejoined_player.call_deferred()
	NetworkManager.notify_main_ready_for_catchup.call_deferred()
	HitchLogScript.mark("main_ready_bitti")


const CANLILIK_SCRIPTS := {
	"kis": "res://scripts/canlilik/kis_canlilik.gd",
	"bataklik": "res://scripts/canlilik/bataklik_canlilik.gd",
	"col": "res://scripts/canlilik/col_canlilik.gd",
}


func _attach_canlilik(harita_node: Node2D, vision_fog: CanvasLayer) -> void:
	var kind: String = str(MapProfilesScript.current().get("canlilik", ""))
	if not CANLILIK_SCRIPTS.has(kind):
		return
	var canli: Node2D = load(CANLILIK_SCRIPTS[kind]).new()
	canli.name = "Canlilik"
	canli.call("setup", harita_node)
	harita_node.add_child(canli)
	var glows: Array = canli.call("glow_items", MapProfilesScript.current().get("meta", null))
	if not glows.is_empty():
		var parilti: CanvasLayer = preload("res://scripts/canlilik/gece_parilti.gd").new()
		parilti.name = "GeceParilti"
		parilti.call("setup", glows)
		add_child(parilti)
		move_child(parilti, vision_fog.get_index())
	if kind == "kis":
		var aurora: CanvasLayer = preload("res://scripts/canlilik/kuzey_isigi.gd").new()
		aurora.name = "KuzeyIsigi"
		add_child(aurora)
		move_child(aurora, vision_fog.get_index() + 1)


func _restore_rejoined_player() -> void:
	var pending: Dictionary = NetworkManager.take_pending_rejoin()
	if pending.is_empty() or not is_instance_valid(player):
		return
	var snap: Dictionary = pending.get("snap", {})
	var missed: int = player.restore_from_rejoin_snapshot(snap, GameManager.team_level)
	var house: Node = get_node_or_null("HouseInterior")
	if house != null and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	if snap.has("pos") and not bool(snap.get("indoors", false)):
		player.global_position = Vector2(snap["pos"])
		player.reset_physics_interpolation()
	player.restore_life_state(str((pending.get("life", {}) as Dictionary).get("state", "")))
	if missed > 0:
		player._spawn_floating_text(Loc.t("%d SEVİYE KAÇIRDIN - RASTGELE KARTLAR VERİLDİ") % missed, Color(1.0, 0.85, 0.4), true, -58.0)


var _rejoin_report_timer: float = 4.0


func _process_rejoin_report(delta: float) -> void:
	if not NetworkManager.net_active(self) or NetworkManager.is_host or not is_instance_valid(player):
		return
	_rejoin_report_timer -= delta
	if _rejoin_report_timer <= 0.0:
		_rejoin_report_timer = 6.0
		NetworkManager.report_rejoin_snapshot(player.get_rejoin_snapshot())


func _apply_cloud_shadows() -> void:
	var map_root: Node = get_node_or_null(MAP_ROOT_PATH)
	if map_root == null:
		push_warning("Bulut gölgesi uygulanamadı: '%s' bulunamadı." % MAP_ROOT_PATH)
		return
	var applied: int = _apply_cloud_shadows_recursive(map_root)
	if applied == 0:
		push_warning("Bulut gölgesi uygulanacak TileMapLayer bulunamadı.")


func _apply_cloud_shadows_recursive(node: Node) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		if child is TileMapLayer:
			var layer: TileMapLayer = child
			layer.material = CloudShadowMaterial
			if not layer.y_sort_enabled:
				layer.rendering_quadrant_size = MAP_QUADRANT_SIZE
			count += 1
		count += _apply_cloud_shadows_recursive(child)
	return count


func _process(delta: float) -> void:
	_process_limbo_pause(delta)
	_process_shop_charge(delta)
	if not showcase and Input.is_action_just_pressed("shop") and is_instance_valid(player) and not bool(player.get("is_chat_typing")):
		request_shop_stop()
	if not showcase and Input.is_action_just_pressed("pause_game") \
			and not GameManager.is_any_blocking_panel_open() and not GameManager.was_ui_cancel_consumed():
		_toggle_pause()

	_process_rejoin_report(delta)
	_update_mission_followers(delta)
	if NetworkManager.net_active(self) and is_instance_valid(player):
		_process_multiplayer_sync(delta)
		_sweep_ghost_remote_players(delta)
	if not _remote_players.is_empty():
		_update_character_draw_order()
	_update_creature_draw_order()
	if _spectate_active:
		_process_spectate_camera(delta)


var _ghost_sweep_timer: float = 0.0


func _sweep_ghost_remote_players(delta: float) -> void:
	_ghost_sweep_timer += delta
	if showcase or _ghost_sweep_timer < 1.0 or _remote_players.is_empty():
		return
	_ghost_sweep_timer = 0.0
	if NetworkManager.is_host_migrating() or not multiplayer.has_multiplayer_peer():
		return
	var connected: PackedInt32Array = multiplayer.get_peers()
	for pid in _remote_players.keys():
		if not connected.has(int(pid)):
			NetworkManager._net_log("hayalet kukla temizlendi: peer %d bağlı değil" % int(pid))
			_despawn_remote_player(int(pid))


func _setup_multiplayer_players() -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	for pid in NetworkManager.lobby_players.keys():
		if pid == my_id:
			continue
		var pinfo: Dictionary = NetworkManager.lobby_players[pid]
		_spawn_remote_player(pid, pinfo.get("char_id", 1), pinfo.get("name", "Oyuncu"))


func _spawn_remote_player(pid: int, char_id: int, p_name: String) -> void:
	if _remote_players.has(pid):
		return
	var rp := RemotePlayerScene.instantiate() as RemotePlayer
	rp.z_index = CreatureDepthScript.base_z_of(player) if is_instance_valid(player) else 1
	add_child(rp)
	rp.setup(pid, char_id, p_name)
	rp.global_position = player.global_position + Vector2(randf_range(-150, 150), randf_range(-150, 150))
	_remote_players[pid] = rp
	if LimboScript.is_peer(pid):
		rp.set_limbo(true)
	if GameManager.selected_char_id == 11:
		get_tree().create_timer(1.0).timeout.connect(_announce_squads_to.bind(pid))


func _announce_squads_to(pid: int) -> void:
	if NetworkManager.net_active(self) and is_instance_valid(player) and multiplayer.has_multiplayer_peer() and multiplayer.get_peers().has(pid):
		player.necro_announce_squads(pid)


func _update_character_draw_order() -> void:
	var chars: Array[Node2D] = []
	if is_instance_valid(player) and player.get_parent() == self:
		chars.append(player)
	for rp in _remote_players.values():
		if is_instance_valid(rp) and rp.get_parent() == self:
			chars.append(rp)
	if chars.size() < 2:
		return
	var foot_of: Dictionary = {}
	for c in chars:
		foot_of[c] = _creature_foot_y(c)
	chars.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		var fa: float = foot_of[a]
		var fb: float = foot_of[b]
		if absf(fa - fb) > 0.5:
			return fa < fb
		return a.global_position.y < b.global_position.y if a.global_position.y != b.global_position.y else a.get_index() < b.get_index())
	for i in range(1, chars.size()):
		var prev_idx: int = chars[i - 1].get_index()
		if chars[i].get_index() < prev_idx:
			move_child(chars[i], prev_idx)


const CREATURE_SORT_GROUPS: Array[String] = ["enemies", "player_ally", "pvp_rivals", "player_allies", "ysort_pets", "ysort_props"]


func _is_player_puppet(n: Node) -> bool:
	return n is RemotePlayer or n.is_in_group("remote_players")
static var _foot_row_cache: Dictionary = {}


func _update_creature_draw_order() -> void:
	if Engine.get_process_frames() % 2 != 0:
		return
	var ew: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if ew != null:
		_update_creature_draw_order_ew(ew)
		return
	var nodes: Array[Node2D] = []
	var keys: Array = []
	var seen: Dictionary = {}
	for group_name in CREATURE_SORT_GROUPS:
		for n in get_tree().get_nodes_in_group(group_name):
			var n2 := n as Node2D
			if n2 == null or n2.get_parent() != self or seen.has(n2) or _is_player_puppet(n2):
				continue
			if not n2.visible:
				continue
			seen[n2] = true
			keys.append(Vector2(_creature_foot_y(n2), nodes.size()))
			nodes.append(n2)
	if nodes.size() < 2:
		return
	keys.sort()
	var prev: Node2D = nodes[int(keys[0].y)]
	for i in range(1, keys.size()):
		var cur: Node2D = nodes[int(keys[i].y)]
		var prev_idx: int = prev.get_index()
		if cur.get_index() < prev_idx:
			move_child(cur, prev_idx)
		prev = cur


const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")

var _draw_order_dirty: bool = false


func _install_draw_order_guard() -> void:
	if not child_exiting_tree.is_connected(_mark_draw_order_dirty):
		child_exiting_tree.connect(_mark_draw_order_dirty)
	if has_signal(&"child_order_changed") and not is_connected(&"child_order_changed", _mark_draw_order_dirty):
		connect(&"child_order_changed", _mark_draw_order_dirty)
	if not RenderingServer.frame_pre_draw.is_connected(_on_frame_pre_draw):
		RenderingServer.frame_pre_draw.connect(_on_frame_pre_draw)


func _mark_draw_order_dirty(_child: Node = null) -> void:
	_draw_order_dirty = true


func _on_frame_pre_draw() -> void:
	if not _draw_order_dirty:
		return
	_draw_order_dirty = false
	if not is_inside_tree():
		return
	var ew: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if ew != null:
		_update_creature_draw_order_ew(ew)


func _update_creature_draw_order_ew(ew: Object) -> void:
	for n in ew.call("foot_missing"):
		var n2 := n as Node2D
		if n2 == null:
			continue
		var vis: Node2D = _find_creature_visual(n2)
		ew.call("set_foot", int(n2.get("_ew_slot")), vis, _visual_foot_local(vis) if vis != null else 0.0)
	var extras: Array = []
	var foot := PackedFloat32Array()
	var seen: Dictionary = {}
	var cand: Array = EnemyWorldBridgeScript.fog_extra_enemies(get_tree())
	for group_name in CREATURE_SORT_GROUPS:
		if group_name != "enemies":
			cand.append_array(get_tree().get_nodes_in_group(group_name))
	for n in cand:
		var n2 := n as Node2D
		if n2 == null or not is_instance_valid(n2) or n2.get_parent() != self or seen.has(n2) or not n2.visible or _is_player_puppet(n2):
			continue
		seen[n2] = true
		extras.append(n2)
		foot.append(_creature_foot_y(n2))
	ew.call("draw_order", self, extras, foot)


func _creature_foot_y(n: Node2D) -> float:
	var vis_v: Variant = n.get_meta("_foot_visual") if n.has_meta("_foot_visual") else null
	var vis: Node2D = vis_v if is_instance_valid(vis_v) else null
	if vis == null:
		vis = _find_creature_visual(n)
		if vis == null:
			return n.global_position.y
		n.set_meta("_foot_visual", vis)
		n.set_meta("_foot_local", _visual_foot_local(vis))
	var local: float = n.get_meta("_foot_local")
	return vis.global_position.y + local * absf(vis.global_scale.y)


func _find_creature_visual(n: Node) -> Node2D:
	for child_name in ["Sprite2D", "AnimatedSprite2D"]:
		var c: Node = n.get_node_or_null(child_name)
		if c is Sprite2D or c is AnimatedSprite2D:
			return c as Node2D
	for c in n.get_children():
		if c is Sprite2D or c is AnimatedSprite2D:
			return c as Node2D
	return null


func _visual_foot_local(vis: Node2D) -> float:
	var tex: Texture2D = null
	var frame_size := Vector2.ZERO
	var key := ""
	var centered := true
	var offset := Vector2.ZERO
	if vis is Sprite2D:
		var s := vis as Sprite2D
		tex = s.texture
		centered = s.centered
		offset = s.offset
		if tex:
			frame_size = tex.get_size() / Vector2(maxi(s.hframes, 1), maxi(s.vframes, 1))
			key = "%s|%d|%d" % [tex.resource_path, s.hframes, s.vframes]
	elif vis is AnimatedSprite2D:
		var a := vis as AnimatedSprite2D
		centered = a.centered
		offset = a.offset
		if a.sprite_frames and a.sprite_frames.has_animation(a.animation) and a.sprite_frames.get_frame_count(a.animation) > 0:
			tex = a.sprite_frames.get_frame_texture(a.animation, 0)
			if tex:
				frame_size = tex.get_size()
				var atlas_region: Rect2 = (tex as AtlasTexture).region if tex is AtlasTexture else Rect2()
				key = "%s|%s" % [tex.resource_path if tex.resource_path != "" else str(tex.get_rid()), atlas_region]
	if tex == null or frame_size.y <= 0.0:
		return offset.y
	var foot_row: float = frame_size.y
	if key != "" and _foot_row_cache.has(key):
		foot_row = _foot_row_cache[key]
	else:
		var img: Image = tex.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			var fr := Rect2i(Vector2i.ZERO, Vector2i(frame_size)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			var used: Rect2i = img.get_region(fr).get_used_rect()
			if used.size.y > 0:
				var top_pad: float = (tex as AtlasTexture).margin.position.y if tex is AtlasTexture else 0.0
				foot_row = top_pad + float(used.end.y)
		if key != "":
			_foot_row_cache[key] = foot_row
	return offset.y + foot_row - (frame_size.y * 0.5 if centered else 0.0)


func _process_multiplayer_sync(delta: float) -> void:
	_sync_timer += delta
	if _sync_timer >= SYNC_INTERVAL:
		_sync_timer = 0.0
		var cur_anim: String = ""
		if player.anim:
			cur_anim = player.anim.animation
		var weapon_keys: Array = []
		var weapon_tiers: Dictionary = {}
		var ench_tiers: Array = []
		var any_ench: bool = false
		for weapon: Node in player.owned_weapon_nodes:
			var weapon_key: String = str(weapon.get_meta("shop_key", ""))
			if not weapon_key.is_empty():
				weapon_keys.append(weapon_key)
				weapon_tiers[weapon_key] = int(weapon.get("tier") if "tier" in weapon else 1)
				var et: int = int(weapon.get("enchant_glow_tier")) if "enchant_glow_tier" in weapon else 0
				ench_tiers.append(et)
				any_ench = any_ench or et > 0

		_transform_seq = (_transform_seq + 1) & 0xFFFF
		for target_peer: int in NetworkManager.main_rpc_targets():
			_rpc_update_player_transform.rpc_id(target_peer, player.global_position, cur_anim, _transform_seq)

		if player.has_method("get_vampir_swarm_net_positions"):
			var bat_positions: PackedVector2Array = player.get_vampir_swarm_net_positions()
			if not bat_positions.is_empty() or _vampir_bats_last_sent_nonempty:
				var bat_flags: int = player.get_vampir_swarm_net_flags()
				for target_peer: int in NetworkManager.main_rpc_targets():
					_rpc_update_vampir_bats.rpc_id(target_peer, bat_positions, bat_flags)
			_vampir_bats_last_sent_nonempty = not bat_positions.is_empty()

		var now_state_ms: int = Time.get_ticks_msec()
		if now_state_ms >= _state_dmg_next_msec:
			_state_dmg_next_msec = now_state_ms + STATE_DMG_INTERVAL_MSEC
			_state_dmg_snap = [player.match_damage_dealt, player.match_damage_taken]
		var extra: Dictionary = {
			"is_invisible": (player.is_invisible if "is_invisible" in player else false) or (player.has_method("ghost_cover_active") and player.ghost_cover_active()) \
				or (player.has_method("assasin_vanish_active") and player.assasin_vanish_active()),
			"dkz": player.has_method("is_untouchable_now") and player.is_untouchable_now(),
			"psz": player.get_pet_size_mult() if player.has_method("get_pet_size_mult") else 1.0,
			"byc_fly": player.is_buyucu_airborne() if player.has_method("is_buyucu_airborne") else false,
			"is_shielded": player.is_shielded if "is_shielded" in player else false,
			"elara_evasion": player._elara_evasion_timer > 0.0 if "_elara_evasion_timer" in player else false,
			"ninja": player.has_passive("ninjanin_el_kitabi") if player.has_method("has_passive") else false,
			"asa_gh": (player.assasin_passes_bodies() or player.assasin_vanish_active()) if player.has_method("assasin_mastery_active") else false,
			"has_savas_sevki": player.has_savas_sevki() if player.has_method("has_savas_sevki") else false,
			"luck": player.luck if "luck" in player else 0.0,
			"extra_gold": player.item_extra_gold_chance if "item_extra_gold_chance" in player else 0.0,
			"exp_gain": player.exp_gain_percent if "exp_gain_percent" in player else 0.0,
			"elara_double": player.elara_double_fire_active if "elara_double_fire_active" in player else false,
			"elara_focus": player.elara_true_damage_active if "elara_true_damage_active" in player else false,
			"talon_giant": player._talon_ulti_active if "_talon_ulti_active" in player else false,
			"talon_cp": player._talon_mirror_copies.size() if "_talon_mirror_copies" in player else 0,
			"talon_form": player._talon_mirror_form_active if "_talon_mirror_form_active" in player else false,
			"talon_formation": ("salvo" if ("_talon_weapon_salvo_active" in player and player._talon_weapon_salvo_active) else ("mirror" if ("_talon_mirror_form_active" in player and player._talon_mirror_form_active) else "")),
			"oakley_bond": player.oakley_bond_active if "oakley_bond_active" in player else false,
			"is_downed": player.is_downed if "is_downed" in player else false,
			"castle_respawn": player._castle_timer_active() if player.has_method("_castle_timer_active") else false,
			"downed_remaining": player.get_downed_remaining_seconds() if player.has_method("get_downed_remaining_seconds") else 0.0,
			"is_indoors": player.is_indoors if "is_indoors" in player else false,
			"is_in_merchant_zone": player.is_in_merchant_zone if "is_in_merchant_zone" in player else false,
			"dng": DungeonDefsScript.index_of(str(player.get("in_dungeon"))) + 1 if str(player.get("in_dungeon")) != "" else 0,
			"weapon_tiers": weapon_tiers,
			"move_speed": player.get_effective_move_speed() if player.has_method("get_effective_move_speed") else 0.0,
			"base_speed": player.get_base_move_speed() if player.has_method("get_base_move_speed") else 0.0,
			"dmg": player.damage_bonus,
			"atk_iv": player.get_attack_interval_mult() if player.has_method("get_attack_interval_mult") else 1.0,
			"cc": float(player.get("crit_chance_bonus")) if "crit_chance_bonus" in player else 0.0,
			"cd": float(player.get("crit_damage_bonus")) if "crit_damage_bonus" in player else 0.0,
			"shield_bubble_visible": player._bubble_active if "_bubble_active" in player else false,
			"mana_shield_on": player.mana_shield_on if "mana_shield_on" in player else false,
			"shield_type": player._owned_shield_type_key() if player.has_method("_owned_shield_type_key") else "",
			"barrier_link_active": player.has_active_damage_redirect_barrier() if player.has_method("has_active_damage_redirect_barrier") else false,
			"paladin_guard": player.paladin_guard_active if "paladin_guard_active" in player else false,
			"kalkan_bagi_partner_peer_id": player._kalkan_bagi_partner_peer_id if "_kalkan_bagi_partner_peer_id" in player else 0,
			"dmg_dealt": _state_dmg_snap[0],
			"dmg_taken": _state_dmg_snap[1],
			"evo": player.get_skill_evolution_ids() if player.has_method("get_skill_evolution_ids") else [],
			"ench_ward": player.get_enchant_ward_radius() if player.has_method("get_enchant_ward_radius") else 0.0,
		}
		if any_ench:
			extra["ench_tiers"] = ench_tiers
		for weapon: Node in player.owned_weapon_nodes:
			if is_instance_valid(weapon) and weapon.has_method("kalkan_guard_reduction") and bool(weapon.get("_is_kalkan")):
				extra["kguard"] = maxf(float(weapon.call("kalkan_guard_reduction")), float(extra.get("kguard", 0.0)))
		if player.anim and is_instance_valid(player.anim):
			extra["modulate"] = player.modulate * player.anim.modulate
		if player.has_method("get_hadime_net_state"):
			var hadime_state: Dictionary = player.get_hadime_net_state()
			if not hadime_state.is_empty():
				extra["hadime"] = hadime_state
		if GameManager.selected_char_id == 3 and player.has_method("matthew_net_state"):
			extra["mt"] = player.matthew_net_state()
		if GameManager.selected_char_id == 15 and player.has_method("get_cadi_net_state"):
			extra["cadi"] = player.get_cadi_net_state()
		if GameManager.selected_char_id == 16 and player.has_method("get_pembe_net_state"):
			extra["pembe"] = player.get_pembe_net_state()
		if GameManager.selected_char_id == 17 and player.has_method("get_demirci_net_state"):
			extra["dmc"] = player.get_demirci_net_state()
		if GameManager.selected_char_id == 18 and player.has_method("arashi_net_state"):
			extra["ark"] = player.arashi_net_state()
		if "cadi_ride_host_peer" in player and int(player.cadi_ride_host_peer) != 0:
			extra["cride"] = int(player.cadi_ride_host_peer)
		if "kis_cold" in player and player.kis_cold > 0.0:
			extra["kc"] = KisSogukScript.net_value(player.kis_cold)
		if "wade_sink_px" in player and int(player.wade_sink_px) > 0:
			extra["wsk"] = int(player.wade_sink_px)

		var is_player_downed: bool = player.is_downed if "is_downed" in player else false
		var send_hp: float = player.health
		var send_max_hp: float = player.max_health
		var send_dead: bool = player.is_dead
		if is_player_downed:
			send_hp = player.get_revive_progress_ratio() if player.has_method("get_revive_progress_ratio") else 0.0
			send_max_hp = 1.0
			send_dead = false

		var state_snapshot: Dictionary = {
			"hp": send_hp,
			"max_hp": send_max_hp,
			"s_hp": player.item_shield_hp,
			"s_max": player.item_shield_max,
			"p_zone": player.paladin_zone_active,
			"dead": send_dead,
			"weapon_keys": weapon_keys,
			"extra": extra,
		}
		_extra_state_tick += 1
		_send_player_state(state_snapshot)


func _send_player_state(state_snapshot: Dictionary) -> void:
	var targets: Array = NetworkManager.main_rpc_targets()
	var peer_ref: int = multiplayer.multiplayer_peer.get_instance_id() if multiplayer.has_multiplayer_peer() else 0
	if peer_ref != _state_peer_ref:
		_state_peer_ref = peer_ref
		_state_full_sent.clear()
	for pid in _state_full_sent.keys():
		if not targets.has(pid):
			_state_full_sent.erase(pid)
	var now: int = Time.get_ticks_msec()
	var keyframe: bool = now >= _state_next_keyframe_msec
	var any_new: bool = false
	for pid in targets:
		if not _state_full_sent.has(pid):
			any_new = true
	if not (keyframe or any_new or state_snapshot != _last_sent_extra_state):
		return
	if NetworkManager.should_throttle("extra_state", 0.2):
		return
	_last_sent_extra_state = state_snapshot.duplicate(true)
	var flat: Dictionary = StateDeltaScript.flatten(_last_sent_extra_state)
	var delta: Dictionary = StateDeltaScript.diff(_last_sent_state_flat, flat)
	_last_sent_state_flat = flat
	if keyframe:
		_state_next_keyframe_msec = now + STATE_KEYFRAME_MSEC
	for target_peer: int in targets:
		if keyframe or not _state_full_sent.has(target_peer):
			_rpc_player_state.rpc_id(target_peer, true, flat)
			_state_full_sent[target_peer] = true
			net_state_full_msgs += 1
			net_state_msgs += 1
			net_state_bytes += var_to_bytes(flat).size()
		elif not delta.is_empty():
			_rpc_player_state.rpc_id(target_peer, false, delta)
			net_state_msgs += 1
			net_state_bytes += var_to_bytes(delta).size()


func _get_or_spawn_remote_player(sender_id: int, allow_spawn: bool = true) -> RemotePlayer:
	if _remote_players.has(sender_id) and not is_instance_valid(_remote_players[sender_id]):
		_remote_players.erase(sender_id)
	if allow_spawn and not _remote_players.has(sender_id) and NetworkManager.lobby_players.has(sender_id) \
			and multiplayer.get_peers().has(sender_id):
		var pinfo: Dictionary = NetworkManager.lobby_players.get(sender_id, {})
		_spawn_remote_player(sender_id, pinfo.get("char_id", 1), pinfo.get("name", "Oyuncu"))
	return _remote_players.get(sender_id, null)


const EnemySyncCodecScript := preload("res://scripts/enemy_sync_codec.gd")
var _transform_seq: int = 0
var _remote_transform_last: Dictionary = {}
const TRANSFORM_RESYNC_MSEC := 1500


func _is_stale_transform(sender_id: int, seq: int) -> bool:
	var now: int = Time.get_ticks_msec()
	var rec: Array = _remote_transform_last.get(sender_id, [])
	if rec.is_empty():
		_remote_transform_last[sender_id] = [seq, now]
		return false
	if EnemySyncCodecScript.seq_newer(seq, int(rec[0])) or now - int(rec[1]) > TRANSFORM_RESYNC_MSEC:
		_remote_transform_last[sender_id] = [seq, now]
		return false
	return true


@rpc("any_peer", "unreliable")
func _rpc_update_player_transform(pos: Vector2, cur_anim: String, seq: int = 0) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return
	if _is_stale_transform(sender_id, seq):
		return
	var rp: RemotePlayer = _get_or_spawn_remote_player(sender_id, false)
	if rp and is_instance_valid(rp):
		rp.update_position_and_anim_from_net(pos, cur_anim)


@rpc("any_peer", "unreliable")
func _rpc_update_vampir_bats(positions: PackedVector2Array, flags: int) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return
	var rp: RemotePlayer = _get_or_spawn_remote_player(sender_id, false)
	if rp and is_instance_valid(rp) and rp.has_method("update_vampir_bats_from_net"):
		rp.update_vampir_bats_from_net(positions, flags)


@rpc("any_peer", "call_remote", "reliable", STATE_CHANNEL)
func _rpc_player_state(full: bool, data: Dictionary) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return
	var cache: Dictionary
	if full:
		cache = data
		_remote_state_cache[sender_id] = cache
	else:
		if not _remote_state_cache.has(sender_id):
			return
		cache = _remote_state_cache[sender_id]
		StateDeltaScript.apply(cache, data)
	var extra: Dictionary = StateDeltaScript.extra_of(cache)
	var wk: Variant = cache.get("_weapon_keys", [])
	_apply_player_extra_state(sender_id, float(cache.get("_hp", 0.0)), float(cache.get("_max_hp", 1.0)), float(cache.get("_s_hp", 0.0)),
			float(cache.get("_s_max", 0.0)), bool(cache.get("_p_zone", false)), bool(cache.get("_dead", false)),
			(wk as Array).duplicate() if wk is Array else [], extra)


func _apply_player_extra_state(sender_id: int, hp: float, max_hp: float, s_hp: float, s_max: float, p_zone: bool, dead: bool, weapon_keys: Array, extra: Dictionary) -> void:
	var rp: RemotePlayer = _get_or_spawn_remote_player(sender_id, not dead)
	if rp and is_instance_valid(rp):
		rp.update_extra_state_from_net(hp, max_hp, s_hp, s_max, p_zone, dead, weapon_keys, extra)


func _get_remote_player(pid: int) -> RemotePlayer:
	if _remote_players.has(pid):
		return _remote_players[pid]
	return null


func _toggle_pause() -> void:
	var local_player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if local_player and local_player.has_method("clear_input_state"):
		local_player.call("clear_input_state")

	var use_real_pause: bool = not NetworkManager.net_active(self)

	if pause_menu_instance and is_instance_valid(pause_menu_instance):
		pause_menu_instance.queue_free()
		pause_menu_instance = null
		if use_real_pause:
			get_tree().paused = false
		elif local_player and local_player.has_method("set_menu_input_locked"):
			local_player.call("set_menu_input_locked", false)
	else:
		pause_menu_instance = PauseMenuScene.instantiate()
		add_child(pause_menu_instance)
		_raise_pause_menu_over_end_screens()
		if use_real_pause:
			get_tree().paused = true
		elif local_player and local_player.has_method("set_menu_input_locked"):
			local_player.call("set_menu_input_locked", true)


const PAUSE_LAYER_OVER_END_SCREENS := 97


func _raise_pause_menu_over_end_screens() -> void:
	if not (pause_menu_instance is CanvasLayer) or not is_instance_valid(pause_menu_instance):
		return
	var end_screen: bool = (_death_overlay_layer != null and is_instance_valid(_death_overlay_layer)) \
			or (_victory_overlay != null and is_instance_valid(_victory_overlay))
	if end_screen:
		(pause_menu_instance as CanvasLayer).layer = PAUSE_LAYER_OVER_END_SCREENS


func _update_stats_display() -> void:
	var w = player.get_primary_weapon()
	if w:
		hud.update_stats(player.speed, w.damage, w.fire_rate, w.crit_chance, w.crit_damage)
	else:
		hud.update_stats(player.speed, 0.0, 0.0, 0.0, 0.0)


var _chest_queue_batch_start_msec: int = -1
const CHEST_QUEUE_TOTAL_TIMEOUT_MSEC := 90000


func _start_initial_loadout_selection() -> void:
	if not GameManager.owned_weapons.is_empty():
		return
	if not is_instance_valid(player):
		return
	_grant_selected_item(WeaponCatalog.selected())
	_grant_starting_shield()
	if GameManager.SHOP_ENABLED:
		_show_mini_shop_screen()


func _grant_selected_item(key: String) -> void:
	if not is_instance_valid(player):
		return
	GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry(key, 1, 0))
	player.buy_weapon_copy(key, 1)

func _grant_starting_shield() -> void:
	if not is_instance_valid(player):
		return
	GameManager.shield_standart_level = 1
	if player.has_method("refresh_shield_stats"):
		player.refresh_shield_stats()
		player.item_shield_hp = player.item_shield_max
		player.item_shield_changed.emit(player.item_shield_hp, player.item_shield_max)
	if player.has_method("set_mana_shield") and not player.mana_shield_on:
		player.set_mana_shield(true)


var _pending_level_ups: int = 0
var _active_level_up_screen: Node = null
var _level_up_screen_levels: Array[int] = []
var _level_up_wait_resume_action: Callable = Callable()
var _level_up_wait_overlay: CanvasLayer = null
var _mini_shop_pause_active: bool = false
var _mini_shop_pending_after_level_up: bool = false
const MINI_SHOP_DECISION_WAIT := 3.0
var _awaiting_mini_shop_decision: bool = false
var _mini_shop_decision_received: bool = false
var _mini_shop_decision_open: bool = false
const MINI_SHOP_REVIVE_COST := 500
var _mini_shop_revive_prompt: CanvasLayer = null
var _mini_shop_revive_button: Button = null
var _mini_shop_wait_overlay: CanvasLayer = null
var _mini_shop_countdown_notice: CanvasLayer = null
var _mini_shop_countdown_notice_label: Control = null
var _mini_shop_closed_locally: bool = false
var _local_chest_menu_open: bool = false
var _chest_wait_overlay: CanvasLayer = null

const XP_PICKUP_SETTLE_DELAY := 1.0
const XP_PICKUP_SETTLE_DELAY_MULTIPLAYER := 0.5
var _last_xp_gain_time: float = 0.0
var _level_up_screen_launch_pending: bool = false

func _on_team_xp_changed_for_level_up_delay(_current: float, _needed: float) -> void:
	_last_xp_gain_time = Time.get_ticks_msec() / 1000.0


func _on_team_leveled_up(new_level: int) -> void:
	hud.update_level(new_level)
	if is_instance_valid(player) and player.has_method("on_team_leveled_up"):
		player.on_team_leveled_up(new_level)
	if _debug_auto_cards:
		_debug_take_card(new_level)
		return
	_grant_evo_point_for_level(new_level)
	_level_up_screen_levels.append(new_level)
	if _level_flow_busy() or _level_up_screen_launch_pending:
		_pending_level_ups += 1
		return
	_level_up_screen_launch_pending = true
	_open_level_up_screen_after_xp_settles()


func _level_screen_open() -> bool:
	return _active_level_up_screen != null and is_instance_valid(_active_level_up_screen)


func _level_flow_busy() -> bool:
	return _level_screen_open() or (_active_market_screen != null and is_instance_valid(_active_market_screen)) \
			or _shop_stop_active or _mini_shop_pause_active or _local_chest_menu_open


static func evo_on_skill_bar() -> bool:
	return not MobileUI.enabled


func _grant_evo_point_for_level(new_level: int) -> void:
	if not evo_on_skill_bar() or not is_instance_valid(player) or not player.has_method("add_evo_point"):
		return
	if not SkillEvolutionsScript.has_evolutions(GameManager.selected_char_id) or not SkillEvolutionsScript.is_evolution_level(new_level):
		return
	player.add_evo_point(1)
	if AutoPickScript.enabled():
		var slots: Array = SkillEvolutionsScript.SLOTS.filter(func(s: String) -> bool: return player.can_upgrade_evolution(s))
		if not slots.is_empty():
			player.upgrade_evolution(str(slots[randi() % slots.size()]))


func _open_level_up_screen_after_xp_settles() -> void:
	while is_inside_tree():
		var elapsed: float = (Time.get_ticks_msec() / 1000.0) - _last_xp_gain_time
		var settle_delay: float = XP_PICKUP_SETTLE_DELAY_MULTIPLAYER if NetworkManager.net_active(self) else XP_PICKUP_SETTLE_DELAY
		var remaining: float = settle_delay - elapsed
		if remaining <= 0.0:
			break
		await get_tree().create_timer(remaining).timeout
	while is_inside_tree() and GameModeScript.is_pvp_for(self) and PvpRulesScript.in_combat():
		await get_tree().create_timer(0.5).timeout
	_level_up_screen_launch_pending = false
	if not is_inside_tree():
		return
	if _level_flow_busy():
		_pending_level_ups += 1
		return
	_show_level_up_screen(GameManager.team_level)


func _show_mini_shop_screen() -> void:
	if not GameManager.SHOP_ENABLED:
		get_tree().paused = false
		return
	if is_instance_valid(player) and player.has_method("clear_input_state"):
		player.call("clear_input_state")
	get_tree().paused = true
	_mini_shop_pause_active = true
	GameManager.start_mini_shop_cooldown()
	if _death_overlay_layer and is_instance_valid(_death_overlay_layer):
		_death_overlay_layer.visible = false
	hud.open_shop_panel()
	_mini_shop_closed_locally = false
	_hide_mini_shop_countdown_notice()
	if not hud.shop_panel.closed.is_connected(_on_mini_shop_screen_closed):
		hud.shop_panel.closed.connect(_on_mini_shop_screen_closed, CONNECT_ONE_SHOT)
	_refresh_mini_shop_revive_prompt()
	if NetworkManager.net_active(self):
		NetworkManager.start_team_mini_shop_waiting()
		if not NetworkManager.multiplayer_mini_shop_timer_tick.is_connected(_on_mini_shop_countdown_tick):
			NetworkManager.multiplayer_mini_shop_timer_tick.connect(_on_mini_shop_countdown_tick)


func _revive_local_player() -> void:
	if not is_instance_valid(player) or not player.has_method("revive_from_permadeath"):
		return
	player.revive_from_permadeath()
	_end_spectate_mode()
	if _death_overlay_layer and is_instance_valid(_death_overlay_layer):
		_death_overlay_layer.queue_free()
	_death_overlay_layer = null
	_death_overlay_label = null
	NetworkManager.report_self_alive_again()


func _on_player_rose_from_permadeath() -> void:
	_end_spectate_mode()
	if _death_overlay_layer and is_instance_valid(_death_overlay_layer):
		_death_overlay_layer.queue_free()
	_death_overlay_layer = null
	_death_overlay_label = null
	NetworkManager.report_self_alive_again()


func _refresh_mini_shop_revive_prompt() -> void:
	var is_permanently_dead: bool = is_instance_valid(player) and bool(player.get("is_dead")) and not bool(player.get("is_downed"))
	if not is_permanently_dead:
		if _mini_shop_revive_prompt and is_instance_valid(_mini_shop_revive_prompt):
			_mini_shop_revive_prompt.queue_free()
		_mini_shop_revive_prompt = null
		_mini_shop_revive_button = null
		return
	if _mini_shop_revive_prompt and is_instance_valid(_mini_shop_revive_prompt):
		_mini_shop_revive_button.disabled = GameManager.gold < _mini_shop_revive_cost()
		return
	_mini_shop_revive_prompt = CanvasLayer.new()
	_mini_shop_revive_prompt.process_mode = Node.PROCESS_MODE_ALWAYS
	_mini_shop_revive_prompt.layer = 93
	var kit = ShopDarkKitScript.new(ShopDarkKitScript.PAL_WOOD)
	_mini_shop_revive_button = kit.btn(Loc.t("Diriltmeyi Satın Al (%d Altın)") % _mini_shop_revive_cost(), "primary", UIKit.FS_BODY, 64.0, 440.0)
	_mini_shop_revive_button.name = "ReviveButton"
	_mini_shop_revive_button.theme = kit.theme()
	_mini_shop_revive_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_mini_shop_revive_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_mini_shop_revive_button.offset_top = -297.0
	_mini_shop_revive_button.offset_bottom = -233.0
	_mini_shop_revive_button.offset_left = -220.0
	_mini_shop_revive_button.offset_right = 220.0
	_mini_shop_revive_button.disabled = GameManager.gold < _mini_shop_revive_cost()
	_mini_shop_revive_button.pressed.connect(_on_mini_shop_revive_pressed)
	_mini_shop_revive_prompt.add_child(_mini_shop_revive_button)
	add_child(_mini_shop_revive_prompt)
	UISound.connect_all_buttons(_mini_shop_revive_prompt)


func _mini_shop_revive_cost() -> int:
	return GameManager.apply_shop_discount(MINI_SHOP_REVIVE_COST)


func _on_mini_shop_revive_pressed() -> void:
	if not is_instance_valid(player) or not bool(player.get("is_dead")):
		return
	var revive_cost: int = _mini_shop_revive_cost()
	if GameManager.gold < revive_cost:
		return
	GameManager.spend_shop_gold(revive_cost)
	_revive_local_player()
	if _mini_shop_revive_prompt and is_instance_valid(_mini_shop_revive_prompt):
		_mini_shop_revive_prompt.queue_free()
	_mini_shop_revive_prompt = null
	_mini_shop_revive_button = null


func _on_mini_shop_screen_closed() -> void:
	if not _mini_shop_pause_active:
		return
	_mini_shop_closed_locally = true
	_hide_mini_shop_countdown_notice()
	if NetworkManager.net_active(self):
		_show_mini_shop_wait_overlay()
		if not NetworkManager.multiplayer_mini_shop_all_closed.is_connected(_finish_mini_shop_close):
			NetworkManager.multiplayer_mini_shop_all_closed.connect(_finish_mini_shop_close, CONNECT_ONE_SHOT)
		if not NetworkManager.multiplayer_mini_shop_timer_tick.is_connected(_on_mini_shop_countdown_tick):
			NetworkManager.multiplayer_mini_shop_timer_tick.connect(_on_mini_shop_countdown_tick)
		NetworkManager.mark_local_mini_shop_closed()
	else:
		_finish_mini_shop_close()


func _finish_mini_shop_close() -> void:
	_mini_shop_pause_active = false
	get_tree().paused = false
	_hide_mini_shop_wait_overlay()
	_hide_mini_shop_countdown_notice()
	_mini_shop_closed_locally = false
	if NetworkManager.multiplayer_mini_shop_timer_tick.is_connected(_on_mini_shop_countdown_tick):
		NetworkManager.multiplayer_mini_shop_timer_tick.disconnect(_on_mini_shop_countdown_tick)
	if _mini_shop_revive_prompt and is_instance_valid(_mini_shop_revive_prompt):
		_mini_shop_revive_prompt.queue_free()
	_mini_shop_revive_prompt = null
	_mini_shop_revive_button = null
	if _death_overlay_layer and is_instance_valid(_death_overlay_layer):
		_death_overlay_layer.visible = true
	if _pending_level_ups > 0:
		_advance_level_up_queue()


func _show_mini_shop_wait_overlay() -> void:
	if _mini_shop_wait_overlay and is_instance_valid(_mini_shop_wait_overlay):
		return
	_mini_shop_wait_overlay = WaitOverlayScript.open(self, "shop")


func _hide_mini_shop_wait_overlay() -> void:
	if _mini_shop_wait_overlay and is_instance_valid(_mini_shop_wait_overlay):
		_mini_shop_wait_overlay.queue_free()
	_mini_shop_wait_overlay = null


func _on_mini_shop_countdown_tick(remaining: float) -> void:
	_update_mini_shop_countdown_notice(remaining)


func _update_mini_shop_countdown_notice(remaining: float) -> void:
	if not _mini_shop_pause_active or _mini_shop_closed_locally or not NetworkManager.is_mini_shop_wait_started():
		_hide_mini_shop_countdown_notice()
		return
	if _mini_shop_countdown_notice == null or not is_instance_valid(_mini_shop_countdown_notice):
		_mini_shop_countdown_notice = CanvasLayer.new()
		_mini_shop_countdown_notice.process_mode = Node.PROCESS_MODE_ALWAYS
		_mini_shop_countdown_notice.layer = 94
		var n: Control = GameNoticeScript.toast("warn", "Bir oyuncu dükkanı kapattı", "Süre dolunca dükkan kapanır.", 0.0, MobileUI.enabled)
		n.call("set_countdown", remaining)
		n.set_anchors_preset(Control.PRESET_CENTER_TOP)
		n.offset_left = -roundf(n.size.x * 0.5)
		n.offset_right = n.offset_left + n.size.x
		n.offset_top = 24.0
		n.offset_bottom = 24.0 + n.size.y
		_mini_shop_countdown_notice.add_child(n)
		_mini_shop_countdown_notice_label = n
		add_child(_mini_shop_countdown_notice)
	_mini_shop_countdown_notice_label.call("set_countdown", remaining)


func _hide_mini_shop_countdown_notice() -> void:
	if _mini_shop_countdown_notice and is_instance_valid(_mini_shop_countdown_notice):
		_mini_shop_countdown_notice.queue_free()
	_mini_shop_countdown_notice = null
	_mini_shop_countdown_notice_label = null


const SHOP_CHARGE_SECONDS := 180.0
var _shop_charge_left: float = SHOP_CHARGE_SECONDS
var _shop_stop_active: bool = false
var _shop_market_after_chests: bool = false
var _shop_hidden_panel: Node = null
var _active_market_screen: Node = null


func shop_enabled() -> bool:
	return not MobileUI.enabled


func shop_ready() -> bool:
	return _shop_charge_left <= 0.0


func shop_charge_left() -> float:
	return maxf(0.0, _shop_charge_left)


func shop_charge_ratio() -> float:
	return clampf(_shop_charge_left / SHOP_CHARGE_SECONDS, 0.0, 1.0)


func is_shop_stop_active() -> bool:
	return _shop_stop_active


func _process_shop_charge(delta: float) -> void:
	if not shop_enabled() or _shop_stop_active or _local_limbo or GameManager.is_game_over or _shop_charge_left <= 0.0:
		return
	_shop_charge_left = maxf(0.0, _shop_charge_left - delta)


func can_open_shop() -> bool:
	if not shop_enabled() or not shop_ready() or GameManager.is_game_over or get_tree().paused:
		return false
	if not is_instance_valid(player) or bool(player.get("is_dead")) or bool(player.get("is_downed")):
		return false
	if _shop_stop_active or _local_limbo or _mini_shop_pause_active or _local_chest_menu_open:
		return false
	if _active_market_screen != null and is_instance_valid(_active_market_screen):
		return false
	if _level_screen_open() and bool(_active_level_up_screen.call("is_blocking")):
		return false
	return not GameManager.is_any_blocking_panel_open()


func request_shop_stop() -> bool:
	if not can_open_shop():
		return false
	_shop_charge_left = SHOP_CHARGE_SECONDS
	_shop_stop_active = true
	_shop_market_after_chests = true
	if _level_screen_open():
		_shop_hidden_panel = _active_level_up_screen
		(_shop_hidden_panel as CanvasLayer).visible = false
	if player.has_method("clear_input_state"):
		player.call("clear_input_state")
	_enter_local_limbo()
	_chest_queue_batch_start_msec = Time.get_ticks_msec()
	_try_open_next_pending_chest()
	return true


func _end_shop_stop() -> void:
	_shop_market_after_chests = false
	if not _shop_stop_active:
		return
	_shop_stop_active = false
	if _shop_hidden_panel != null and is_instance_valid(_shop_hidden_panel):
		(_shop_hidden_panel as CanvasLayer).visible = true
		if _shop_hidden_panel.has_method("replay_slide"):
			_shop_hidden_panel.call("replay_slide")
	_shop_hidden_panel = null


func _show_level_up_screen(new_level: int) -> void:
	hud.update_level(new_level)
	_hide_level_up_wait_overlay()
	_mini_shop_pending_after_level_up = GameManager.is_mini_shop_cooldown_ready()
	var screen = LevelUpScreenScene.instantiate()
	screen.name = "LevelUpScreen"
	var screen_level: int = _level_up_screen_levels.pop_front() if not _level_up_screen_levels.is_empty() else new_level
	screen.set("screen_level", screen_level)
	screen.set("side_panel", not MobileUI.enabled)
	add_child(screen)
	screen.upgrade_chosen.connect(_on_upgrade_chosen)
	_active_level_up_screen = screen
	if bool(screen.call("is_blocking")):
		if is_instance_valid(player) and player.has_method("clear_input_state"):
			player.call("clear_input_state")
		_enter_local_limbo()
	elif _local_limbo:
		_exit_local_limbo()


const FxUpgradeGainScene := preload("res://scenes/fx_upgrade_gain.tscn")


func _on_upgrade_chosen(id: String, tier: int) -> void:
	var was_blocking: bool = true
	if _active_level_up_screen != null and is_instance_valid(_active_level_up_screen):
		if _active_level_up_screen.has_method("is_blocking"):
			was_blocking = bool(_active_level_up_screen.call("is_blocking"))
	if is_instance_valid(player):
		if id.begins_with(EVO_CHOICE_PREFIX):
			if player.has_method("apply_skill_evolution"):
				player.apply_skill_evolution(id.substr(EVO_CHOICE_PREFIX.length()))
		else:
			player.apply_upgrade(id, tier)
			player._play_local_fx(FxUpgradeGainScene, {"tier": tier})
	if _active_level_up_screen != null and is_instance_valid(_active_level_up_screen):
		_active_level_up_screen.queue_free()
	_active_level_up_screen = null
	_advance_level_up_queue(was_blocking)


func _advance_level_up_queue(was_blocking: bool = true) -> void:
	if _pending_level_ups > 0:
		_pending_level_ups -= 1
		call_deferred("_show_level_up_screen", GameManager.team_level)
		return
	if not was_blocking and not _local_limbo:
		return
	_chest_queue_batch_start_msec = Time.get_ticks_msec()
	_finish_level_up_phase(_try_open_next_pending_chest)


const LevelMarketScreenScript := preload("res://scripts/level_market_screen.gd")
const LevelMarketRules := preload("res://scripts/level_market.gd")
const LimboScript := preload("res://scripts/limbo.gd")


func _try_open_level_market() -> bool:
	if MobileUI.enabled or not is_instance_valid(player):
		return false
	if NetworkManager.net_active(self) and NetworkManager.level_up_timer_active and NetworkManager.level_up_countdown <= 0.0:
		return false
	var offers: Dictionary = LevelMarketRules.open_offers(player)
	_enter_local_limbo()
	_hide_level_up_wait_overlay()
	var screen: CanvasLayer = LevelMarketScreenScript.new()
	screen.name = "LevelMarketScreen"
	screen.player_ref = player
	screen.level = GameManager.team_level
	screen.offers = offers
	_active_market_screen = screen
	add_child(screen)
	screen.closed.connect(_on_level_market_closed.bind(screen), CONNECT_ONE_SHOT)
	if NetworkManager.net_active(self):
		NetworkManager.extend_level_up_countdown(LevelMarketRules.MARKET_SECONDS)
	return true


func _on_level_market_closed(screen: Node) -> void:
	if is_instance_valid(screen):
		screen.queue_free()
	if _active_market_screen == screen:
		_active_market_screen = null
	_chest_queue_batch_start_msec = Time.get_ticks_msec()
	_finish_level_up_phase(_try_open_next_pending_chest)


var _active_enchant_screen: Node = null


func _show_enchant_screen(on_done: Callable, intro_chest: bool = false) -> void:
	if is_instance_valid(player) and player.has_method("clear_input_state"):
		player.call("clear_input_state")
	get_tree().paused = true
	_hide_level_up_wait_overlay()
	var screen: CanvasLayer = EnchantScreenScript.new()
	screen.name = "EnchantScreen"
	screen.player_ref = player
	screen.use_chest_timer = true
	screen.intro_chest = intro_chest
	add_child(screen)
	_active_enchant_screen = screen
	screen.enchant_chosen.connect(func(choice: Dictionary) -> void:
		if str(choice.get("type", "")) != "skip" and is_instance_valid(player) and player.has_method("apply_enchant_choice"):
			player.apply_enchant_choice(choice)
		if is_instance_valid(screen):
			screen.queue_free()
		_active_enchant_screen = null
		on_done.call())


func _show_elite_chest(on_done: Callable) -> void:
	_enter_local_limbo()
	_hide_level_up_wait_overlay()
	var menu: CanvasLayer = ChestMenuScene.instantiate() as CanvasLayer
	add_child(menu)
	menu.setup(player, 0, true)
	menu.closed.connect(on_done, CONNECT_ONE_SHOT)


const AutoPickScript := preload("res://scripts/auto_pick.gd")
const LevelSpecialCardsScript := preload("res://scripts/level_special_cards.gd")
const LevelUpScreenScript := preload("res://scripts/level_up_screen.gd")
var _debug_auto_cards: bool = false


func debug_add_levels(count: int, auto_cards: bool) -> int:
	if GameManager.is_game_over or (NetworkManager.net_active(self) and not NetworkManager.is_host):
		return 0
	var before: int = GameManager.team_level
	_debug_auto_cards = auto_cards
	for i in range(count):
		var need: float = maxf(1.0, GameManager.team_xp_needed - GameManager.team_xp)
		if NetworkManager.net_active(self):
			NetworkManager.host_collect_xp(need, multiplayer.get_unique_id())
		else:
			GameManager.add_team_xp(need)
	_debug_auto_cards = false
	return GameManager.team_level - before


func _debug_take_card(new_level: int) -> void:
	if not is_instance_valid(player):
		return
	if SkillEvolutionsScript.has_evolutions(GameManager.selected_char_id) and SkillEvolutionsScript.is_evolution_level(new_level):
		var offer: Array = SkillEvolutionsScript.roll_offer(GameManager.selected_char_id, player.skill_evolutions, new_level,
				SkillEvolutionsScript.OFFER_COUNT, not NetworkManager.net_active(self))
		if not offer.is_empty():
			player.apply_skill_evolution(str(offer[0]["id"]), true)
			return
	var pool: Array = LevelUpScreenScript.UPGRADES.filter(func(u: Dictionary) -> bool: return LevelSpecialCardsScript.can_pay(str(u["id"]), player))
	pool.shuffle()
	var ids: Array = pool.slice(0, 3).map(func(u: Dictionary) -> String: return str(u["id"]))
	var tiers: Array = ids.map(func(_id: String) -> int: return TierSystem.roll(player.luck))
	var best: int = AutoPickScript.best_upgrade_index(ids, tiers, ids.map(func(_id: String) -> bool: return true), player)
	if best >= 0:
		player.apply_upgrade(ids[best], tiers[best])


func debug_full_heal() -> bool:
	if not is_instance_valid(player) or GameManager.is_game_over:
		return false
	if player.is_downed:
		player.receive_oakley_revive()
	elif player.is_dead:
		_revive_local_player()
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)
	player.item_shield_hp = player.item_shield_max
	player.item_shield_changed.emit(player.item_shield_hp, player.item_shield_max)
	return true


func debug_open_evolution_screen() -> bool:
	if _active_level_up_screen != null and is_instance_valid(_active_level_up_screen):
		return false
	if not is_instance_valid(player) or not SkillEvolutionsScript.has_evolutions(GameManager.selected_char_id):
		return false
	get_tree().paused = true
	var screen = LevelUpScreenScene.instantiate()
	screen.name = "LevelUpScreen"
	screen.set("screen_level", 99)
	screen.set("force_evolution", true)
	add_child(screen)
	_active_level_up_screen = screen
	screen.upgrade_chosen.connect(func(id: String, _tier: int) -> void:
		if id.begins_with(EVO_CHOICE_PREFIX) and is_instance_valid(player):
			player.apply_skill_evolution(id.substr(EVO_CHOICE_PREFIX.length()))
		if is_instance_valid(screen):
			screen.queue_free()
		_active_level_up_screen = null
		get_tree().paused = false)
	return true


func debug_grant_all_evolutions() -> int:
	if not is_instance_valid(player) or not player.has_method("apply_skill_evolution"):
		return 0
	var n: int = 0
	for final_pass in [false, true]:
		for slot in SkillEvolutionsScript.SLOTS:
			for e in SkillEvolutionsScript.slot_list(GameManager.selected_char_id, slot):
				if bool(e.get("final", false)) == final_pass and not player.has_evo(str(e["id"])):
					player.apply_skill_evolution(str(e["id"]), true)
					n += 1
	return n


func debug_open_enchant_screen() -> void:
	if _active_enchant_screen != null and is_instance_valid(_active_enchant_screen):
		return
	_show_enchant_screen(func() -> void: get_tree().paused = false)


func debug_open_chest(elite: bool) -> void:
	if not is_instance_valid(player) or _active_enchant_screen != null:
		return
	_enter_local_limbo()
	var resume := func() -> void: _exit_local_limbo()
	if elite:
		_show_elite_chest(resume)
		return
	var menu: CanvasLayer = ChestMenuScene.instantiate() as CanvasLayer
	add_child(menu)
	menu.setup(player, 0)
	menu.closed.connect(resume, CONNECT_ONE_SHOT)


func _finish_level_up_phase(next_step: Callable) -> void:
	_hide_level_up_wait_overlay()
	next_step.call()


func _on_level_up_busy_state_changed() -> void:
	if not NetworkManager.net_active(self):
		return
	_refresh_limbo()


var _local_limbo: bool = false
var _limbo_paused: bool = false
var _limbo_check_t: float = 0.0


func is_local_limbo() -> bool:
	return _local_limbo


func _enter_local_limbo() -> void:
	if not _local_limbo:
		_local_limbo = true
		if NetworkManager.net_active(self):
			NetworkManager.set_level_up_busy(true)
	_sync_death_window_with_limbo()
	_refresh_limbo()


func _exit_local_limbo() -> void:
	if _local_limbo:
		_local_limbo = false
		if NetworkManager.net_active(self):
			NetworkManager.set_level_up_busy(false)
	_sync_death_window_with_limbo()
	_refresh_limbo()


func _sync_death_window_with_limbo() -> void:
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return
	if GameManager.is_game_over:
		_death_overlay_layer.visible = true
	elif _local_limbo:
		_death_overlay_layer.visible = false
	elif not _mini_shop_pause_active:
		_death_overlay_layer.visible = true


func _limbo_peer_set() -> Dictionary:
	var out: Dictionary = {}
	var me: int = LimboScript.local_peer()
	if _local_limbo:
		out[me] = true
	if NetworkManager.net_active(self):
		for pid in NetworkManager.level_up_busy_peers.keys():
			if int(pid) != me:
				out[int(pid)] = true
	return out


func _refresh_limbo() -> void:
	var peers: Dictionary = _limbo_peer_set()
	LimboScript.apply(get_tree(), peers)
	if is_instance_valid(player) and player.has_method("set_limbo"):
		player.set_limbo(_local_limbo)
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and rp.has_method("set_limbo"):
			rp.set_limbo(peers.has(int(rp.get("peer_id"))))
	_apply_limbo_pause(peers)


func _limbo_world_should_pause(peers: Dictionary) -> bool:
	if peers.is_empty():
		return false
	if not NetworkManager.net_active(self):
		return _local_limbo
	var any_active: bool = false
	if is_instance_valid(player) and player.get("is_dead") != true and player.get("is_downed") != true:
		any_active = true
		if not _local_limbo:
			return false
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true:
			continue
		any_active = true
		if not peers.has(int(rp.get("peer_id"))):
			return false
	return any_active


func _apply_limbo_pause(peers: Dictionary) -> void:
	var want: bool = _limbo_world_should_pause(peers)
	if want:
		get_tree().paused = true
		_limbo_paused = true
	elif _limbo_paused:
		_limbo_paused = false
		get_tree().paused = false


func _process_limbo_pause(delta: float) -> void:
	if not LimboScript.any():
		return
	_limbo_check_t -= delta
	if _limbo_check_t > 0.0:
		return
	_limbo_check_t = 0.25
	_apply_limbo_pause(_limbo_peer_set())


func _resume_gameplay_after_level_flow() -> void:
	_exit_local_limbo()
	if not (_mini_shop_pending_after_level_up and is_instance_valid(player)):
		_mini_shop_pending_after_level_up = false
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		if _mini_shop_decision_received:
			_apply_mini_shop_decision(_mini_shop_decision_open)
		else:
			_awaiting_mini_shop_decision = true
			get_tree().create_timer(MINI_SHOP_DECISION_WAIT).timeout.connect(_on_mini_shop_decision_timeout)
		return
	var open_shop: bool = GameManager.is_mini_shop_cooldown_ready()
	_mini_shop_pending_after_level_up = false
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_mini_shop_decision(open_shop)
	_apply_mini_shop_decision(open_shop)


func _apply_mini_shop_decision(open_shop: bool) -> void:
	_mini_shop_pending_after_level_up = false
	_awaiting_mini_shop_decision = false
	_mini_shop_decision_received = false
	if open_shop:
		if not _mini_shop_pause_active:
			_show_mini_shop_screen()
		return


func _on_mini_shop_decision_received(open_shop: bool) -> void:
	_mini_shop_decision_received = true
	_mini_shop_decision_open = open_shop
	if _awaiting_mini_shop_decision:
		_apply_mini_shop_decision(open_shop)


func _on_mini_shop_decision_timeout() -> void:
	if not _awaiting_mini_shop_decision:
		return
	_apply_mini_shop_decision(GameManager.is_mini_shop_cooldown_ready())


func _finish_chest_phase() -> void:
	if _shop_market_after_chests:
		_shop_market_after_chests = false
		if _try_open_level_market():
			return
	_end_shop_stop()
	if _pending_level_ups > 0 and is_instance_valid(player) and not _level_screen_open():
		_pending_level_ups -= 1
		_show_level_up_screen(GameManager.team_level)
		if _local_limbo:
			return
	_resume_gameplay_after_level_flow()


func _try_open_next_pending_chest() -> void:
	if _chest_queue_batch_start_msec >= 0 and Time.get_ticks_msec() - _chest_queue_batch_start_msec > CHEST_QUEUE_TOTAL_TIMEOUT_MSEC:
		push_warning("[Main] Sandık kuyruğu %.0f sn'yi aştı, kalanlar sırada bırakılıp oyun devam ettiriliyor." % (CHEST_QUEUE_TOTAL_TIMEOUT_MSEC / 1000.0))
		_chest_queue_batch_start_msec = -1
		_local_chest_menu_open = false
		_finish_chest_phase()
		return
	if not GameManager.has_pending_chests() or not is_instance_valid(player):
		_chest_queue_batch_start_msec = -1
		_local_chest_menu_open = false
		_finish_chest_phase()
		return
	_enter_local_limbo()
	_local_chest_menu_open = true
	_hide_chest_wait_overlay()
	if GameManager.pending_chest_tiers.is_empty():
		GameManager.pop_pending_elite_chest()
		_show_elite_chest(Callable(self, "_try_open_next_pending_chest"))
		return
	var tier: int = GameManager.pop_pending_chest()
	var menu: CanvasLayer = ChestMenuScene.instantiate() as CanvasLayer
	add_child(menu)
	if menu.has_method("setup"):
		menu.setup(player, tier)
	if menu.has_signal("closed"):
		menu.closed.connect(_try_open_next_pending_chest, CONNECT_ONE_SHOT)


func _on_chest_busy_state_changed() -> void:
	_hide_chest_wait_overlay()


func _show_chest_wait_overlay() -> void:
	if _chest_wait_overlay and is_instance_valid(_chest_wait_overlay):
		return
	_chest_wait_overlay = WaitOverlayScript.open(self, "chest")


func _hide_chest_wait_overlay() -> void:
	if _chest_wait_overlay and is_instance_valid(_chest_wait_overlay):
		_chest_wait_overlay.queue_free()
	_chest_wait_overlay = null


const RestartVoteDialogScript := preload("res://scripts/restart_vote_dialog.gd")
var _restart_confirm_dialog: CanvasLayer = null
var _death_overlay_restart_btn: Button = null

func _on_restart_request_received() -> void:
	if _restart_confirm_dialog and is_instance_valid(_restart_confirm_dialog):
		return
	get_tree().paused = true
	_restart_confirm_dialog = RestartVoteDialogScript.new()
	_restart_confirm_dialog.layer = 98
	_restart_confirm_dialog.connect("voted", NetworkManager.submit_restart_vote)
	add_child(_restart_confirm_dialog)


func _hide_restart_confirm_dialog() -> void:
	if _restart_confirm_dialog and is_instance_valid(_restart_confirm_dialog):
		_restart_confirm_dialog.queue_free()
	_restart_confirm_dialog = null


func _on_restart_vote_result(approved: bool, rejecter_name: String) -> void:
	_hide_restart_confirm_dialog()
	if _death_overlay_restart_btn and is_instance_valid(_death_overlay_restart_btn):
		_death_overlay_restart_btn.disabled = false
		_death_overlay_restart_btn.text = "Yeniden Başla"
	if approved:
		return
	get_tree().paused = false
	if rejecter_name != "":
		_show_network_toast(Loc.t("%s yeniden başlatmayı reddetti.") % rejecter_name)
	else:
		_show_network_toast("Yeniden başlatma onaylanmadı (süre doldu).")


func _show_level_up_wait_overlay() -> void:
	if _level_up_wait_overlay and is_instance_valid(_level_up_wait_overlay):
		return
	_level_up_wait_overlay = WaitOverlayScript.open(self, "level_up")


func _hide_level_up_wait_overlay() -> void:
	if _level_up_wait_overlay and is_instance_valid(_level_up_wait_overlay):
		_level_up_wait_overlay.queue_free()
	_level_up_wait_overlay = null


func _on_multiplayer_server_disconnected() -> void:
	if not is_inside_tree():
		return
	push_warning("[Main] Sunucu/Host bağlantısı kesildi.")
	if _keep_end_screen("Sunucu bağlantısı koptu"):
		return
	_show_notice("fail", "Sunucu bağlantısı koptu", "Ana menüye dönülüyor...")
	_return_to_menu_after_disconnect()


func _on_revive_invulnerability_granted(duration: float) -> void:
	if player and is_instance_valid(player) and player.has_method("grant_revive_invulnerability"):
		player.grant_revive_invulnerability(duration)


func _on_host_migration_state(text: String, done: bool) -> void:
	if text != "" and is_inside_tree():
		_show_network_toast(text, 14.0 if not done else 2.4)


func _on_host_left_game() -> void:
	if not is_inside_tree():
		return
	if _keep_end_screen("Host oyundan ayrıldı"):
		return
	_show_notice("left", "Host oyundan ayrıldı", "Ana menüye dönülüyor...")
	_return_to_menu_after_disconnect()


func _on_player_left_game(p_name: String, peer_id: int = 0) -> void:
	if not is_inside_tree():
		return
	if not p_name.is_empty():
		var face: Texture2D = null
		var rp = _remote_players.get(peer_id)
		if rp != null and is_instance_valid(rp):
			var path: String = str(Characters.get_def(int(rp.get("char_id"))).get("portrait", ""))
			if path != "" and ResourceLoader.exists(path):
				face = load(path) as Texture2D
		_show_notice("left", Loc.t("%s oyundan ayrıldı") % p_name, "", 2.4, -1.0, face)
	_despawn_remote_player(peer_id)


func _despawn_remote_player(peer_id: int) -> void:
	if peer_id <= 0 or not _remote_players.has(peer_id):
		return
	var rp = _remote_players[peer_id]
	_remote_players.erase(peer_id)
	if is_instance_valid(rp):
		if rp.has_method("_despawn_pet_visual"):
			rp._despawn_pet_visual()
		rp.queue_free()


func has_victory_screen() -> bool:
	return _victory_overlay != null and is_instance_valid(_victory_overlay)


func _has_end_screen() -> bool:
	if has_victory_screen():
		return true
	return GameManager.is_game_over and _death_overlay_layer != null and is_instance_valid(_death_overlay_layer)


func mark_leaving_to_menu() -> void:
	_leaving_to_menu = true


func _keep_end_screen(title: String) -> bool:
	if _leaving_to_menu:
		return true
	if _end_screen_orphaned:
		return true
	if not _has_end_screen():
		return false
	if is_final_scene_playing():
		_final_scene.call("skip")
	_end_screen_orphaned = true
	_hide_restart_confirm_dialog()
	if pause_menu_instance and is_instance_valid(pause_menu_instance):
		pause_menu_instance.queue_free()
		pause_menu_instance = null
	if has_victory_screen():
		_victory_overlay.call("show_host_gone")
	get_tree().paused = true
	var notice: Control = _show_notice("left", title, "Ana Menüye Dön ile çıkabilirsin.", 5.0)
	notice.get_parent().process_mode = Node.PROCESS_MODE_ALWAYS
	return true


func _return_to_menu_after_disconnect() -> void:
	get_tree().paused = false
	var timer: SceneTreeTimer = get_tree().create_timer(1.6)
	timer.timeout.connect(func():
		if is_inside_tree():
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)


var _active_toast_panels: Array = []
var _notice_anchor_controls: Array = []
const NOTICE_RIGHT_TOP_FALLBACK := 292.0


func _show_network_toast(text: String, hold_seconds: float = 2.4, top_center: bool = false) -> void:
	var parts: PackedStringArray = text.split("\n", true, 1)
	var body: String = parts[1] if parts.size() > 1 else ""
	if top_center:
		_show_banner_notice("info", parts[0], body, hold_seconds)
	else:
		_show_notice("info", parts[0], body, hold_seconds)


func _show_notice(kind: String, title: String, body: String = "", hold_seconds: float = 2.4, countdown: float = -1.0,
		portrait: Texture2D = null) -> Control:
	hold_seconds = _notice_hold(kind, hold_seconds, countdown)
	var n: Control = GameNoticeScript.toast(kind, title, body, hold_seconds, MobileUI.enabled)
	if countdown >= 0.0:
		n.call("set_countdown", countdown)
	if portrait != null:
		n.set("portrait", portrait)
	_present_notice(n, hold_seconds, false)
	return n


func _show_banner_notice(kind: String, ribbon_text: String, body: String = "", hold_seconds: float = 4.0, tier: int = 0) -> void:
	hold_seconds = _notice_hold(kind, hold_seconds)
	_present_notice(GameNoticeScript.banner(kind, ribbon_text, body, hold_seconds, tier), hold_seconds, not GameNoticeScript.compact)


const GiftNoticeScript := preload("res://scripts/gift_notice.gd")
const GIFT_NOTICE_HOLD := 4.5
func show_gift_notice(from_name: String, amount: int, char_id: int) -> Control:
	var n: Control = GiftNoticeScript.make(from_name, amount, char_id)
	_present_notice(n, GIFT_NOTICE_HOLD, true)
	return n


const NOTICE_COMPACT_HOLD := 3.0
func _notice_hold(kind: String, hold_seconds: float, countdown: float = -1.0) -> float:
	if not GameNoticeScript.compact or kind == "info" or (countdown >= 0.0 and hold_seconds >= countdown - 0.05):
		return hold_seconds
	return minf(hold_seconds, NOTICE_COMPACT_HOLD)


func _tier_banner(title: String, tier: int) -> Control:
	return GameNoticeScript.banner("tier", title, "", 4.0, tier)


func _notice_column() -> Vector2:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var right_edge: float = vp.x - 10.0
	var top_y: float = NOTICE_RIGHT_TOP_FALLBACK
	var found: bool = false
	for c in _notice_anchor_controls:
		if not (c is Control) or not is_instance_valid(c) or not (c as Control).is_visible_in_tree():
			continue
		var r: Rect2 = (c as Control).get_global_rect()
		if not found:
			right_edge = r.end.x
			top_y = r.end.y
			found = true
		else:
			top_y = maxf(top_y, r.end.y)
	if found:
		top_y += 10.0
	if _world_event_banner and is_instance_valid(_world_event_banner):
		top_y = maxf(top_y, float(_world_event_banner.call("get_rows_bottom_y")) + 8.0)
	return Vector2(right_edge, top_y)


const NOTICE_MAX_VISIBLE := 2


func _present_notice(panel: Control, hold_seconds: float, top_center: bool, layer_index: int = 100) -> void:
	var layer := CanvasLayer.new()
	layer.layer = layer_index
	UiHideScript.mark_layer(layer)
	add_child(layer)
	var phone: bool = MobileUI.enabled
	var centered: bool = top_center or phone
	var sz: Vector2 = panel.size
	if centered:
		panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		panel.offset_left = -roundf(sz.x * 0.5)
		panel.offset_right = panel.offset_left + sz.x
	else:
		panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.set_meta("top_center", top_center and not phone)
	layer.add_child(panel)
	_active_toast_panels.append(panel)
	_trim_notice_column(bool(panel.get_meta("top_center", false)))
	var follow := func() -> void:
		if not is_instance_valid(panel):
			return
		var is_top: bool = bool(panel.get_meta("top_center", false))
		var y: float = 120.0 if phone else 56.0
		if not centered:
			var col: Vector2 = _notice_column()
			y = col.y
			panel.position.x = roundf(col.x - panel.size.x)
		if centered and _boss_bar_top and is_instance_valid(_boss_bar_top):
			var bar_bottom: float = float(_boss_bar_top.call("get_bottom_y"))
			if bar_bottom > 0.0:
				y = maxf(y, bar_bottom + 8.0)
		for other in _active_toast_panels:
			if other == panel:
				break
			if is_instance_valid(other) and not (other as Control).has_meta("notice_trimmed") 					and bool((other as Control).get_meta("top_center", false)) == is_top:
				y += (other as Control).size.y + 8.0
		if centered:
			panel.offset_top = y
			panel.offset_bottom = y + panel.size.y
		else:
			panel.position.y = roundf(y)
	follow.call()
	get_tree().process_frame.connect(follow)
	layer.tree_exiting.connect(func() -> void:
		_active_toast_panels.erase(panel)
		if get_tree().process_frame.is_connected(follow):
			get_tree().process_frame.disconnect(follow))
	var tw := create_tween()
	tw.tween_interval(maxf(0.5, hold_seconds))
	tw.tween_property(panel, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)


func _trim_notice_column(is_top: bool) -> void:
	var same: Array[Control] = []
	for p in _active_toast_panels:
		if is_instance_valid(p) and not (p as Control).has_meta("notice_trimmed") and bool((p as Control).get_meta("top_center", false)) == is_top:
			same.append(p as Control)
	while same.size() > NOTICE_MAX_VISIBLE:
		var old: Control = same.pop_front()
		old.set_meta("notice_trimmed", true)
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		old.create_tween().tween_property(old, "modulate:a", 0.0, 0.2)


func _on_merchant_spawned(pos: Vector2, _stock: Array) -> void:
	_show_notice("merchant", "Seyyar Satıcı geldi", "Konumu haritada işaretlendi.", 4.0)
	EventSfx.play(get_tree(), &"merchant_arrive")
	var minimap: Node = hud.get_node_or_null("MinimapControl")
	if minimap and minimap.has_method("set_merchant_marker"):
		minimap.set_merchant_marker(pos, true)
	if _merchant_arrow and is_instance_valid(_merchant_arrow):
		_merchant_arrow.set_target_active(pos, true)


func show_siege_notice(title: String, body: String) -> void:
	CameraShakeScript.add(0.18)
	_show_banner_notice("fail", title, body, 3.2)


func _on_creature_tier_reached(tier: int) -> void:
	if tier >= TierDisplayScript.FINAL_TIER:
		CameraShakeScript.add(0.5)
	_show_banner_notice("tier", TierDisplayScript.title(tier), "", 4.0, tier)
	GameManager.run_max_tier = maxi(GameManager.run_max_tier, tier)
	_note_run_progress()


func castle_wave_text(wave: int) -> String:
	if not CastleWavesScript.is_boss_wave(wave):
		return tr(str(CastleWavesScript.info(wave)["ad"]))
	var ids: Array = CastleWavesScript.boss_ids(wave)
	return tr(BossBarArtScript.TRIO_NAME if ids.size() > 1 else BossBarArtScript.display_name(str(ids[0])))


func castle_wave_banner(wave: int) -> String:
	var text: String = castle_wave_text(wave)
	return "BOSS: " + text if CastleWavesScript.is_boss_wave(wave) else text


func _on_castle_wave_changed(wave: int, quiet: bool) -> void:
	GameManager.run_max_tier = maxi(GameManager.run_max_tier, mini(wave, TierDisplayScript.FINAL_TIER))
	_update_castle_wave_label()
	if quiet:
		return
	var boss: bool = CastleWavesScript.is_boss_wave(wave)
	if boss:
		CameraShakeScript.add(0.4)
	if GameNoticeScript.compact:
		_show_banner_notice("tier", castle_wave_banner(wave))
	else:
		var head: String = Loc.t("KADEME %d - BOSS" if boss else "KADEME %d") % wave
		_show_banner_notice("tier", head, castle_wave_text(wave), 4.0, mini(wave, TierDisplayScript.FINAL_TIER))
	if wave > TierDisplayScript.FINAL_TIER:
		BalanceLogScript.note_layer(wave - TierDisplayScript.FINAL_TIER, player)
	_note_run_progress()


func _update_castle_wave_label() -> void:
	if MapProfilesScript.final_boss_mode():
		return
	var label: Label = _top_center_label()
	var wave: int = GameManager.castle_wave
	var text: String = Loc.t("KADEME %d - BOSS" if CastleWavesScript.is_boss_wave(wave) else "KADEME %d") % wave
	if GameManager.castle_wave_ends_at > 0.0:
		var left: int = ceili(maxf(0.0, GameManager.castle_wave_ends_at - GameManager.game_time))
		text += "   %d:%02d" % [left / 60, left % 60]
	label.text = text
	label.visible = not GameManager.is_game_over
	if _castle_wave_timer == null:
		_castle_wave_timer = Timer.new()
		_castle_wave_timer.name = "CastleWaveTimer"
		_castle_wave_timer.wait_time = 0.25
		_castle_wave_timer.autostart = true
		_castle_wave_timer.timeout.connect(_update_castle_wave_label)
		add_child(_castle_wave_timer)


func _on_team_boon_granted(id: String, tier: int, times: int, source: String = "") -> void:
	if not CastleWavesScript.BOONS.has(id):
		return
	if is_instance_valid(player):
		var down: bool = player.get("is_dead") == true or player.get("is_downed") == true
		var hp: float = float(player.get("health"))
		for _i in range(times):
			player.apply_upgrade(id, tier)
		player.note_team_boon(id, times, tier)
		if down:
			player.set("health", hp)
		player._play_and_broadcast_skill_fx(FxUpgradeGainScene, {"tier": tier})
	var gain: String = "%s %s" % [tr(str(CastleWavesScript.BOONS[id]["ad"])), CastleWavesScript.boon_amount_text(id, tier, times)]
	var head: String = Loc.t("TAKIM GÜÇLENDİ")
	if GameNoticeScript.compact:
		head += ": " + gain
	var line: String = Loc.t("Uçan Şeytan düştü: %s (koşu boyunca)")
	match source:
		"rune":
			line = Loc.t("Rün dolduruldu: %s (koşu boyunca)")
		"rune_great":
			line = Loc.t("Büyük rün dolduruldu: %s (koşu boyunca)")
		"tower":
			line = Loc.t("Kule yıkıldı: %s (koşu boyunca)")
	_show_banner_notice("ok", head, line % gain, 6.0)
	EventSfx.play(get_tree(), &"mission_success")


func _run_summary(victory: bool) -> Dictionary:
	var castle: bool = MapProfilesScript.castle_mode()
	var layer_now: int = GameManager.endless_layer if GameManager.endless_active else 0
	if castle:
		layer_now = maxi(GameManager.castle_wave - TierDisplayScript.FINAL_TIER, 0)
	return {
		"wave": GameManager.castle_wave if castle else 0,
		"time": GameManager.run_elapsed(),
		"tier": GameManager.run_max_tier,
		"kills": GameManager.run_kills,
		"boss_kills": GameManager.run_boss_kills,
		"map": MapProfilesScript.current_id(),
		"layer": layer_now,
		"victory": victory or GameManager.victory_reached,
		"solo": not NetworkManager.net_active(self),
		"char_id": GameManager.selected_char_id,
		"level": GameManager.team_level,
	}


func _record_run(kind: String) -> Dictionary:
	var skip: String = _record_skip_reason()
	if skip != "":
		_record_log_once("%s ATLANDI: %s" % [kind, skip])
		if GameManager.content_unlock_mode and not GameManager.debug_mode_unlocked and DisplayServer.get_name() != "headless":
			if kind == "end":
				_write_balance_record(_run_summary(false))
			elif kind != "victory":
				BalanceLogScript.note_tier(GameManager.run_max_tier)
		return {}
	var s: Dictionary = _run_summary(kind == "victory")
	var result: Dictionary
	match kind:
		"victory":
			result = RunRecordsScript.record_victory(s)
		"end":
			result = RunRecordsScript.record_run_end(s)
			_write_balance_record(s)
		_:
			result = RunRecordsScript.note_progress(s)
			BalanceLogScript.note_tier(GameManager.run_max_tier)
	RunRecordsScript.merge_results(_run_results, result)
	if kind != "progress" and kind != "tick":
		_note_contracts(s, kind == "victory")
		_note_quests(s, kind == "end")
	_bank_meta(s, kind, result)
	_record_log("%s yazıldı: süre=%.0f kademe=%d öldürme=%d solo=%s takım=%d" % [kind, float(s.get("time", 0.0)), int(s.get("tier", 0)),
			int(s.get("kills", 0)), str(s.get("solo", true)), BalanceLogScript.multiplayer_peer_count()])
	return result


var _record_log_seen: Dictionary = {}
var _meta_tick_count: int = 0


func _record_skip_reason() -> String:
	if MapProfilesScript.is_test_map():
		return "test haritası (madde 731)"
	if GameManager.debug_mode_unlocked:
		return "debug modu açık (GameManager.debug_mode_unlocked)"
	if GameManager.content_unlock_mode:
		return "kilit açık modu (GameManager.content_unlock_mode, ana menü 'Debug Modu')"
	if DisplayServer.get_name() == "headless":
		return "headless"
	return ""


func _record_log(msg: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	NetworkManager._net_log("!kayıt: " + msg)


func _record_log_once(msg: String) -> void:
	if _record_log_seen.has(msg):
		return
	_record_log_seen[msg] = true
	_record_log(msg)


func _note_contracts(summary: Dictionary, victory_now: bool) -> void:
	var res: Dictionary = ContractsScript.note_run(summary, GameManager.run_contract_applied, victory_now)
	GameManager.run_contract_applied = res["applied"]
	var done: Array = res["done"]
	if done.is_empty():
		return
	var gained: int = MetaProgressScript.grant_contracts(int(res["shards"]))
	_emit_shard_gain(gained, "contract", 0)
	_run_results["shards"] = int(_run_results.get("shards", 0)) + gained
	var list: Array = _run_results.get("contracts", [])
	for id in done:
		list.append(id)
		var d: Dictionary = ContractsScript.def_of(str(id))
		_show_notice("ach", Loc.t("Görev: %s") % ContractsScript.title_of(d), ContractsScript.desc_of(d), 4.0)
		EventSfx.play(get_tree(), &"mission_success")
	_run_results["contracts"] = list


func _note_quests(summary: Dictionary, ended: bool) -> void:
	var res: Dictionary = MenuQuestsScript.note_run(summary, GameManager.run_quest_applied, ended)
	GameManager.run_quest_applied = res["applied"]
	var done: Array = res["done"]
	if done.is_empty():
		return
	var gained: int = MetaProgressScript.grant_contracts(int(res["shards"]))
	_emit_shard_gain(gained, "quest", 0)
	_run_results["shards"] = int(_run_results.get("shards", 0)) + gained
	var list: Array = _run_results.get("quests", [])
	for d: Dictionary in done:
		list.append(d)
		var head: String = Loc.t("Günlük görev tamamlandı") if str(d["period"]) == MenuQuestsScript.DAY else Loc.t("Haftalık görev tamamlandı")
		_show_notice("ach", head, MenuQuestsScript.text_of(d), 4.0)
	EventSfx.play(get_tree(), &"mission_success")
	_run_results["quests"] = list


func _bank_meta(summary: Dictionary, kind: String, result: Dictionary) -> void:
	var gained: int = 0
	var xp_before: int = MetaProgressScript.mastery_xp()
	_bank_meta_shards(summary, kind, result, gained)
	_run_results["mastery"] = int(_run_results.get("mastery", 0)) + maxi(0, MetaProgressScript.mastery_xp() - xp_before)


func _bank_meta_shards(summary: Dictionary, kind: String, result: Dictionary, gained: int) -> void:
	var banked: int = MetaProgressScript.bank_run(summary, GameManager.run_shards_banked)
	if banked > GameManager.run_shards_banked:
		gained += banked - GameManager.run_shards_banked
		var marks: Dictionary = MetaProgressScript.run_marks(summary)
		for part: Dictionary in MetaProgressScript.gain_parts(GameManager.run_shard_marks, marks):
			_emit_shard_gain(int(part["amount"]), str(part["kind"]), int(part["n"]))
		GameManager.run_shard_marks = marks
	GameManager.run_shards_banked = banked
	if kind == "victory" and not GameManager.run_victory_shards_given:
		GameManager.run_victory_shards_given = true
		MetaProgressScript.mark_map_cleared(MapProfilesScript.current_id())
		MetaProgressScript.mark_difficulty_cleared(MapProfilesScript.current_id(), GameManager.difficulty)
		GameManager.award_victory_keys(MapProfilesScript.current_id())
		var v: int = MetaProgressScript.grant_victory()
		gained += v
		_emit_shard_gain(v, "victory", 0)
	var ach: int = MetaProgressScript.grant_achievements((result.get("achievements", []) as Array).size())
	gained += ach
	_emit_shard_gain(ach, "achievement", 0)
	_run_results["shards"] = int(_run_results.get("shards", 0)) + gained


func _emit_shard_gain(amount: int, kind: String, n: int) -> void:
	if amount <= 0:
		return
	GameManager.run_shards_earned += amount
	GameManager.run_shards_gained.emit(amount, "%s:%d" % [kind, n])


func _on_meta_bank_tick() -> void:
	if _run_end_recorded:
		return
	if GameManager.run_record_suppressed:
		_record_log_once("tick ATLANDI: host devri (run_record_suppressed)")
		return
	var skip: String = _record_skip_reason()
	if skip != "":
		_record_log_once("tick ATLANDI: %s" % skip)
		return
	var before: int = GameManager.run_shards_banked
	_bank_meta(_run_summary(false), "tick", {})
	_meta_tick_count += 1
	if _meta_tick_count == 1 or _meta_tick_count % 10 == 0:
		_record_log("tick #%d: süre=%.0f banka %d -> %d" % [_meta_tick_count, GameManager.run_elapsed(), before, GameManager.run_shards_banked])


var _balance_sent_to_host: bool = false


func _write_balance_record(summary: Dictionary) -> void:
	var rec: Dictionary = BalanceLogScript.write_run(player, summary, "end")
	if rec.is_empty():
		_record_log("balans kaydı yazılmadı: %s" % BalanceLogScript.disabled_reason())
	var sent: bool = false
	if not rec.is_empty() and NetworkManager.net_active(self) and not NetworkManager.is_host and multiplayer.has_multiplayer_peer():
		var host_id: int = NetworkManager._host_peer_id()
		if host_id > 0 and multiplayer.get_peers().has(host_id):
			NetworkManager.submit_balance_record.rpc_id(host_id, JSON.stringify(rec))
			_balance_sent_to_host = true
			sent = true
	if not rec.is_empty():
		_record_log("balans kaydı yazıldı: run_id=%s, host'a gönderildi=%s" % [str(rec.get("run_id", "")), str(sent)])
	MatchReportScript.build_local(player)
	BalanceLogScript.end_run_reset()


func flush_run_record_before_leave() -> bool:
	_balance_sent_to_host = false
	_record_run_end_once()
	return _balance_sent_to_host


func _note_run_progress() -> void:
	_announce_achievements(_record_run("progress"))


func _announce_achievements(result: Dictionary) -> void:
	for id in result.get("achievements", []):
		_show_notice("ach", Loc.t("Başarım: %s") % AchievementsScript.name_of(str(id)), String(AchievementsScript.def_of(str(id)).get("desc", "")), 4.0)
		EventSfx.play(get_tree(), &"mission_success")


func _exit_tree() -> void:
	LimboScript.reset()
	if RenderingServer.frame_pre_draw.is_connected(_on_frame_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_on_frame_pre_draw)
	_record_run_end_once()


func _record_run_end_once() -> void:
	if showcase:
		return
	if GameManager.run_record_suppressed:
		_record_log_once("end ATLANDI: host devri (run_record_suppressed)")
		return
	if _run_end_recorded:
		return
	if GameManager.run_elapsed() < 30.0:
		_record_log_once("end ATLANDI: koşu süresi %.0f sn < 30 sn" % GameManager.run_elapsed())
		return
	_run_end_recorded = true
	_record_run("end")


func _on_keys_granted(map_id: String, count: int) -> void:
	var n: Control = _show_notice("key", "+%d %s" % [count, KeyIconScript.display_name(map_id)], "", 4.0)
	n.set("icon_tex", KeyIconScript.texture(map_id))
	EventSfx.play(get_tree(), &"crystal_collect")


func _on_victory_reached(_elapsed: float) -> void:
	if _victory_overlay and is_instance_valid(_victory_overlay):
		return
	EventSfx.play(get_tree(), &"mission_success")
	CameraShakeScript.add(0.9)
	_hide_active_notices()
	_record_run("victory")
	var is_host_or_solo: bool = not NetworkManager.net_active(self) or NetworkManager.is_host
	_victory_overlay = CanvasLayer.new()
	_victory_overlay.set_script(VictoryOverlayScript)
	_victory_overlay.call("setup", _run_summary(true), is_host_or_solo, not NetworkManager.net_active(self))
	_victory_overlay.connect("continue_pressed", _on_victory_continue_pressed)
	_victory_overlay.connect("menu_pressed", _on_death_overlay_menu_pressed)
	add_child(_victory_overlay)
	_victory_overlay.call("set_results", _run_results)
	if NetworkManager.net_active(self):
		_broadcast_local_match_stats()
	else:
		_record_local_match_stats()
	_refresh_match_stats_ui()


func _on_victory_continue_pressed() -> void:
	var spawner: Node = get_node_or_null("EnemySpawner")
	if spawner == null or not spawner.has_method("begin_endless") or not spawner.begin_endless():
		if _victory_overlay and is_instance_valid(_victory_overlay) and _victory_overlay.has_method("unlock_continue"):
			_victory_overlay.call("unlock_continue")


func _on_endless_started() -> void:
	if _victory_overlay and is_instance_valid(_victory_overlay):
		_victory_overlay.queue_free()
		_victory_overlay = null
	if MapProfilesScript.castle_mode():
		_show_banner_notice("ok", "KALE YIKILDI", "Kademeler güçlenerek sürüyor.", 5.0)
		return
	var started_text: String = "Her kat yaratıklar güçlenir"
	started_text += ", 3 katta bir boss dalgası gelir." if GameManager.endless_has_boss_waves() else "."
	_show_banner_notice("ok", "SONSUZ MOD BAŞLADI", started_text, 5.0)
	_update_endless_label()
	BalanceLogScript.note_layer(1, player)


func _on_endless_layer_reached(layer: int) -> void:
	var text: String = "Yaratıklar güçlendi."
	var head: String = Loc.t("SONSUZ KAT %d") % layer
	if GameManager.endless_has_boss_waves() and EndlessMathScript.is_boss_wave_layer(layer):
		text += " Bu katta BOSS DALGASI var!"
		if GameNoticeScript.compact:
			head += " - BOSS DALGASI"
	_show_banner_notice("tier", head, text, 4.0)
	_update_endless_label()
	BalanceLogScript.note_layer(layer, player)
	_note_run_progress()


func _top_center_label() -> Label:
	if _endless_label == null or not is_instance_valid(_endless_label):
		var layer := CanvasLayer.new()
		layer.name = "EndlessLabelLayer"
		layer.layer = 41
		add_child(layer)
		_endless_label = Label.new()
		_endless_label.name = "EndlessLabel"
		_endless_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_endless_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_endless_label.offset_top = 6
		_endless_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_endless_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIKit.style_label(_endless_label, UIKit.FS_BODY, ChatHudTheme.TEXT, 6)
		layer.add_child(_endless_label)
	return _endless_label


func _update_endless_label() -> void:
	if not GameManager.endless_active:
		if _endless_label and is_instance_valid(_endless_label):
			_endless_label.visible = false
		return
	_top_center_label()
	var text: String = Loc.t("SONSUZ MOD - KAT %d") % GameManager.endless_layer
	if GameManager.endless_has_boss_waves() and EndlessMathScript.is_boss_wave_layer(GameManager.endless_layer):
		text += " - BOSS DALGASI"
	_endless_label.text = text
	_endless_label.visible = true


func _on_merchant_departed() -> void:
	_show_notice("merchant", "Seyyar Satıcı ayrıldı")
	EventSfx.play(get_tree(), &"merchant_leave")
	var minimap: Node = hud.get_node_or_null("MinimapControl")
	if minimap and minimap.has_method("set_merchant_marker"):
		minimap.set_merchant_marker(Vector2.ZERO, false)
	if _merchant_arrow and is_instance_valid(_merchant_arrow):
		_merchant_arrow.set_target_active(Vector2.ZERO, false)


func _on_world_event_catchup(mission_id: int, kind: String, label: String, pos: Vector2, radius: float, remaining: float, extra: Dictionary,
		progress: float, target: float, collected: Array) -> void:
	if _world_event_visuals.has(mission_id):
		return
	_world_event_kind_by_id[mission_id] = kind
	_world_event_label_by_id[mission_id] = label
	_on_world_event_started(mission_id, kind, pos, radius, remaining, extra, true)
	_on_world_event_progress(mission_id, progress, target)
	for idx in collected:
		_on_world_event_item_collected(mission_id, int(idx))


func _on_world_event_started(mission_id: int, kind: String, pos: Vector2, _radius: float, duration: float, extra: Dictionary, quiet: bool = false) -> void:
	var label: String = String(_world_event_label_by_id.get(mission_id, WorldEventManager.label_for(kind)))
	_world_event_kind_by_id[mission_id] = kind
	_world_event_label_by_id[mission_id] = label
	if not quiet:
		EventSfx.play(get_tree(), &"mission_start")
		_show_notice("start", Loc.t("%s BAŞLADI") % label, String(MISSION_DESCRIPTIONS.get(kind, "")), MISSION_TOAST_SECONDS)
	if not NO_SINGLE_LOCATION_KINDS.has(kind):
		var minimap: Node = hud.get_node_or_null("MinimapControl")
		if minimap and minimap.has_method("set_mission_marker"):
			minimap.set_mission_marker(mission_id, pos, Color(1.0, 0.4, 0.3), "!")
	if _world_event_banner and is_instance_valid(_world_event_banner):
		_world_event_banner.upsert(mission_id, label)
		_world_event_banner.set_countdown(mission_id, duration)
		if kind == "collect":
			_world_event_banner.set_count_mode(mission_id, true)
			_world_event_banner.set_progress(mission_id, 0.0, float(extra.get("collect_target", 0)))
		if not NO_SINGLE_LOCATION_KINDS.has(kind):
			_world_event_banner.set_target(mission_id, pos, _radius)
	var visuals: Dictionary = {"kind": kind}
	match kind:
		"capture_point", "secure_area":
			var zone: Node2D = MissionZoneScript.new()
			get_tree().current_scene.add_child(zone)
			zone.global_position = pos
			zone.setup(kind, _radius)
			visuals["zone"] = zone
		"collect":
			var items: Array = []
			var positions: PackedVector2Array = extra.get("items", PackedVector2Array())
			for i in range(positions.size()):
				var item: Area2D = MissionCollectItemScript.new()
				get_tree().current_scene.add_child(item)
				item.global_position = positions[i]
				item.mission_id = mission_id
				item.item_index = i
				items.append(item)
			visuals["items"] = items
			var mm: Node = hud.get_node_or_null("MinimapControl")
			if mm and mm.has_method("set_collect_dots"):
				mm.call("set_collect_dots", mission_id, positions)
		"defend_tree":
			if NetworkManager.net_active(self) and not NetworkManager.is_host:
				var tree: Node2D = MissionTreeScript.new()
				get_tree().current_scene.add_child(tree)
				tree.global_position = pos
				tree.setup(1, false)
				visuals["tree"] = tree
				GameManager.defend_tree_ref = tree
				visuals["tree_max_health"] = extra.get("max_health", 3000.0)
				visuals["tree_max_shield"] = extra.get("max_shield", 800.0)
			else:
				visuals["tree"] = GameManager.defend_tree_ref
		"kill_your_copy":
			if NetworkManager.net_active(self) and not NetworkManager.is_host:
				var copies: Array = []
				var copy_meta: Array = extra.get("copies", [])
				for i in range(copy_meta.size()):
					var m: Dictionary = copy_meta[i]
					var copy: CharacterBody2D = MissionPlayerCopyScript.new()
					get_tree().current_scene.add_child(copy)
					copy.global_position = m.get("pos", Vector2.ZERO)
					copy.setup(mission_id, i, int(m.get("char_id", 1)), float(m.get("max_hp", 100.0)),
						float(m.get("max_shield", 0.0)), Characters.BASE_MOVE_SPEED, 0.0, false)
					copy.set_weapon_keys(m.get("weapons", []))
					copies.append(copy)
				visuals["copies"] = copies
		"wandering_light":
			var light: Node2D = MissionLightScript.new()
			get_tree().current_scene.add_child(light)
			var harita: Node = get_tree().current_scene.get_node_or_null("Harita")
			if harita:
				get_tree().current_scene.move_child(light, harita.get_index() + 1)
			light.call("setup", mission_id, extra.get("route", PackedVector2Array([pos, pos])),
					float(extra.get("light_radius", 150.0)), float(extra.get("dark_outer", 620.0)))
			visuals["light"] = light
			visuals["follow"] = light
	if MISSION_TARGET_SCRIPTS.has(kind):
		var targets: Array = _mission_targets_for(mission_id, kind, extra)
		visuals["targets"] = targets
		if kind == "treasure_runner" and not targets.is_empty():
			visuals["follow"] = targets[0]
	if kind == "break_ritual":
		var altar: Node2D = MissionRitualAltarScript.new()
		get_tree().current_scene.add_child(altar)
		altar.global_position = pos
		altar.call("setup", mission_id, duration)
		visuals["altar"] = altar
	_world_event_visuals[mission_id] = visuals


func _mission_targets_for(mission_id: int, kind: String, extra: Dictionary) -> Array:
	var out: Array = []
	if not (NetworkManager.net_active(self) and not NetworkManager.is_host):
		for n: Node in get_tree().get_nodes_in_group("mission_targets"):
			if is_instance_valid(n) and int(n.get("mission_id")) == mission_id:
				out.append(n)
		return out
	var script: GDScript = MISSION_TARGET_SCRIPTS[kind]
	var metas: Array = extra.get("targets", [])
	for i in range(metas.size()):
		var m: Dictionary = metas[i]
		if bool(m.get("dead", false)):
			continue
		var t: Node2D = script.new()
		get_tree().current_scene.add_child(t)
		t.global_position = m.get("pos", Vector2.ZERO)
		t.call("setup", mission_id, i, float(m.get("hp", 100.0)), float(m.get("sh", 0.0)), false)
		if m.has("hp_ratio"):
			t.set("health", float(t.get("max_health")) * clampf(float(m["hp_ratio"]), 0.0, 1.0))
			t.call("_refresh_bar")
		out.append(t)
	return out


func _update_mission_followers(delta: float) -> void:
	_mission_follow_acc += delta
	if _mission_follow_acc < MISSION_FOLLOW_INTERVAL or _world_event_visuals.is_empty():
		return
	_mission_follow_acc = 0.0
	var minimap: Node = hud.get_node_or_null("MinimapControl") if hud else null
	for mid: int in _world_event_visuals.keys():
		var f: Variant = (_world_event_visuals[mid] as Dictionary).get("follow")
		if f == null or not is_instance_valid(f) or (f as Node).get("is_dead") == true:
			continue
		var p: Vector2 = (f as Node2D).global_position
		if minimap and minimap.has_method("set_mission_marker"):
			minimap.set_mission_marker(mid, p, Color(1.0, 0.4, 0.3), "!")
		if _world_event_banner and is_instance_valid(_world_event_banner):
			_world_event_banner.set_target(mid, p, 120.0)


func _on_world_event_progress(mission_id: int, value: float, target: float) -> void:
	if _world_event_banner and is_instance_valid(_world_event_banner):
		_world_event_banner.set_progress(mission_id, value, target)
	var visuals: Dictionary = _world_event_visuals.get(mission_id, {})
	match visuals.get("kind"):
		"capture_point", "secure_area":
			var zone: Node = visuals.get("zone")
			if zone and is_instance_valid(zone):
				zone.call("set_progress", value, target)
		"defend_tree":
			var tree: Node = visuals.get("tree")
			if tree and is_instance_valid(tree) and NetworkManager.net_active(self) and not NetworkManager.is_host:
				tree.call("apply_synced_health", value, target)
		"wandering_light":
			var light: Node = visuals.get("light")
			if light and is_instance_valid(light):
				light.call("set_progress", value, target)


func _on_world_event_item_collected(mission_id: int, item_index: int) -> void:
	var visuals: Dictionary = _world_event_visuals.get(mission_id, {})
	var items: Array = visuals.get("items", [])
	if item_index >= 0 and item_index < items.size() and is_instance_valid(items[item_index]):
		items[item_index].call("mark_collected")
	var mm: Node = hud.get_node_or_null("MinimapControl")
	if mm and mm.has_method("remove_collect_dot"):
		mm.call("remove_collect_dot", mission_id, item_index)


func _on_world_event_completed(mission_id: int, kind: String, success: bool) -> void:
	var label: String = String(_world_event_label_by_id.get(mission_id, kind))
	var fail_title: String = Loc.t("%s süresi doldu") % label
	var fail_body: String = "Görev iptal edildi."
	if not success and MISSION_FAIL_TEXTS.has(kind):
		fail_title = Loc.t(str(MISSION_FAIL_TEXTS[kind][0])) % label
		fail_body = str(MISSION_FAIL_TEXTS[kind][1])
	if success:
		MissionCompleteWindowScript.open(self, label)
	else:
		_show_notice("fail", fail_title, fail_body, MISSION_TOAST_SECONDS)
	EventSfx.play(get_tree(), &"mission_success" if success else &"mission_fail")
	_clear_world_event(mission_id, success)


func _clear_world_event(mission_id: int, success: bool = false) -> void:
	_world_event_kind_by_id.erase(mission_id)
	_world_event_label_by_id.erase(mission_id)
	var minimap: Node = hud.get_node_or_null("MinimapControl")
	if minimap and minimap.has_method("clear_mission_marker"):
		minimap.clear_mission_marker(mission_id)
	if minimap and minimap.has_method("clear_collect_dots"):
		minimap.call("clear_collect_dots", mission_id)
	if _world_event_banner and is_instance_valid(_world_event_banner):
		_world_event_banner.remove(mission_id)
	var visuals: Dictionary = _world_event_visuals.get(mission_id, {})
	for item in visuals.get("items", []):
		if is_instance_valid(item) and not item.is_queued_for_deletion():
			(item as Node).queue_free()
	var zone: Node = visuals.get("zone")
	if zone and is_instance_valid(zone):
		zone.queue_free()
	var tree: Node = visuals.get("tree")
	if tree and is_instance_valid(tree) and NetworkManager.net_active(self) and not NetworkManager.is_host:
		tree.queue_free()
	for copy in visuals.get("copies", []):
		if is_instance_valid(copy) and NetworkManager.net_active(self) and not NetworkManager.is_host:
			copy.queue_free()
	for t in visuals.get("targets", []):
		if is_instance_valid(t) and t.get("is_dead") != true and NetworkManager.net_active(self) and not NetworkManager.is_host:
			t.call("vanish")
	var altar: Node = visuals.get("altar")
	if altar and is_instance_valid(altar):
		altar.call("finish", success)
	var light: Node = visuals.get("light")
	if light and is_instance_valid(light):
		light.queue_free()
	_world_event_visuals.erase(mission_id)


func _on_player_died() -> void:
	if NetworkManager.net_active(self):
		_show_death_overlay(false)
		NetworkManager.report_self_permanently_dead()
		return
	GameManager.is_game_over = true
	_record_local_match_stats()
	if _start_final_scene():
		return
	_show_death_overlay(true)


var _final_scene: Node = null


func is_final_scene_playing() -> bool:
	return is_instance_valid(_final_scene) and not bool(_final_scene.call("is_done"))


func _start_final_scene() -> bool:
	if is_final_scene_playing():
		return true
	if is_instance_valid(_final_scene) or GameModeScript.is_pvp_for(self) or GameManager.run_surrendered or GameManager.babaanne_dead:
		return false
	var house: Node = get_node_or_null("HouseInterior")
	if house == null or not house.has_method("start_raid_cinematic"):
		return false
	var cin: Node = house.call("start_raid_cinematic")
	if cin == null:
		return false
	_final_scene = cin
	_end_spectate_mode()
	if _death_overlay_layer and is_instance_valid(_death_overlay_layer):
		_death_overlay_layer.visible = false
	cin.connect("finished", _on_final_scene_done, CONNECT_ONE_SHOT)
	return true


func _on_final_scene_done() -> void:
	if _death_overlay_layer and is_instance_valid(_death_overlay_layer):
		_death_overlay_layer.visible = true
	_show_death_overlay(true)


func end_run_granny_dead() -> void:
	if GameManager.is_game_over:
		return
	if NetworkManager.net_active(self):
		NetworkManager.host_force_game_over()
		return
	GameManager.is_game_over = true
	_record_local_match_stats()
	_show_death_overlay(true)


func _record_local_match_stats() -> void:
	if not is_instance_valid(player):
		return
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	var my_name: String = NetworkManager.local_player_name if NetworkManager.net_active(self) else "Sen"
	_match_stats_by_peer[my_id] = {"name": my_name, "dealt": player.match_damage_dealt, "taken": player.match_damage_taken, "kills": GameManager.run_kills}
	_match_detail_by_peer[my_id] = MatchReportScript.build_local(player)
	_refresh_match_stats_ui()


func _broadcast_local_match_stats() -> void:
	if not is_instance_valid(player):
		return
	NetworkManager.sync_match_stats.rpc(multiplayer.get_unique_id(), NetworkManager.local_player_name, player.match_damage_dealt, player.match_damage_taken, GameManager.run_kills)
	NetworkManager.sync_match_detail.rpc(multiplayer.get_unique_id(), MatchReportScript.build_local(player))


func _on_match_stats_received(peer_id: int, player_name: String, damage_dealt: float, damage_taken: float, kills: int) -> void:
	_match_stats_by_peer[peer_id] = {"name": player_name, "dealt": damage_dealt, "taken": damage_taken, "kills": kills}
	_refresh_match_stats_ui()


func _on_match_detail_received(peer_id: int, report: Dictionary) -> void:
	if report.is_empty():
		return
	_match_detail_by_peer[peer_id] = report
	_refresh_match_stats_ui()


func _on_chat_message_received(peer_id: int, player_name: String, text: String) -> void:
	if hud and hud.has_method("append_chat_message"):
		var st: Array = chat_sender_style(peer_id)
		hud.append_chat_message(player_name, text, int(st[0]), st[1])
	var my_id: int = multiplayer.get_unique_id() if NetworkManager.net_active(self) else 0
	if not NetworkManager.net_active(self) or peer_id == my_id:
		if is_instance_valid(player) and player.has_method("show_chat_bubble"):
			player.show_chat_bubble(text)
	else:
		EventSfx.play(get_tree(), &"chat")
		var rp: RemotePlayer = _get_remote_player(peer_id)
		if rp and is_instance_valid(rp) and rp.has_method("show_chat_bubble"):
			rp.show_chat_bubble(text)


const ChatMenuKit := preload("res://scripts/menu_dark_kit.gd")
const ChatHudTheme := preload("res://scripts/hud_theme.gd")


func chat_sender_style(peer_id: int) -> Array:
	var mp: bool = NetworkManager.net_active(self)
	var my_id: int = multiplayer.get_unique_id() if mp else 0
	if not mp or peer_id == my_id or peer_id == 0:
		var ids0: Array = NetworkManager.lobby_players.keys()
		ids0.sort()
		var i0: int = ids0.find(my_id) if mp else 0
		return [GameManager.selected_char_id, ChatMenuKit.player_color(maxi(i0, 0))]
	var cid: int = -1
	var rp: RemotePlayer = _get_remote_player(peer_id)
	if rp and is_instance_valid(rp):
		cid = rp.char_id
	elif NetworkManager.lobby_players.has(peer_id):
		cid = int(NetworkManager.lobby_players[peer_id].get("char_id", -1))
	var ids: Array = NetworkManager.lobby_players.keys()
	ids.sort()
	var idx: int = ids.find(peer_id)
	return [cid, ChatMenuKit.player_color(idx) if idx >= 0 else ChatHudTheme.ACCENT]


func _on_gold_gift_announced(from_peer: int, to_peer: int, amount: int) -> void:
	if not hud or not hud.has_method("append_chat_gift"):
		return
	var fs: Array = chat_sender_style(from_peer)
	var ts: Array = chat_sender_style(to_peer)
	hud.append_chat_gift(_chat_peer_name(from_peer), fs[1], _chat_peer_name(to_peer), ts[1], amount)


func _chat_peer_name(peer_id: int) -> String:
	if NetworkManager.lobby_players.has(peer_id):
		var n: String = str(NetworkManager.lobby_players[peer_id].get("name", ""))
		if n != "":
			return n
	var rp: RemotePlayer = _get_remote_player(peer_id)
	if rp and is_instance_valid(rp):
		return rp.player_name
	if NetworkManager.net_active(self) and peer_id == multiplayer.get_unique_id():
		return NetworkManager.local_player_name
	return "?"


func _on_debug_action_announced(player_name: String, text: String) -> void:
	var line: String = Loc.t("[DEBUG] %s: %s") % [player_name, text]
	_show_banner_notice("fail", "DEBUG MODU UYARISI", line, 4.0)
	EventSfx.play(get_tree(), &"chat")
	if hud and hud.has_method("append_chat_system"):
		hud.append_chat_system("DEBUG", "%s: %s" % [player_name, text])


func _refresh_match_stats_ui() -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if _victory_overlay and is_instance_valid(_victory_overlay):
		_victory_overlay.call("refresh_stats", _match_stats_by_peer, _match_stats_char_ids(my_id), my_id, _match_detail_by_peer)
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return
	var board: Control = _death_overlay_layer.get_node_or_null("Window/VBox/StatsBox/Board")
	if not board:
		return
	board.call("set_team", _match_stats_by_peer, _match_stats_char_ids(my_id), my_id, _match_detail_by_peer)


func _match_stats_char_ids(my_id: int) -> Dictionary:
	var out: Dictionary = {my_id: GameManager.selected_char_id}
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and "char_id" in rp:
			out[int(rp.get("peer_id"))] = int(rp.get("char_id"))
	return out


func _set_board_page(p: int) -> void:
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return
	var board: Control = _death_overlay_layer.get_node_or_null("Window/VBox/StatsBox/Board")
	if board:
		board.call("set_page", p)
	_style_board_tabs()


func _style_board_tabs() -> void:
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return
	var tabs: Node = _death_overlay_layer.get_node_or_null("Window/VBox/StatsBox/BoardTabs")
	var board: Control = _death_overlay_layer.get_node_or_null("Window/VBox/StatsBox/Board")
	if tabs == null or board == null or not tabs.has_meta(&"kit"):
		return
	var kit = tabs.get_meta(&"kit")
	var cur: int = int(board.get("page"))
	for tb: Node in tabs.get_children():
		if tb is Button:
			kit.btn_style(tb, "primary" if int(tb.get_meta(&"page", -1)) == cur else "ghost")
			(tb as Button).add_theme_font_size_override("font_size", UIKit.FS_BODY)


func _refresh_death_summary() -> void:
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return
	var board: Control = _death_overlay_layer.get_node_or_null("Window/VBox/StatsBox/Board")
	if not board:
		return
	board.call("set_summary", _run_summary(false), _run_results)


func _on_death_overlay_menu_pressed() -> void:
	if _leaving_to_menu:
		return
	_leaving_to_menu = true
	await NetworkManager.flush_balance_before_leave()
	get_tree().paused = false
	if NetworkManager.net_active(self):
		if NetworkManager.is_host:
			NetworkManager.close_room()
		else:
			NetworkManager.disconnect_from_room(false)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_death_overlay_restart_pressed() -> void:
	if NetworkManager.net_active(self):
		if not NetworkManager.is_host or NetworkManager.restart_vote_pending:
			return
		NetworkManager.request_restart_vote()
		get_tree().paused = true
		if _death_overlay_restart_btn and is_instance_valid(_death_overlay_restart_btn):
			_death_overlay_restart_btn.disabled = true
			_death_overlay_restart_btn.text = "Onay bekleniyor..."
		return
	get_tree().paused = false
	GameManager.reset()
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")


func _on_game_over_synced() -> void:
	if GameModeScript.is_pvp_for(self) and is_instance_valid(player):
		if player.has_method("clear_input_state"):
			player.call("clear_input_state")
		player.set_menu_input_locked(true)
	_broadcast_local_match_stats()
	if _start_final_scene():
		return
	_show_death_overlay(true)


func _on_surrender_passed() -> void:
	if pause_menu_instance and is_instance_valid(pause_menu_instance):
		pause_menu_instance.queue_free()
		pause_menu_instance = null
	if not NetworkManager.net_active(self):
		get_tree().paused = false
	if is_instance_valid(player):
		if player.has_method("clear_input_state"):
			player.call("clear_input_state")
		player.set_menu_input_locked(true)
	if NetworkManager.net_active(self):
		_broadcast_local_match_stats()
	else:
		_record_local_match_stats()
	_show_death_overlay(true)


func _on_surrender_vote_started(initiator: int) -> void:
	if hud and hud.has_method("append_chat_system"):
		var keys: String = "" if MobileUI.enabled else Loc.t(" (F1 evet / F2 hayır)")
		hud.append_chat_system("TESLİM", Loc.t("%s teslim oylaması başlattı.") % _chat_peer_name(initiator) + keys)
	EventSfx.play(get_tree(), &"chat")


func _on_surrender_vote_ended(passed: bool, yes_count: int, total: int) -> void:
	if passed or total <= 0:
		return
	if hud and hud.has_method("append_chat_system"):
		hud.append_chat_system("TESLİM", Loc.t("Teslim oylaması geçmedi (%d/%d evet).") % [yes_count, total])


func _show_death_overlay(is_final: bool) -> void:
	if GameManager.is_game_over:
		is_final = true
	if is_final and _active_level_up_screen != null and is_instance_valid(_active_level_up_screen) \
			and _active_level_up_screen.has_method("is_blocking") and not bool(_active_level_up_screen.call("is_blocking")):
		_active_level_up_screen.queue_free()
		_active_level_up_screen = null
		_pending_level_ups = 0
	if is_final and not _game_over_sfx_played:
		_game_over_sfx_played = true
		EventSfx.play(get_tree(), &"game_over")
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		_death_overlay_layer = CanvasLayer.new()
		_death_overlay_layer.layer = 95
		_death_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		_death_overlay_layer.add_to_group(&"gamepad_modal")
		add_child(_death_overlay_layer)

		var dim := ColorRect.new()
		dim.name = "Dim"
		dim.color = Color(0.02, 0.02, 0.03, 0.32)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_death_overlay_layer.add_child(dim)

		var kit = ShopDarkKitScript.new(ShopDarkKitScript.PAL_SLATE)
		var window := PanelContainer.new()
		window.name = "Window"
		window.theme = kit.theme()
		var win_style = kit.sb(kit.c("panel"), kit.c("line_hi"), 3, 8)
		win_style.shadow_color = Color(0, 0, 0, 0.45)
		win_style.shadow_size = 14
		win_style.shadow_offset = Vector2(0, 8)
		win_style.content_margin_left = 40
		win_style.content_margin_right = 40
		win_style.content_margin_top = 64
		win_style.content_margin_bottom = 28
		window.add_theme_stylebox_override("panel", win_style)
		window.custom_minimum_size = Vector2(760, 0)
		window.set_anchors_preset(Control.PRESET_CENTER_TOP)
		window.offset_top = DEATH_WINDOW_TOP
		window.offset_left = -380
		window.offset_right = 380
		window.grow_horizontal = Control.GROW_DIRECTION_BOTH
		window.resized.connect(_fit_death_window)
		_death_overlay_layer.add_child(window)

		var box := VBoxContainer.new()
		box.name = "VBox"
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 12)
		window.add_child(box)

		var medallion: Control = GameOverBoardScript.Medallion.new()
		medallion.name = "Medallion"
		medallion.lift = 60.0
		box.add_child(medallion)

		var title := Label.new()
		title.name = "Title"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		WoodFontScript.apply_label(title, "red")
		box.add_child(title)

		var sub := Label.new()
		sub.name = "Subtitle"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD
		UIKit.style_label(sub, UIKit.FS_BODY, kit.c("dim"), 0)
		sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		sub.add_theme_constant_override("shadow_offset_x", 3)
		sub.add_theme_constant_override("shadow_offset_y", 3)
		box.add_child(sub)

		var spectate_row := HBoxContainer.new()
		spectate_row.name = "SpectateRow"
		spectate_row.alignment = BoxContainer.ALIGNMENT_CENTER
		spectate_row.add_theme_constant_override("separation", 14)
		box.add_child(spectate_row)

		var prev_btn := Button.new()
		prev_btn.name = "PrevButton"
		prev_btn.text = "< Önceki"
		prev_btn.custom_minimum_size = Vector2(0, 44)
		prev_btn.add_theme_font_size_override("font_size", UIKit.FS_BODY)
		prev_btn.pressed.connect(_on_spectate_prev_pressed)
		spectate_row.add_child(prev_btn)

		var spectate_label := Label.new()
		spectate_label.name = "SpectateLabel"
		spectate_label.custom_minimum_size = Vector2(220, 0)
		spectate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIKit.style_label(spectate_label, UIKit.FS_BODY, kit.c("accent"), 0)
		spectate_row.add_child(spectate_label)

		var next_btn := Button.new()
		next_btn.name = "NextButton"
		next_btn.text = "Sonraki >"
		next_btn.custom_minimum_size = Vector2(0, 44)
		next_btn.add_theme_font_size_override("font_size", UIKit.FS_BODY)
		next_btn.pressed.connect(_on_spectate_next_pressed)
		spectate_row.add_child(next_btn)

		var hide_btn := Button.new()
		hide_btn.name = "HideWindowButton"
		hide_btn.text = "Pencereyi Gizle"
		hide_btn.custom_minimum_size = Vector2(0, 44)
		hide_btn.add_theme_font_size_override("font_size", UIKit.FS_BODY)
		hide_btn.pressed.connect(_set_death_window_compact.bind(true))
		spectate_row.add_child(hide_btn)
		if MobileUI.enabled:
			hide_btn.visible = false

		var stats_box := VBoxContainer.new()
		stats_box.name = "StatsBox"
		stats_box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(stats_box)

		var tabs := HBoxContainer.new()
		tabs.name = "BoardTabs"
		tabs.alignment = BoxContainer.ALIGNMENT_CENTER
		tabs.add_theme_constant_override("separation", 12)
		tabs.set_meta(&"kit", kit)
		stats_box.add_child(tabs)
		for spec: Array in [["SummaryTab", "Özet", GameOverBoardScript.PAGE_SUMMARY], ["ScoreTab", "Skor Tablosu", GameOverBoardScript.PAGE_SCORE],
				["DamageTab", "Hasar", GameOverBoardScript.PAGE_DAMAGE], ["GearTab", "Donanım", GameOverBoardScript.PAGE_GEAR]]:
			var tb := Button.new()
			tb.name = spec[0]
			tb.text = spec[1]
			tb.custom_minimum_size = Vector2(300, 56)
			tb.set_meta(&"page", spec[2])
			tb.pressed.connect(_set_board_page.bind(int(spec[2])))
			tabs.add_child(tb)

		var board: Control = GameOverBoardScript.new()
		board.name = "Board"
		stats_box.add_child(board)

		var death_btn_row := HBoxContainer.new()
		death_btn_row.name = "DeathButtonRow"
		death_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		death_btn_row.add_theme_constant_override("separation", 16)
		box.add_child(death_btn_row)

		_death_overlay_restart_btn = Button.new()
		_death_overlay_restart_btn.name = "RestartButton"
		_death_overlay_restart_btn.text = "Yeniden Başla"
		_death_overlay_restart_btn.custom_minimum_size = Vector2(380, 64)
		_death_overlay_restart_btn.pressed.connect(_on_death_overlay_restart_pressed)
		if NetworkManager.net_active(self) and not NetworkManager.is_host:
			_death_overlay_restart_btn.visible = false
		death_btn_row.add_child(_death_overlay_restart_btn)

		var menu_btn := Button.new()
		menu_btn.name = "BackToMenuButton"
		menu_btn.text = "Ana Menüye Dön"
		menu_btn.custom_minimum_size = Vector2(380, 64)
		menu_btn.pressed.connect(_on_death_overlay_menu_pressed)
		death_btn_row.add_child(menu_btn)

		UISound.connect_all_buttons(_death_overlay_layer)
		UISound.apply_wood_buttons(_death_overlay_layer)
		kit.btn_style(_death_overlay_restart_btn, "primary")
		kit.btn_style(menu_btn, "ghost")
		kit.btn_style(prev_btn, "ghost")
		kit.btn_style(next_btn, "ghost")
		kit.btn_style(hide_btn, "ghost")
		_style_board_tabs()
		_build_death_compact_bar()
		_death_overlay_restart_btn.add_theme_font_size_override("font_size", UIKit.FS_BODY)
		menu_btn.add_theme_font_size_override("font_size", UIKit.FS_BODY)

		_death_overlay_label = title

	var title_lbl: Label = _death_overlay_layer.get_node_or_null("Window/VBox/Title")
	var sub_lbl: Label = _death_overlay_layer.get_node_or_null("Window/VBox/Subtitle")
	var spectate_row_node: HBoxContainer = _death_overlay_layer.get_node_or_null("Window/VBox/SpectateRow")
	var stats_box_node: VBoxContainer = _death_overlay_layer.get_node_or_null("Window/VBox/StatsBox")
	if stats_box_node:
		stats_box_node.visible = is_final
	if is_final:
		if not _run_end_recorded:
			_run_end_recorded = true
			_record_run("end")
		_refresh_death_summary()
		_refresh_match_stats_ui()
		if title_lbl:
			title_lbl.text = "TESLİM OLUNDU" if GameManager.run_surrendered else "OYUN BİTTİ"
			if GameModeScript.is_pvp_for(self) and PvpNetScript.winner_team != -1:
				title_lbl.text = _pvp_result_title()
		if sub_lbl:
			sub_lbl.text = "Tüm takım elendi." if NetworkManager.net_active(self) else "Öldün."
			if GameManager.babaanne_dead:
				sub_lbl.text = "Babaanne öldü, bebek kaçırıldı." if GameManager.bebek_kacirildi else "Babaanne öldü."
			if GameModeScript.is_pvp_for(self) and PvpNetScript.winner_team != -1:
				sub_lbl.text = _pvp_result_subtitle()
			if GameManager.run_surrendered:
				sub_lbl.text = "Takım oybirliğiyle teslim oldu." if NetworkManager.net_active(self) else "Teslim oldun."
			if MapProfilesScript.castle_mode():
				sub_lbl.text += (Loc.t(" %d. kademeye kadar dayandınız.") if NetworkManager.net_active(self) else Loc.t(" %d. kademeye kadar dayandın.")) % GameManager.castle_wave
			elif GameManager.endless_active:
				sub_lbl.text += Loc.t(" Sonsuz Kat %d'e kadar dayandınız.") % GameManager.endless_layer if NetworkManager.net_active(self) \
						else Loc.t(" Sonsuz Kat %d'e kadar dayandın.") % GameManager.endless_layer
		if spectate_row_node:
			spectate_row_node.visible = false
		_set_death_window_compact(false)
		_end_spectate_mode()
		var dim_node: ColorRect = _death_overlay_layer.get_node_or_null("Dim")
		if dim_node and dim_node.material == null:
			dim_node.material = GameOverBoardScript.vignette_material()
		_hide_hud_for_game_over()
	else:
		if title_lbl:
			title_lbl.text = "SEN ÖLDÜN"
		if sub_lbl:
			sub_lbl.text = "İzleyicisin - takım arkadaşların hâlâ hayatta. Herkes elenirse oyun burada biter."
		if spectate_row_node:
			spectate_row_node.visible = true
		_begin_spectate_mode()
	_sync_death_window_with_limbo()
	if MobileUI.enabled:
		_show_phone_death_view(is_final)


func _pvp_result_title() -> String:
	var w: int = PvpNetScript.winner_team
	if w < 0:
		return "BERABERE"
	return "KAZANDINIZ" if w == TeamsScript.local_team() else "KAYBETTİNİZ"


func _pvp_result_subtitle() -> String:
	var w: int = PvpNetScript.winner_team
	if w < 0:
		return "İki takım aynı anda elendi."
	var own: bool = w == TeamsScript.local_team()
	match PvpNetScript.end_reason:
		"boss":
			return "Haritanın son bossunu takımınız yıktı." if own else "Rakip takım haritanın son bossunu yıktı."
		"surrender":
			return "Rakip takım teslim oldu." if own else "Takımınız teslim oldu."
		"left":
			return "Rakip takım oyundan ayrıldı." if own else "Takımınız oyundan ayrıldı."
	return "Rakip takım elendi." if own else "Takımınız elendi."


func _show_phone_death_view(is_final: bool) -> void:
	var win: Control = _death_overlay_layer.get_node_or_null("Window")
	if win:
		win.visible = false
	var ph: Control = _death_overlay_layer.get_node_or_null("PhoneGameOver")
	if ph == null:
		ph = PhoneGameOverScript.new()
		ph.set("pc_window", win)
		_death_overlay_layer.add_child(ph)
	ph.call("set_final", is_final)


func _fit_death_window() -> void:
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return
	var win: Control = _death_overlay_layer.get_node_or_null("Window")
	if not win:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var s: float = minf(1.0, minf((vp.y - DEATH_WINDOW_TOP - 12.0) / maxf(win.size.y, 1.0), (vp.x - 32.0) / maxf(win.size.x, 1.0)))
	win.pivot_offset = Vector2(win.size.x * 0.5, 0.0)
	win.scale = Vector2(s, s)


func _hide_active_notices() -> void:
	for n in _active_toast_panels:
		if is_instance_valid(n):
			(n as Control).visible = false


func _hide_hud_for_game_over() -> void:
	_hide_active_notices()
	if not hud or not is_instance_valid(hud):
		return
	var chat: Variant = hud.get("_chat_layer")
	for ch: Node in hud.get_children():
		if ch == chat:
			continue
		if ch is CanvasItem or ch is CanvasLayer:
			ch.set("visible", false)


func _begin_spectate_mode() -> void:
	if _spectate_active:
		return
	if not is_instance_valid(player) or not ("death_camera" in player):
		return
	var cam: Camera2D = player.death_camera
	if not cam or not is_instance_valid(cam):
		return
	_spectate_active = true
	_spectate_camera = cam
	_spectate_index = -1
	_advance_spectate_target(1)


func _end_spectate_mode() -> void:
	_spectate_active = false
	_spectate_target = null
	_spectate_camera = null


func _get_living_allies_for_spectate() -> Array:
	var result: Array = []
	for rp: Node in get_tree().get_nodes_in_group("remote_allies"):
		if is_instance_valid(rp) and rp.get("is_dead") != true:
			result.append(rp)
	return result


func _advance_spectate_target(direction: int) -> void:
	var targets: Array = _get_living_allies_for_spectate()
	var label: Label = null
	if _death_overlay_layer and is_instance_valid(_death_overlay_layer):
		label = _death_overlay_layer.get_node_or_null("Window/VBox/SpectateRow/SpectateLabel")
	if targets.is_empty():
		_spectate_target = null
		_spectate_index = -1
		if label:
			label.text = "Hayatta müttefik yok"
		_sync_death_compact_label()
		return
	_spectate_index = wrapi(_spectate_index + direction, 0, targets.size())
	_spectate_target = targets[_spectate_index]
	if label:
		var display_name: String = str(_spectate_target.get("player_name")) if "player_name" in _spectate_target else "Müttefik"
		label.text = Loc.t("İzleniyor: %s") % display_name
	_sync_death_compact_label()


func _build_death_compact_bar() -> void:
	var bar := PanelContainer.new()
	bar.name = "CompactBar"
	bar.theme = UIKit.theme()
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.add_theme_stylebox_override("panel", DownedSpectateScript.bar_style())
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_bottom = -DownedSpectateScript.BOTTOM_OFFSET
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.visible = false
	_death_overlay_layer.add_child(bar)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)
	var prev := _death_compact_button("<", Vector2(56, 56))
	prev.name = "PrevButton"
	prev.pressed.connect(_on_spectate_prev_pressed)
	row.add_child(prev)
	var mid := VBoxContainer.new()
	mid.name = "Mid"
	mid.custom_minimum_size = Vector2(340, 0)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 0)
	row.add_child(mid)
	var hint := Label.new()
	hint.text = "OK TUŞLARIYLA ARKADAŞINI İZLE"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.style_label(hint, DownedSpectateScript.FS_HINT, ChatHudTheme.DIM, 0)
	mid.add_child(hint)
	var nm := Label.new()
	nm.name = "NameLabel"
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.style_label(nm, DownedSpectateScript.FS, ChatHudTheme.ACCENT, 0)
	mid.add_child(nm)
	var next := _death_compact_button(">", Vector2(56, 56))
	next.name = "NextButton"
	next.pressed.connect(_on_spectate_next_pressed)
	row.add_child(next)
	var show_btn := _death_compact_button("Pencereyi Aç", Vector2(0, 56))
	show_btn.name = "ShowWindowButton"
	show_btn.pressed.connect(_set_death_window_compact.bind(false))
	row.add_child(show_btn)
	UISound.connect_all_buttons(bar)


func _death_compact_button(text: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	DownedSpectateScript.style_bar_button(b)
	return b


func _set_death_window_compact(compact: bool) -> void:
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return
	if compact and (GameManager.is_game_over or MobileUI.enabled):
		compact = false
	var win: Control = _death_overlay_layer.get_node_or_null("Window")
	var dim: Control = _death_overlay_layer.get_node_or_null("Dim")
	var bar: Control = _death_overlay_layer.get_node_or_null("CompactBar")
	if bar == null:
		return
	if MobileUI.enabled:
		bar.visible = false
		return
	if win:
		win.visible = not compact
	if dim:
		dim.visible = not compact
	bar.visible = compact
	_sync_death_compact_label()


func is_death_window_compact() -> bool:
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return false
	var bar: Control = _death_overlay_layer.get_node_or_null("CompactBar")
	return bar != null and bar.visible


func _sync_death_compact_label() -> void:
	if not _death_overlay_layer or not is_instance_valid(_death_overlay_layer):
		return
	var src: Label = _death_overlay_layer.get_node_or_null("Window/VBox/SpectateRow/SpectateLabel")
	var dst: Label = _death_overlay_layer.get_node_or_null("CompactBar/Row/Mid/NameLabel")
	if src and dst:
		dst.text = tr(src.text)


func _on_spectate_prev_pressed() -> void:
	_advance_spectate_target(-1)


func _on_spectate_next_pressed() -> void:
	_advance_spectate_target(1)


func _process_spectate_camera(delta: float) -> void:
	if not _spectate_camera or not is_instance_valid(_spectate_camera):
		_end_spectate_mode()
		return
	if not _spectate_target or not is_instance_valid(_spectate_target) or _spectate_target.get("is_dead") == true:
		_advance_spectate_target(1)
		if not _spectate_target:
			return
	CameraMapLimits.spectate_follow(_spectate_camera, _spectate_target.global_position, SPECTATE_CAMERA_FOLLOW_SPEED * delta)
