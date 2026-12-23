extends RefCounted


const DEFAULT_FX_SCENE := {"c": Color(1.0, 0.92, 0.75), "r": 34.0, "e": 0.45}

const NO_GLOW_SCENES := [
	"res://scenes/fx_blood_splatter.tscn",
	"res://scenes/fx_item_crimson_harvest.tscn",
	"res://scenes/fx_hit_blood_1.tscn",
	"res://scenes/fx_hit_blood_2.tscn",
	"res://scenes/fx_hit_blood_3.tscn",
	"res://scenes/fx_death.tscn",
	"res://scenes/fx_korsan_puff_dust.tscn",
	"res://scenes/fx_korsan_puff_smoke.tscn",
	"res://scenes/fx_totem_collapse_dust.tscn",
	"res://scenes/fx_totem_plant_dust.tscn",
	"res://scenes/fx_assasin_stealth.tscn",
	"res://scenes/fx_assasin_slash.tscn",
	"res://scenes/fx_dagger_stab.tscn",
	"res://scenes/fx_pence_slash.tscn",
	"res://scenes/fx_sovalye_slash.tscn",
	"res://scenes/fx_topuz_slash.tscn",
	"res://scenes/fx_topuz_slam_ground.tscn",
	"res://scenes/fx_topuz_slam_top.tscn",
	"res://scenes/fx_topuz_slam_smear.tscn",
	"res://scenes/fx_tirpan_top.tscn",
	"res://scenes/fx_tirpan_trail.tscn",
	"res://scenes/fx_mizrak_line.tscn",
	"res://scenes/fx_mizrak_hit.tscn",
	"res://scenes/fx_mizrak_end.tscn",
	"res://scenes/fx_kalkan_ring.tscn",
	"res://scenes/fx_kalkan_wall.tscn",
	"res://scenes/fx_uzunkilic_slash.tscn",
	"res://scenes/fx_sword_hit.tscn",
	"res://scenes/fx_crossbow_muzzle.tscn",
	"res://scenes/fx_speed_line.tscn",
	"res://scenes/fx_mage_swap.tscn",
	"res://scenes/fx_buyucu_el_hortum.tscn",
	"res://scenes/fx_buyucu_tornado_hit.tscn",
	"res://scenes/fx_oakley_entangle.tscn",
	"res://scenes/fx_hadime_curse_mote.tscn",
	"res://scenes/fx_hadime_levitate.tscn",
	"res://scenes/fx_hadime_nightmare.tscn",
	"res://scenes/fx_hadime_nightmare_burst.tscn",
	"res://scenes/fx_shaman_golem_slam.tscn",
	"res://scenes/fx_evo_blood_burst.tscn",
	"res://scenes/fx_evo_blood_shield.tscn",
	"res://scenes/fx_evo_bat_swoop.tscn",
	"res://scenes/fx_evo_vanish.tscn",
	"res://scenes/fx_evo_shadow_puff.tscn",
	"res://scenes/fx_evo_assasin_evade.tscn",
	"res://scenes/fx_evo_assasin_empower.tscn",
	"res://scenes/fx_frost_chill_status.tscn",
	"res://scenes/fx_petrify.tscn",
	"res://scenes/fx_item_bone_fangs.tscn",
]

const BY_SCENE := {
	"res://scenes/fx_item_time_freeze.tscn": {"c": Color(0.55, 0.85, 1.0), "r": 70.0, "e": 0.9},
	"res://scenes/fx_item_sun_will.tscn": {"c": Color(1.0, 0.78, 0.35), "r": 80.0, "e": 1.0},
	"res://scenes/fx_item_death_threshold.tscn": {"c": Color(0.45, 0.7, 1.0), "r": 56.0, "e": 0.85},
	"res://scenes/fx_item_aegis.tscn": {"c": Color(0.5, 0.75, 1.0), "r": 30.0, "e": 0.6},
	"res://scenes/fx_item_phoenix.tscn": {"c": Color(1.0, 0.55, 0.2), "r": 34.0, "e": 0.7, "f": 0.3},
	"res://scenes/fx_item_kings_chalice.tscn": {"c": Color(1.0, 0.85, 0.4), "r": 26.0, "e": 0.6},
	"res://scenes/fx_item_blood_shield.tscn": {"c": Color(0.5, 0.75, 1.0), "r": 26.0, "e": 0.6},
	"res://scenes/fx_item_light_guard.tscn": {"c": Color(1.0, 0.9, 0.55), "r": 50.0, "e": 0.8},
	"res://scenes/fx_item_azrail_mark.tscn": {"c": Color(0.85, 0.25, 0.35), "r": 26.0, "e": 0.7},
	"res://scenes/fire_projectile.tscn": {"c": Color(1.0, 0.56, 0.2), "r": 44.0, "e": 0.9, "f": 0.25},
	"res://scenes/ice_bolt_projectile.tscn": {"c": Color(0.5, 0.85, 1.0), "r": 40.0, "e": 0.85},
	"res://scenes/tabanca_projectile.tscn": {"c": Color(1.0, 0.82, 0.5), "r": 22.0, "e": 0.8},
	"res://scenes/makineli_projectile.tscn": {"c": Color(1.0, 0.82, 0.5), "r": 14.0, "e": 0.5},
	"res://scenes/tufek_projectile.tscn": {"c": Color(1.0, 0.82, 0.5), "r": 24.0, "e": 0.8},
	"res://scenes/pompali_projectile.tscn": {"c": Color(1.0, 0.82, 0.5), "r": 12.0, "e": 0.45},
	"res://scenes/firework_projectile.tscn": {"c": Color(1.0, 0.72, 0.35), "r": 40.0, "e": 0.9, "f": 0.45, "o": Vector2.ZERO},
	"res://scenes/arcane_projectile.tscn": {"c": Color(0.78, 0.58, 1.0), "r": 46.0, "e": 1.0, "f": 0.15},
	"res://scenes/buyucu_projectile.tscn": {"c": Color(0.45, 0.5, 1.0), "r": 40.0, "e": 0.85},
	"res://scenes/korsan_bomb.tscn": {"c": Color(1.0, 0.6, 0.25), "r": 26.0, "e": 0.55, "f": 0.6, "o": Vector2(0.0, -8.0)},
	"res://scenes/fx_revolver_muzzle.tscn": {"c": Color(1.0, 0.8, 0.45), "r": 60.0, "e": 1.0, "d": 0.14},
	"res://scenes/fx_makineli_muzzle.tscn": {"c": Color(1.0, 0.8, 0.45), "r": 40.0, "e": 0.2, "d": 0.45},
	"res://scenes/fx_tufek_muzzle.tscn": {"c": Color(1.0, 0.78, 0.42), "r": 72.0, "e": 1.0, "d": 0.16},
	"res://scenes/fx_pompali_muzzle.tscn": {"c": Color(1.0, 0.7, 0.36), "r": 84.0, "e": 1.0, "d": 0.18},
	"res://scenes/fx_fire_impact.tscn": {"c": Color(1.0, 0.55, 0.2), "r": 110.0, "e": 1.2, "d": 0.75, "f": 0.2, "cap": 0.65},
	"res://scenes/fx_ice_impact.tscn": {"c": Color(0.55, 0.88, 1.0), "r": 54.0, "e": 0.85, "d": 0.4},
	"res://scenes/fx_tabanca_impact.tscn": {"c": Color(1.0, 0.7, 0.35), "r": 30.0, "e": 0.8, "d": 0.18},
	"res://scenes/fx_hit_tabanca_combo.tscn": {"c": Color(1.0, 0.72, 0.38), "r": 30.0, "e": 0.8, "d": 0.18},
	"res://scenes/fx_hit_bullet_burst.tscn": {"c": Color(1.0, 0.72, 0.38), "r": 30.0, "e": 0.8, "d": 0.18},
	"res://scenes/fx_hit_mini_spark.tscn": {"c": Color(1.0, 0.82, 0.45), "r": 22.0, "e": 0.7, "d": 0.15},
	"res://scenes/fx_hit_slash_streak.tscn": {"c": Color(1.0, 0.6, 0.35), "r": 26.0, "e": 0.6, "d": 0.15},
	"res://scenes/fx_tufek_hit.tscn": {"c": Color(1.0, 0.85, 0.5), "r": 26.0, "e": 0.75, "d": 0.18},
	"res://scenes/fx_hit_purple_burst.tscn": {"c": Color(0.85, 0.6, 1.0), "r": 30.0, "e": 0.9, "d": 0.35},
	"res://scenes/fx_hit_void_crack.tscn": {"c": Color(0.94, 0.44, 1.0), "r": 24.0, "e": 0.8, "d": 0.25},
	"res://scenes/fx_hit_kabarcik.tscn": {"c": Color(0.62, 0.95, 0.35), "r": 22.0, "e": 0.6, "d": 0.3},
	"res://scenes/fx_hit_big_burst.tscn": {"c": Color(1.0, 0.75, 0.45), "r": 100.0, "e": 1.0, "d": 0.6, "f": 0.2},
	"res://scenes/fx_fisek_impact.tscn": {"c": Color(1.0, 0.8, 0.45), "r": 110.0, "e": 1.0, "d": 0.7, "f": 0.2},
	"res://scenes/fx_korsan_puff_spark.tscn": {"c": Color(1.0, 0.65, 0.25), "r": 30.0, "e": 0.7, "d": 0.3},
	"res://scenes/fx_korsan_explosion.tscn": {"cp": "tint", "c": Color(1.0, 0.6, 0.2), "r": 110.0, "e": 1.0, "d": 0.7, "f": 0.2},
	"res://scenes/korsan_ghost_ship.tscn": {"c": Color(0.45, 1.0, 0.88), "r": 70.0, "e": 0.5},
	"res://scenes/fx_korsan_gemi_patlama.tscn": {"c": Color(0.45, 1.0, 0.88), "r": 200.0, "e": 1.0, "d": 0.8, "f": 0.25},
	"res://scenes/fx_meteor_strike.tscn": {"c": Color(1.0, 0.5, 0.2), "r": 130.0, "e": 1.0, "f": 0.25},
	"res://scenes/fx_buyucu_meteor_channel.tscn": {"c": Color(1.0, 0.55, 0.25), "r": 45.0, "e": 0.45},
	"res://scenes/fx_buyucu_el_lanet.tscn": {"c": Color(0.85, 0.45, 1.0), "r": 38.0, "e": 0.45},
	"res://scenes/fx_buyucu_el_buz.tscn": {"c": Color(0.5, 0.85, 1.0), "r": 48.0, "e": 0.55},
	"res://scenes/fx_frost_nova_burst.tscn": {"c": Color(0.5, 0.85, 1.0), "r": 110.0, "e": 0.9, "d": 1.2},
	"res://scenes/fx_storm_strike.tscn": {"c": Color(0.75, 0.85, 1.0), "r": 120.0, "e": 1.0},
	"res://scenes/fx_lightning_beam.tscn": {"c": Color(1.0, 0.9, 0.45), "r": 34.0, "e": 0.9, "f": 0.35},
	"res://scenes/fx_rainbow_beam.tscn": {"c": Color(1.0, 0.96, 0.88), "r": 58.0, "e": 1.1, "f": 0.2, "cap": 0.55},
	"res://scenes/fx_lightning_chain.tscn": {"c": Color(1.0, 0.9, 0.45), "r": 30.0, "e": 0.85, "f": 0.35},
	"res://scenes/fx_arcane_skull_bounce.tscn": {"c": Color(0.7, 0.35, 1.0), "r": 40.0, "e": 0.8},
	"res://scenes/fx_arcane_blast.tscn": {"c": Color(0.85, 0.6, 1.0), "r": 50.0, "e": 0.8, "d": 0.5},
	"res://scenes/fx_buyucu_fastfire.tscn": {"c": Color(1.0, 0.75, 0.2), "r": 44.0, "e": 0.7, "d": 0.5},
	"res://scenes/fx_buyucu_tornado.tscn": {"c": Color(1.0, 0.8, 0.52), "r": 60.0, "e": 0.3},
	"res://scenes/fx_assasin_dash.tscn": {"c": Color(0.62, 0.3, 0.9), "r": 30.0, "e": 0.35, "d": 0.4},
	"res://scenes/fx_assasin_shadow_hit.tscn": {"c": Color(0.6, 0.4, 0.85), "r": 28.0, "e": 0.4, "d": 0.3},
	"res://scenes/fx_kalkan_yenileme.tscn": {"c": Color(0.4, 0.75, 1.0), "r": 50.0, "e": 0.6},
	"res://scenes/fx_shield_active.tscn": {"c": Color(0.45, 0.7, 1.0), "r": 46.0, "e": 0.45},
	"res://scenes/fx_paladin_cast.tscn": {"c": Color(1.0, 0.88, 0.45), "r": 60.0, "e": 0.75, "d": 0.6},
	"res://scenes/fx_paladin_shatter.tscn": {"c": Color(0.5, 0.82, 1.0), "r": 60.0, "e": 0.75, "d": 0.5},
	"res://scenes/fx_sovalye_taunt.tscn": {"c": Color(0.45, 0.75, 1.0), "r": 60.0, "e": 0.55, "o": Vector2(0.0, 28.0)},
	"res://scenes/fx_sovalye_guard.tscn": {"c": Color(0.55, 0.52, 1.0), "r": 44.0, "e": 0.45},
	"res://scenes/fx_hadime_curse.tscn": {"c": Color(0.5, 1.0, 0.35), "r": 30.0, "e": 0.6},
	"res://scenes/fx_hadime_curse_launch.tscn": {"c": Color(0.55, 1.0, 0.4), "r": 34.0, "e": 0.55, "d": 0.3},
	"res://scenes/fx_hadime_curse_impact.tscn": {"c": Color(0.5, 1.0, 0.35), "r": 60.0, "e": 0.8, "d": 0.5},
	"res://scenes/fx_hadime_black_hole.tscn": {"c": Color(0.5, 1.0, 0.35), "r": 56.0, "e": 0.55, "f": 0.15},
	"res://scenes/fx_hadime_ritual.tscn": {"c": Color(0.5, 1.0, 0.35), "r": 34.0, "e": 0.7, "f": 0.2},
	"res://scenes/fx_melek_holy.tscn": {"c": Color(1.0, 0.88, 0.4), "r": 80.0, "e": 0.85},
	"res://scenes/fx_melek_halo.tscn": {"cp": "glow_color", "c": Color(0.55, 1.0, 0.6), "r": 26.0, "e": 0.4},
	"res://scenes/fx_melek_heal_aura.tscn": {"c": Color(0.55, 1.0, 0.5), "r": 55.0, "e": 0.5},
	"res://scenes/fx_melek_shield_aura.tscn": {"c": Color(0.4, 0.6, 1.0), "r": 55.0, "e": 0.5},
	"res://scenes/fx_oyku_heal.tscn": {"c": Color(0.45, 1.0, 0.55), "r": 55.0, "e": 0.6},
	"res://scenes/fx_recovery_life.tscn": {"c": Color(0.45, 1.0, 0.6), "r": 50.0, "e": 0.55},
	"res://scenes/fx_recovery_mana.tscn": {"c": Color(0.35, 0.95, 1.0), "r": 50.0, "e": 0.55},
	"res://scenes/fx_revive_heart.tscn": {"c": Color(1.0, 0.4, 0.55), "r": 50.0, "e": 0.65},
	"res://scenes/fx_revive_rewind.tscn": {"c": Color(0.85, 0.95, 0.5), "r": 60.0, "e": 0.65},
	"res://scenes/fx_necro_summon.tscn": {"c": Color(0.45, 0.85, 0.75), "r": 60.0, "e": 0.7, "d": 0.8},
	"res://scenes/fx_oakley_leaf_barrier.tscn": {"c": Color(0.55, 0.95, 0.4), "r": 44.0, "e": 0.35},
	"res://scenes/fx_oakley_bee_guard.tscn": {"c": Color(1.0, 0.86, 0.4), "r": 40.0, "e": 0.3, "o": Vector2(0.0, -8.0)},
	"res://scenes/fx_oakley_ward_cast.tscn": {"c": Color(0.85, 1.0, 0.55), "r": 50.0, "e": 0.5, "d": 0.7},
	"res://scenes/fx_shaman_cast_attack.tscn": {"c": Color(1.0, 0.6, 0.25), "r": 50.0, "e": 0.6, "d": 0.6},
	"res://scenes/fx_shaman_golem_transform.tscn": {"c": Color(1.0, 0.66, 0.3), "r": 64.0, "e": 0.7, "d": 0.6},
	"res://scenes/fx_shaman_golem_quake.tscn": {"c": Color(1.0, 0.58, 0.24), "r": 80.0, "e": 0.55, "d": 0.62},
	"res://scenes/fx_shaman_golem_land.tscn": {"c": Color(1.0, 0.7, 0.35), "r": 46.0, "e": 0.5, "d": 0.3},
	"res://scenes/fx_shaman_cast_shield.tscn": {"c": Color(0.45, 0.72, 1.0), "r": 50.0, "e": 0.6, "d": 0.6},
	"res://scenes/fx_totem_rune_flash.tscn": {"c": Color(0.6, 0.85, 1.0), "r": 40.0, "e": 0.6, "d": 0.4},
	"res://scenes/fx_spirit_adc.tscn": {"c": Color(1.0, 0.5, 0.15), "r": 60.0, "e": 0.7},
	"res://scenes/fx_spirit_hucum.tscn": {"c": Color(1.0, 0.8, 0.35), "r": 60.0, "e": 0.7},
	"res://scenes/fx_spirit_can.tscn": {"c": Color(1.0, 0.88, 0.45), "r": 60.0, "e": 0.7},
	"res://scenes/fx_spirit_taktik.tscn": {"c": Color(0.7, 0.55, 1.0), "r": 60.0, "e": 0.7},
	"res://scenes/fx_spirit_tank.tscn": {"c": Color(0.6, 0.8, 1.0), "r": 60.0, "e": 0.7},
	"res://scenes/fx_talha_rage.tscn": {"c": Color(1.0, 0.25, 0.15), "r": 50.0, "e": 0.6},
	"res://scenes/fx_talon_dash.tscn": {"c": Color(1.0, 0.92, 0.6), "r": 36.0, "e": 0.55, "d": 0.4},
	"res://scenes/fx_talon_form.tscn": {"c": Color(0.78, 0.34, 0.36), "r": 46.0, "e": 0.4},
	"res://scenes/fx_matthew_explosion.tscn": {"c": Color(1.0, 0.6, 0.22), "r": 90.0, "e": 0.95, "d": 0.6},
	"res://scenes/fx_matthew_claw_slash.tscn": {"c": Color(1.0, 0.58, 0.2), "r": 40.0, "e": 0.7, "d": 0.3},
	"res://scenes/fx_dog_bite.tscn": {"c": Color(1.0, 0.62, 0.22), "r": 30.0, "e": 0.6, "d": 0.32},
	"res://scenes/fx_matthew_fox_strike.tscn": {"c": Color(1.0, 0.6, 0.18), "r": 44.0, "e": 0.75, "d": 0.35},
	"res://scenes/fx_matthew_fox_afterimage.tscn": {"c": Color(1.0, 0.7, 0.4), "r": 26.0, "e": 0.35, "d": 0.3},
	"res://scenes/fx_matthew_fox_shield.tscn": {"c": Color(1.0, 0.6, 0.25), "r": 50.0, "e": 0.6},
	"res://scenes/fx_matthew_sacrifice.tscn": {"c": Color(1.0, 0.7, 0.3), "r": 70.0, "e": 0.8},
	"res://scenes/fx_matthew_bolt.tscn": {"c": Color(1.0, 0.86, 0.3), "r": 46.0, "e": 0.8, "d": 0.3},
	"res://scenes/fx_matthew_spark.tscn": {"c": Color(1.0, 0.88, 0.35), "r": 38.0, "e": 0.75, "d": 0.3},
	"res://scenes/fx_matthew_spark_ring.tscn": {"c": Color(1.0, 0.88, 0.35), "r": 50.0, "e": 0.85, "d": 0.3},
	"res://scenes/fx_matthew_form_burst.tscn": {"c": Color(1.0, 0.9, 0.45), "r": 60.0, "e": 0.85, "d": 0.3},
	"res://scenes/fx_matthew_shield_cast.tscn": {"c": Color(1.0, 0.9, 0.45), "r": 70.0, "e": 0.9, "d": 0.4},
	"res://scenes/fx_matthew_nova.tscn": {"c": Color(1.0, 0.86, 0.3), "r": 160.0, "e": 1.1, "d": 0.8},
	"res://scenes/fx_matthew_ball.tscn": {"c": Color(1.0, 0.88, 0.35), "r": 56.0, "e": 0.7, "f": 0.2},
	"res://scenes/fx_matthew_lightning_shield.tscn": {"c": Color(1.0, 0.86, 0.3), "r": 52.0, "e": 0.6, "f": 0.15},
	"res://scenes/fx_wave_beam.tscn": {"c": Color(0.5, 1.0, 0.6), "r": 30.0, "e": 0.7},
	"res://scenes/fx_skill_burst.tscn": {"cp": "glow_color", "c": Color(1.0, 0.9, 0.7), "r": 60.0, "e": 0.75, "d": 0.8},
	"res://scenes/fx_skill_ring.tscn": {"cp": "_color", "rp": "_radius", "rs": 0.7, "c": Color(1.0, 0.9, 0.7), "r": 60.0, "e": 0.6, "d": 0.6},
	"res://scenes/fx_evo_gain.tscn": {"c": Color(0.8, 0.6, 1.0), "r": 50.0, "e": 0.55, "d": 0.8},
	"res://scenes/fx_evo_curse_burst.tscn": {"c": Color(0.5, 1.0, 0.35), "r": 70.0, "e": 0.8, "d": 0.5},
	"res://scenes/fx_evo_hole_burst.tscn": {"c": Color(0.78, 0.45, 1.0), "r": 110.0, "e": 1.0, "d": 0.7},
	"res://scenes/fx_evo_heal_pulse.tscn": {"c": Color(0.85, 1.0, 0.55), "r": 50.0, "e": 0.6, "d": 0.6},
	"res://scenes/fx_evo_cooldown_reset.tscn": {"c": Color(1.0, 0.85, 0.4), "r": 26.0, "e": 0.5, "d": 0.6},
	"res://scenes/fx_evo_talon_ward.tscn": {"c": Color(1.0, 0.55, 0.2), "r": 70.0, "e": 0.35},
	"res://scenes/fx_evo_talon_block.tscn": {"c": Color(1.0, 0.7, 0.3), "r": 20.0, "e": 0.6, "d": 0.25},
	"res://scenes/fx_evo_spin_spark.tscn": {"c": Color(1.0, 0.7, 0.3), "r": 18.0, "e": 0.55, "d": 0.2},
	"res://scenes/fx_evo_shield_refill.tscn": {"c": Color(0.45, 0.75, 1.0), "r": 50.0, "e": 0.6, "d": 0.6},
	"res://scenes/fx_evo_reflect_spark.tscn": {"c": Color(1.0, 0.85, 0.4), "r": 20.0, "e": 0.55, "d": 0.2},
	"res://scenes/fx_evo_shockwave.tscn": {"c": Color(0.75, 0.85, 1.0), "r": 120.0, "e": 0.6, "d": 0.5},
	"res://scenes/fx_evo_retribution.tscn": {"c": Color(1.0, 0.85, 0.4), "r": 150.0, "e": 1.1, "d": 0.8, "cap": 0.65},
	"res://scenes/fx_evo_mine_pop.tscn": {"c": Color(1.0, 0.55, 0.2), "r": 50.0, "e": 0.9, "d": 0.4},
	"res://scenes/fx_evo_kunai_hit.tscn": {"c": Color(0.78, 0.62, 1.0), "r": 16.0, "e": 0.4, "d": 0.18},
	"res://scenes/fx_evo_buyucu_enchant.tscn": {"c": Color(1.0, 0.82, 0.45), "r": 50.0, "e": 0.6, "d": 0.7},
	"res://scenes/fx_buyucu_surge_wave.tscn": {"c": Color(0.7, 0.45, 1.0), "r": 95.0, "e": 0.5, "d": 0.45},
	"res://scenes/fx_burn_status.tscn": {"c": Color(1.0, 0.5, 0.15), "r": 24.0, "e": 0.85, "f": 0.45},
	"res://scenes/fx_demon_burn_status.tscn": {"c": Color(1.0, 0.5, 0.15), "r": 24.0, "e": 0.85, "f": 0.45},
	"res://scenes/fx_enemy_burn_status.tscn": {"c": Color(1.0, 0.5, 0.15), "r": 34.0, "e": 0.85, "f": 0.45},
	"res://scenes/fx_ice_freeze_status.tscn": {"c": Color(0.5, 0.82, 1.0), "r": 30.0, "e": 0.45},
	"res://scenes/fx_poison_status.tscn": {"c": Color(0.55, 0.95, 0.35), "r": 14.0, "e": 0.35},
	"res://scenes/fx_poison_hit.tscn": {"c": Color(0.55, 0.95, 0.35), "r": 26.0, "e": 0.45, "d": 0.3},
	"res://scenes/fx_void_slow_status.tscn": {"c": Color(0.62, 0.3, 0.95), "r": 26.0, "e": 0.4},
	"res://scenes/fx_fear_status.tscn": {"c": Color(0.7, 0.55, 1.0), "r": 20.0, "e": 0.3},
	"res://scenes/fx_stun_stars.tscn": {"c": Color(1.0, 0.9, 0.5), "r": 20.0, "e": 0.35},
	"res://scenes/fx_taunt_status.tscn": {"c": Color(1.0, 0.45, 0.45), "r": 11.0, "e": 0.3},
	"res://scenes/enemy_projectile.tscn": {"cp": "tint", "c": Color(1.0, 0.55, 0.15), "r": 28.8, "e": 0.41, "fog": true},
	"res://scenes/fx_melek_ascend.tscn": {"c": Color(1.0, 0.85, 0.35), "r": 70.0, "e": 0.75, "f": 0.1},
	"res://scenes/fx_yinyang_hit.tscn": {"c": Color(0.62, 0.86, 1.0), "r": 30.0, "e": 0.55, "d": 0.3},
	"res://scenes/fx_item_fear_heart.tscn": {"c": Color(1.0, 0.35, 0.4), "r": 24.0, "e": 0.4, "d": 0.8},
	"res://scenes/fx_pompali_hit.tscn": {"c": Color(1.0, 0.82, 0.48), "r": 28.0, "e": 0.7, "d": 0.18},
}

const BY_SCRIPT := {
	"res://scripts/vampir_fx.gd": {"c": Color(1.0, 0.28, 0.32), "r": 34.0, "e": 0.8, "f": 0.2},
	"res://scripts/pembe_wall.gd": {"c": Color(1.0, 0.6, 0.86), "r": 40.0, "e": 1.05, "cap": 0.5},
	"res://scripts/pembe_light.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(1.0, 0.6, 0.86), "r": 30.0, "e": 1.1, "cap": 0.55, "perm": true},
	"res://scripts/pembe_light_seg.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(1.0, 0.55, 0.85), "r": 58.0, "e": 1.1, "cap": 0.55, "perm": true},
	"res://scripts/fx_arcane_impact.gd": {"c": Color(0.7, 0.5, 1.0), "r": 50.0, "e": 0.85, "d": 0.4},
	"res://scripts/fx_assasin_ult_flash.gd": {"c": Color(0.62, 0.38, 0.92), "r": 30.0, "e": 0.45, "d": 0.3},
	"res://scripts/fx_enchant_pixel.gd": {"cp": "color", "c": Color(1.0, 0.9, 0.7), "r": 50.0, "e": 0.6, "d": 0.45},
	"res://scripts/enchant_area.gd": {"rp": "glow_radius", "rs": 1.0, "c": Color(1.0, 0.6, 0.25), "r": 50.0, "e": 0.75},
	"res://scripts/evo_area.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(1.0, 0.5, 0.18), "r": 60.0, "e": 0.5, "f": 0.3},
	"res://scripts/fx_necro_emerge.gd": {"c": Color(0.45, 0.85, 0.75), "r": 44.0, "e": 0.6, "d": 0.9},
	"res://scripts/fx_necro_raise.gd": {"c": Color(0.45, 0.85, 0.75), "r": 30.0, "e": 0.5, "d": 0.9},
	"res://scripts/fx_shock_status.gd": {"c": Color(1.0, 0.9, 0.35), "r": 22.0, "e": 0.4},
	"res://scripts/buyucu_levitate.gd": {"c": Color(1.0, 0.75, 0.4), "r": 46.0, "e": 0.55, "f": 0.15},
	"res://scripts/fx_enchant_sprite.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(1.0, 0.8, 0.5), "r": 30.0, "e": 1.0, "f": 0.12},
	"res://scripts/fx_kalkan_bagi_link.gd": {"c": Color(0.45, 0.8, 1.0), "r": 24.0, "e": 0.4},
	"res://scripts/mission_tree_bolt.gd": {"c": Color(0.45, 0.85, 1.0), "r": 26.0, "e": 0.6},
	"res://scripts/mission_tree_blast.gd": {"c": Color(0.45, 0.85, 1.0), "r": 46.0, "e": 0.7},
	"res://scripts/fx_matthew_dash_lines.gd": {"c": Color(1.0, 0.7, 0.4), "r": 30.0, "e": 0.4, "d": 0.3},
	"res://scripts/fx_melek_ally_aura.gd": {"c": Color(1.0, 0.9, 0.55), "r": 50.0, "e": 0.45},
	"res://scripts/fx_oakley_flower_bond.gd": {"c": Color(0.6, 1.0, 0.5), "r": 22.0, "e": 0.45},
	"res://scripts/fx_paladin_barrier.gd": {"cp": "color", "c": Color(0.35, 0.78, 1.0), "r": 50.0, "e": 0.45},
	"res://scripts/fx_merchant_bubble.gd": {"cp": "color", "c": Color(0.35, 0.78, 1.0), "r": 50.0, "e": 0.45},
	"res://scripts/fx_paladin_barrier_link.gd": {"c": Color(0.55, 0.52, 1.0), "r": 40.0, "e": 0.4},
	"res://scripts/fx_sovalye_echo.gd": {"c": Color(0.62, 0.58, 1.0), "r": 26.0, "e": 0.6, "d": 0.33},
	"res://scripts/fx_shard_stream.gd": {"c": Color(0.45, 0.7, 1.0), "r": 24.0, "e": 0.5},
	"res://scripts/melek_bond_fx.gd": {"cp": "glow_color", "c": Color(0.55, 1.0, 0.6), "r": 34.0, "e": 0.7},
	"res://scripts/melek_bond_ribbon.gd": {"c": Color(0.55, 1.0, 0.6), "r": 26.0, "e": 0.7},
	"res://scripts/fx_paladin_overlay.gd": {"c": Color(1.0, 0.88, 0.45), "r": 40.0, "e": 0.4},
	"res://scripts/fx_pixel_burst.gd": {"pal": {"fire": Color(1.0, 0.55, 0.2), "spark": Color(1.0, 0.8, 0.4), "void": Color(0.7, 0.4, 1.0)}, "r": 44.0, "e": 0.7, "d": 0.45},
	"res://scripts/fx_ring.gd": {"cp": "color", "rp": "max_radius", "rs": 0.6, "c": Color(1.0, 0.9, 0.7), "r": 40.0, "e": 0.55, "d": 0.5},
	"res://scripts/fx_shield_hit.gd": {"c": Color(0.5, 0.7, 1.0), "r": 36.0, "e": 0.5, "d": 0.3},
	"res://scripts/shield_visual.gd": {"c": Color(0.3, 0.72, 1.0), "r": 44.0, "e": 0.4},
	"res://scripts/fx_spirit_blink.gd": {"c": Color(0.75, 0.55, 1.0), "r": 40.0, "e": 0.7, "d": 0.45},
	"res://scripts/fx_totem_fire_bolt.gd": {"cp": "bolt_color", "c": Color(1.0, 0.55, 0.25), "r": 34.0, "e": 0.85},
	"res://scripts/totem_attack.gd": {"c": Color(1.0, 0.45, 0.25), "r": 34.0, "e": 0.45, "o": Vector2(-1.0, -10.0)},
	"res://scripts/totem_shield.gd": {"c": Color(0.45, 0.75, 1.0), "r": 40.0, "e": 0.45, "o": Vector2(-1.0, -8.0)},
	"res://scripts/totem_link_ribbon.gd": {"c": Color(0.45, 0.75, 1.0), "r": 40.0, "e": 0.4},
	"res://scripts/totem_aura_border.gd": {"c": Color(0.45, 0.72, 1.0), "r": 40.0, "e": 0.3},
	"res://scripts/oakley_flower.gd": {"c": Color(0.55, 1.0, 0.55), "r": 30.0, "e": 0.35},
	"res://scripts/oakley_flower_fx.gd": {"c": Color(0.5, 0.95, 0.5), "r": 38.0, "e": 0.45, "o": Vector2(0.0, 19.0)},
	"res://scripts/kelebek_ruhu.gd": {"c": Color(1.0, 0.45, 0.38), "r": 44.0, "e": 0.55, "f": 0.15},
	"res://scripts/fx_kelebek_beam.gd": {"c": Color(1.0, 0.55, 0.85), "r": 32.0, "e": 0.8},
	"res://scripts/peri_pet.gd": {"c": Color(0.74, 1.0, 0.78), "r": 44.0, "e": 0.55, "f": 0.15},
	"res://scripts/fx_peri_heal.gd": {"c": Color(0.47, 0.92, 0.55), "r": 40.0, "e": 0.6, "d": 1.3, "o": Vector2(0.0, -20.0)},
	"res://scripts/fx_slime_spell.gd": {"c": Color(1.0, 0.44, 0.73), "r": 40.0, "e": 0.6, "o": Vector2(0.0, -20.0)},
	"res://scripts/slime_buff_fx.gd": {"c": Color(1.0, 0.55, 0.8), "r": 34.0, "e": 0.3, "o": Vector2(0.0, -20.0)},
	"res://scripts/fx_melek_heal_sparkle.gd": {"c": Color(0.55, 0.78, 1.0), "r": 22.0, "e": 0.45, "d": 1.35},
	"res://scripts/yinyang_light.gd": {"c": Color(0.62, 0.86, 1.0), "r": 34.0, "e": 0.6},
	"res://scripts/chest_drop.gd": {"cp": "night_glow_color", "c": Color(1.0, 0.8, 0.45), "r": 56.0, "e": 0.7, "f": 0.08,
		"o": Vector2(0.0, -26.0), "perm": true},
	"res://scripts/bataklik_isik.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(0.5, 1.0, 0.85), "r": 48.0, "e": 0.7,
		"f": 0.25, "perm": true},
	"res://scripts/bataklik_bocek_isik.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(0.75, 1.0, 0.45), "r": 40.0,
		"e": 0.28, "f": 0.45, "perm": true},
	"res://scripts/kis_ates_isik.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(1.0, 0.55, 0.2), "r": 54.0, "e": 1.0,
		"f": 0.3, "perm": true},
	"res://scripts/kale_mesale_isik.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(1.0, 0.72, 0.42), "r": 130.0, "e": 1.8,
		"f": 0.16, "cap": 0.95, "perm": true},
	"res://scripts/kis_kristal_isik.gd": {"cp": "glow_color", "rp": "glow_radius", "rs": 1.0, "c": Color(0.45, 0.85, 1.0), "r": 56.0,
		"e": 0.55, "f": 0.06, "perm": true},
	"res://scripts/mission_collect_item.gd": {"c": Color(0.45, 1.0, 0.9), "r": 38.0, "e": 0.6, "o": Vector2(0.0, -10.0), "perm": true},
	"res://scripts/mission_zone.gd": {"c": Color(0.55, 0.85, 1.0), "r": 70.0, "e": 0.5},
	"res://scripts/mission_tree.gd": {"c": Color(0.6, 1.0, 0.55), "r": 60.0, "e": 0.45},
	"res://scripts/enemy_fireball.gd": {"c": Color(1.0, 0.5, 0.18), "r": 35.2, "e": 0.5, "f": 0.3, "fog": true},
	"res://scripts/demon_fireball.gd": {"c": Color(1.0, 0.5, 0.2), "r": 40.0, "e": 0.6, "f": 0.3, "fog": true},
	"res://scripts/cosmic_beam.gd": {"c": Color(0.7, 0.45, 1.0), "r": 60.0, "e": 0.5, "f": 0.2, "fog": true},
	"res://scripts/wendigo_rock.gd": {"c": Color(1.0, 0.35, 0.2), "r": 30.0, "e": 0.25, "f": 0.2, "fog": true},
	"res://scripts/boss_spell.gd": {"c": Color(1.0, 0.55, 0.2), "r": 38.0, "e": 0.55, "f": 0.3, "fog": true},
	"res://scripts/enemy_laser.gd": {"c": Color(0.95, 0.6, 1.0), "r": 24.0, "e": 0.5, "fog": true},
	"res://scripts/enemy_acid_pool.gd": {"c": Color(0.5, 0.9, 0.25), "r": 40.0, "e": 0.25, "fog": true},
	"res://scripts/mission_copy_bolt.gd": {"c": Color(0.8, 0.35, 0.95), "r": 24.0, "e": 0.44, "fog": true},
	"res://scripts/fx_enemy_bolt_impact.gd": {"cp": "color", "c": Color(1.0, 0.55, 0.15), "r": 32.0, "e": 0.44, "d": 0.35, "fog": true},
	"res://scripts/fx_lich_flame_impact.gd": {"cp": "color", "c": Color(0.24, 0.94, 0.8), "r": 32.0, "e": 0.44, "d": 0.36, "fog": true},
	"res://scripts/banshee_wave.gd": {"c": Color(0.70, 0.89, 1.0), "r": 30.0, "e": 0.5, "fog": true},
	"res://scripts/creature_shot.gd": {"st": {
		"spit": {"c": Color(0.55, 0.95, 0.35), "r": 22.0, "e": 0.4, "fog": true},
		"crystal": {"c": Color(0.75, 0.55, 1.0), "r": 20.0, "e": 0.4, "fog": true},
	}},
	"res://scripts/kardes_shot.gd": {"st": {
		"fireball": {"c": Color(1.0, 0.5, 0.18), "r": 32.0, "e": 0.5, "f": 0.3, "fog": true},
		"ice": {"c": Color(0.55, 0.88, 1.0), "r": 26.0, "e": 0.45, "fog": true},
	}},
	"res://scripts/creature_nova.gd": {"st": {
		"fire": {"c": Color(1.0, 0.5, 0.18), "r": 70.0, "e": 0.55, "f": 0.3, "fog": true},
		"fuse": {"c": Color(1.0, 0.6, 0.25), "r": 22.0, "e": 0.35, "f": 0.5, "fog": true},
		"blast": {"c": Color(1.0, 0.55, 0.2), "r": 90.0, "e": 0.9, "d": 0.6, "f": 0.2, "fog": true},
		"ember": {"c": Color(1.0, 0.45, 0.15), "r": 60.0, "e": 0.5, "f": 0.3, "fog": true},
		"orbs": {"c": Color(1.0, 0.52, 0.16), "r": 46.0, "e": 0.45, "f": 0.3, "fog": true},
	}},
	"res://scripts/kardes_zone.gd": {"st": {
		"bolt": {"c": Color(1.0, 0.92, 0.5), "r": 60.0, "e": 0.6, "f": 0.3, "fog": true},
		"spikes": {"c": Color(0.55, 0.88, 1.0), "r": 50.0, "e": 0.45, "fog": true},
		"meteor": {"c": Color(1.0, 0.5, 0.18), "r": 80.0, "e": 0.7, "f": 0.25, "fog": true},
		"spark": {"c": Color(0.8, 0.65, 1.0), "r": 40.0, "e": 0.5, "fog": true},
	}},
	"res://scripts/fx_cadi_mad_status.gd": {"c": Color(0.85, 0.5, 1.0), "r": 20.0, "e": 0.3},
	"res://scripts/fx_enemy_ability.gd": {"frames": {
		"laser_flash": {"c": Color(0.95, 0.6, 1.0), "r": 35.2, "e": 0.5, "d": 0.3, "fog": true},
		"fire_impact": {"c": Color(1.0, 0.5, 0.2), "r": 70.0, "e": 1.0, "d": 0.7, "f": 0.2, "fog": true},
		"necro/impact": {"c": Color(0.45, 0.85, 0.75), "r": 50.0, "e": 0.8, "d": 0.4},
		"shaman_area/pulse": {"c": Color(0.7, 0.5, 1.0), "r": 50.0, "e": 0.5, "d": 0.5},
		"shaman_area/wisp": {"c": Color(0.75, 0.6, 1.0), "r": 22.0, "e": 0.45},
	}},
}

const WEAPON_TIPS := {
	"res://scenes/weapon_fire.tscn": {"c": Color(1.0, 0.55, 0.18), "r": 30.0, "e": 0.7, "f": 0.35, "o": Vector2(47.0, -50.0)},
	"res://scenes/weapon_buz_asasi.tscn": {"c": Color(0.55, 0.88, 1.0), "r": 28.0, "e": 0.6, "o": Vector2(58.0, -62.0)},
	"res://scenes/weapon_lightning.tscn": {"c": Color(1.0, 0.92, 0.45), "r": 28.0, "e": 0.65, "f": 0.3, "o": Vector2(51.0, -55.0)},
	"res://scenes/weapon_gokkusagi.tscn": {"c": Color(1.0, 0.96, 0.88), "r": 26.0, "e": 0.6, "f": 0.25, "o": Vector2(10.0, -10.0)},
	"res://scenes/weapon_arcane.tscn": {"c": Color(0.8, 0.6, 1.0), "r": 32.0, "e": 0.85, "f": 0.15, "o": Vector2(63.0, -66.0)},
	"res://scenes/weapon_fisek.tscn": {"c": Color(1.0, 0.65, 0.3), "r": 18.0, "e": 0.5, "f": 0.6, "o": Vector2(5.0, 60.0)},
}


static func profile_for(node: Node) -> Dictionary:
	var scene_path: String = node.scene_file_path
	if not scene_path.is_empty():
		if BY_SCENE.has(scene_path):
			return BY_SCENE[scene_path]
		if NO_GLOW_SCENES.has(scene_path):
			return {}
		if scene_path.begins_with("res://scenes/fx_"):
			return DEFAULT_FX_SCENE
	var scr: Script = node.get_script() as Script
	if scr == null:
		return {}
	return BY_SCRIPT.get(scr.resource_path, {})


static func resolve(node: Node, raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return {}
	if node.get("night_glow_off") == true:
		return {}
	var p: Dictionary = raw
	if raw.has("st"):
		var dv: Variant = node.get("data")
		var style: String = str((dv as Dictionary).get("style", "")) if dv is Dictionary else ""
		p = (raw["st"] as Dictionary).get(style, {})
		if p.is_empty():
			return {}
	if raw.has("frames"):
		var frames: Variant = node.get("frames")
		var fpath: String = (frames as Resource).resource_path if frames is Resource else ""
		p = {}
		for key: String in raw["frames"]:
			if fpath.contains(key):
				p = raw["frames"][key]
				break
		if p.is_empty():
			return {}
	var col: Color = p.get("c", Color(1.0, 0.9, 0.7))
	if p.has("pal"):
		var pal: String = str(node.get("palette"))
		if not (p["pal"] as Dictionary).has(pal):
			return {}
		col = p["pal"][pal]
	if p.has("cp"):
		var v: Variant = node.get(StringName(p["cp"]))
		if v is Color:
			col = v
	col.a = 1.0
	var radius: float = float(p.get("r", 40.0))
	if p.has("rp"):
		var rv: Variant = node.get(StringName(p["rp"]))
		if rv is float or rv is int:
			radius = clampf(float(rv) * float(p.get("rs", 1.0)), 16.0, 160.0)
	return {
		"color": col,
		"radius": radius,
		"energy": float(p.get("e", 0.7)),
		"flicker": float(p.get("f", 0.0)),
		"decay": float(p.get("d", 0.0)),
		"offset": p.get("o", Vector2.ZERO),
		"hide_in_fog": bool(p.get("fog", false)),
		"energy_cap": float(p.get("cap", -1.0)),
	}
