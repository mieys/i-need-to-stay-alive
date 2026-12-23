# _draw envanteri (2026-12-21)

`scripts/` altinda `func _draw` iceren **211** betik (plan 187 demisti). Siniflama: A cevrilebilir, B kismen, C cevrilemez.

Sayim: A-yapildi 2, A-aday 0, B 37, C 172. (Otomatik sezgisel siniflama + el ile gozden gecirme; UI kitleri toplu C.)

Olcum sutunu: `tools/fx_perf_sweep.gd` (10 kopya, gizli masaustu, CPU kare ms; bos sahne tabani ~0.25 ms). Cogu efekt tabana esit = olculemeyecek kadar ucuz. Sahnesi olmayan (kodla uretilen) betikler olculmedi.

| Sinif | Betik | Satir | Taban | Olcum | Neden / not |
|---|---|---|---|---|---|
| A-YAPILDI | fx_matthew_claw_slash.gd | 59 | Node2D | 0.27 ms (10 kopya kare) | sabit renk, yalniz zaman + tohum; 2 tohumlu pisirme |
| A-YAPILDI | fx_matthew_fox_strike.gd | 60 | Node2D | 0.30 ms (10 kopya kare) | sabit renk, yalniz zaman + tohum; 2 tohumlu pisirme |
| B | ayi_bush.gd | 98 | Node2D |  | parametrik (eyes,eye_scale,eye_look) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | ayi_fx.gd | 127 | Node2D |  | parametrik (rastgele) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | banshee_wave.gd | 258 | Node2D |  | parametrik (data,authoritative,source,damage) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | chat_bubble.gd | 113 | Node2D |  | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | creature_surge_fx.gd | 177 | Node2D |  | parametrik (rastgele) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | elite_star.gd | 47 | Node2D |  | parametrik (base_y) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_combo_leap.gd | 58 | Node2D |  | parametrik (to_off,color) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_demirci_burst.gd | 98 | Node2D | 0.58 ms (10 kopya kare) | parametrik (radius) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_dog_bite.gd | 122 | Node2D | 0.37 ms (10 kopya kare) | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | fx_enchant_pixel.gd | 68 | Node2D |  | parametrik (kind,radius,color,duration) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_enemy_bolt_impact.gd | 60 | Node2D |  | parametrik (color) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_frost_nova_burst.gd | 82 | Node2D | 6.29 ms (10 kopya kare) | parametrik (elapsed,max_radius,duration,anim_sprite) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_hadime_ritual.gd | 187 | Node2D | 0.26 ms (10 kopya kare) | parametrik (face,pit_pos,size_mult) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_matthew_dash_lines.gd | 54 | Node2D |  | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | fx_melek_heal_sparkle.gd | 40 | Node2D |  | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | fx_paladin_overlay.gd | 6 | Node2D |  | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | fx_pixel_burst.gd | 73 | Node2D |  | parametrik (palette,count,speed,life) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_projectile_orb.gd | 29 | Node2D |  | parametrik (direction) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_ring.gd | 22 | Node2D |  | parametrik (color,radius,max_radius,life) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_shock_status.gd | 39 | Node2D |  | parametrik (radius) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_skill_ring.gd | 28 | Node2D | 0.33 ms (10 kopya kare) | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | fx_slash.gd | 33 | Node2D |  | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | fx_speed_line.gd | 36 | Node2D | 0.24 ms (10 kopya kare) | parametrik (color,length,width,direction) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_spirit_adc.gd | 80 | Node2D | 0.51 ms (10 kopya kare) | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | fx_spirit_can.gd | 112 | Node2D | 0.48 ms (10 kopya kare) | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | fx_su_pusu.gd | 87 | Node2D |  | parametrik (warn) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | fx_totem_puff.gd | 98 | Node2D |  | parametrik (tint) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | hold_bar.gd | 114 | Node2D |  | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | lich_ember_layer.gd | 68 | Node2D |  | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | mission_tree_crystal_glow.gd | 143 | Node2D |  | parametrik (intensity) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | necro_soul_aura.gd | 112 | Node2D |  | parametrik (sprite,power,surge,lift) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | oakley_vine_visual.gd | 242 | Node2D |  | parametrik (rastgele) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | rune_pad.gd | 119 | Node2D |  | parametrik (key,progress,rest_left,rest_total) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | shadow_blob.gd | 9 | Node2D |  | zamana bagli ama konum/olcek/donus cagirana gore ya da global_position kullanir |
| B | shield_visual.gd | 210 | Node2D |  | parametrik (rastgele) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | totem_rune_stone.gd | 255 | Sprite2D |  | parametrik (has_evo_func) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| B | weather_snow.gd | 62 | Node2D |  | parametrik (intensity,slant_sign,storm,outdoor) ya da oyuna gore rastgele; sabit parca pisirilebilir, varyant basina sayfa gerekir |
| C | ates_bocegi_fx.gd | 183 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | atmosphere_overlay.gd | 274 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | bar_value_label.gd | 54 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | bataklik_fx.gd | 126 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,get_viewport,is_instance_valid) |
| C | bitki_spit.gd | 404 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position,is_instance_valid) |
| C | bleed_wound_fx.gd | 521 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,get_global,get_node,get_viewport,global_position,is_instance_valid) |
| C | boot_screen.gd | 155 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | boss_bar_art.gd | 445 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | boss_bar_top.gd | 220 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | boss_glow.gd | 58 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_target,_to,get_node) |
| C | boss_skull_marker.gd | 47 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: is_instance_valid) |
| C | bottom_exp_bar.gd | 77 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | buldozer_pile.gd | 513 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_node,global_position,is_instance_valid) |
| C | chat_window.gd | 330 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | corner_brackets.gd | 38 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | cosmic_beam.gd | 264 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,follow,get_global,global_position,is_instance_valid) |
| C | creature_boulder.gd | 155 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,global_position,is_instance_valid) |
| C | creature_charge.gd | 294 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position,is_instance_valid) |
| C | creature_nova.gd | 352 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position,is_instance_valid) |
| C | creature_shot.gd | 252 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position) |
| C | creature_slam.gd | 303 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: follow,global_position,is_instance_valid) |
| C | creature_spores.gd | 181 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position,is_instance_valid) |
| C | creature_sprout.gd | 137 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,is_instance_valid) |
| C | creature_warcry.gd | 180 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position,is_instance_valid) |
| C | demirci_fx.gd | 323 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,is_instance_valid,owner) |
| C | difficulty_skulls.gd | 40 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | drop_shadow.gd | 150 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: is_instance_valid) |
| C | elara_fx.gd | 855 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | elite_bar.gd | 89 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: is_instance_valid) |
| C | ember_aura.gd | 205 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_node,global_position,is_instance_valid) |
| C | enchant_area.gd | 1240 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_target,_to,follow,get_first_node,get_tree().get_nodes) |
| C | enemy_bone.gd | 167 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position) |
| C | fire_menu_kit.gd | 229 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | firework_projectile.gd | 213 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _target,_to,get_node,global_position,is_instance_valid,target_) |
| C | forest_trees.gd | 360 | Node |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_first_node,get_node,get_tree().get_nodes,global_position,is_instance_valid) |
| C | fx_arcane_impact.gd | 62 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position) |
| C | fx_arcane_skull_bounce.gd | 217 | Node2D | 12.40 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_target,_to,get_parent().,global_position,is_instance_valid) |
| C | fx_assasin_dash.gd | 98 | Node2D | 156.76 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,global_position,is_instance_valid) |
| C | fx_gold_share.gd | 102 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_target,global_position,is_instance_valid,target_) |
| C | fx_item_hale_pull.gd | 150 | Node2D | 0.39 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_parent().) |
| C | fx_kalkan_bagi_link.gd | 180 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,get_first_node,get_tree().get_nodes,global_position,is_instance_valid,player) |
| C | fx_kelebek_beam.gd | 106 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _target,global_position,is_instance_valid) |
| C | fx_lightning_beam.gd | 207 | Node2D | 0.33 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _target,_to,get_node,get_parent().,global_position,is_instance_valid) |
| C | fx_lightning_chain.gd | 85 | Node2D | 0.26 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position,is_instance_valid) |
| C | fx_matthew_ground_spark.gd | 182 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,global_position,is_instance_valid) |
| C | fx_matthew_trail.gd | 438 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,global_position,is_instance_valid) |
| C | fx_melek_holy.gd | 120 | Node2D | 0.29 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: is_instance_valid) |
| C | fx_merchant_bubble.gd | 265 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_tree().get_nodes,global_position,is_instance_valid,start_pos) |
| C | fx_necro_cast_bolt.gd | 129 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_to,global_position) |
| C | fx_necro_command.gd | 156 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position,is_instance_valid) |
| C | fx_oakley_flower_bond.gd | 44 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: end_pos,global_position,p_end,start_pos) |
| C | fx_oakley_hand_magic.gd | 169 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_to) |
| C | fx_paladin_shatter.gd | 123 | Node2D | 0.67 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,global_position,start_pos) |
| C | fx_pembe_prison.gd | 110 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: is_instance_valid) |
| C | fx_peri_heal.gd | 116 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,is_instance_valid) |
| C | fx_shaman_donusum.gd | 167 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_parent().,is_instance_valid) |
| C | fx_shard_stream.gd | 156 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_target,_to,global_position,is_instance_valid) |
| C | fx_slime_spell.gd | 273 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,get_node,is_instance_valid) |
| C | fx_sovalye_echo.gd | 150 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,follow,global_position,is_instance_valid) |
| C | fx_spirit_blink.gd | 106 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_to,global_position,is_instance_valid) |
| C | fx_spirit_tank.gd | 135 | Node2D | 0.55 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,target_) |
| C | fx_talon_chains.gd | 323 | Node2D | 0.38 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_global,global_position,is_instance_valid) |
| C | fx_talon_dash.gd | 148 | Node2D | 0.61 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position,is_instance_valid) |
| C | fx_talon_form.gd | 252 | Node2D | 0.84 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,global_position,is_instance_valid) |
| C | fx_totem_fire_bolt.gd | 206 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _target,end_pos,global_position,is_instance_valid,start_pos,target_) |
| C | fx_upgrade_gain.gd | 255 | Node2D | 0.37 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,is_instance_valid) |
| C | fx_wave_beam.gd | 148 | Node2D | 0.24 ms (10 kopya kare) | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_target,_to,global_position,is_instance_valid,start_pos) |
| C | fx_yildiz_patlama.gd | 55 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_global,global_position) |
| C | game_notice.gd | 653 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | game_over_board.gd | 1375 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | gift_notice.gd | 186 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | gonca_drain.gd | 54 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_to,global_position,is_instance_valid) |
| C | gonca_ring.gd | 85 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position,is_instance_valid) |
| C | gonca_seed.gd | 192 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_to,get_node,global_position,is_instance_valid) |
| C | grain_box.gd | 64 | StyleBox |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | ground_blood.gd | 377 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_to,get_node,global_position,is_instance_valid,target_) |
| C | ground_shadow.gd | 94 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_node,is_instance_valid) |
| C | gun_reload_fx.gd | 366 | Node |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position,is_instance_valid) |
| C | house_focus_fx.gd | 296 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_tree().get_nodes,global_position,p_end,player) |
| C | house_hp_bar.gd | 168 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud.gd | 3063 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud_evo_upgrade.gd | 403 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud_legend_slots.gd | 1032 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud_pet_slot.gd | 170 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud_pixel_bar.gd | 403 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud_stat_panel.gd | 343 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud_stat_toggle.gd | 72 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud_tooltip.gd | 126 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | hud_tray_frame.gd | 98 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | item_trigger_fx_base.gd | 366 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,follow,get_node,global_position,is_instance_valid) |
| C | kardes_shot.gd | 58 | "res://scripts/creature_shot.gd" |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | kardes_zone.gd | 194 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position) |
| C | kelebek_fx.gd | 199 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_global,get_node,get_viewport,is_instance_valid,target_) |
| C | key_icon_box.gd | 23 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | kule_bari.gd | 54 | "res://scripts/house_hp_bar.gd" |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | kule_hedef_isareti.gd | 120 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position,is_instance_valid,player) |
| C | kule_menzili.gd | 41 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_first_node,global_position,player) |
| C | level_market_view.gd | 2014 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | level_up_screen.gd | 1783 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | lock_badge.gd | 35 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | main_menu.gd | 676 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | makineli_heat_fx.gd | 91 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,is_instance_valid) |
| C | mana_shield_fx.gd | 640 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: .to_local,follow,get_node,global_position,is_instance_valid) |
| C | medusa_gaze.gd | 167 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position,is_instance_valid) |
| C | melek_bond_joint.gd | 158 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: is_instance_valid) |
| C | menu_camp_scene.gd | 567 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | menu_character_card.gd | 121 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | menu_character_preview.gd | 181 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | menu_dark_kit.gd | 404 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | menu_divider.gd | 28 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | merchant_arrow.gd | 70 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | mine_fill_bar.gd | 14 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | minimap.gd | 419 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | mission_light.gd | 200 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _target,_to,get_first_node,get_viewport,global_position,is_instance_valid) |
| C | mission_ritual_altar.gd | 113 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_tree().get_nodes,global_position,is_instance_valid,player) |
| C | mission_tree_blast.gd | 170 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: .to_local,_target,_to,global_position,is_instance_valid,target_) |
| C | mission_tree_bolt.gd | 107 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: .to_local,_target,global_position,is_instance_valid) |
| C | mobile_party_column.gd | 64 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | oakley_tree.gd | 710 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: .to_local,_target,_to,get_tree().get_nodes,global_position,is_instance_valid) |
| C | overhead_bar.gd | 397 | Node2D |  | buyuk sistem (397 satir); durum makinesi / oyun verisi |
| C | party_panel.gd | 1290 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | party_pixel_bar.gd | 29 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | pause_menu.gd | 503 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | pembe_armor_fx.gd | 177 | Sprite2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,get_parent().,is_instance_valid,owner) |
| C | pembe_fx.gd | 1103 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | pembe_wall.gd | 1086 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_node,get_parent().,get_tree().get_nodes,get_viewport,global_position) |
| C | phone_game_over.gd | 510 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | phone_menu_kit.gd | 548 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | pick_arrow.gd | 54 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | pixel_box.gd | 393 | StyleBox |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | player_gibs.gd | 1169 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_node,global_position,is_instance_valid) |
| C | poison_drip_fx.gd | 306 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_node,get_parent().,global_position,is_instance_valid) |
| C | portrait_face.gd | 178 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | potpourri_logo.gd | 233 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | pumpkin_blast.gd | 39 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position) |
| C | reconnect_overlay.gd | 111 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | records_screen.gd | 935 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | revive_hearts_hud.gd | 182 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | ruh_tree_view.gd | 777 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | settings_screen.gd | 944 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | shaman_boulder.gd | 408 | TotemBase |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position,is_instance_valid) |
| C | shop_dark_kit.gd | 627 | RefCounted |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | shop_item_icon.gd | 131 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | siege_lane.gd | 170 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position,is_instance_valid) |
| C | siege_mark.gd | 164 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: is_instance_valid) |
| C | skill_icon.gd | 915 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | slime_buff_fx.gd | 296 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,is_instance_valid) |
| C | slime_range_ring.gd | 64 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: is_instance_valid) |
| C | soul_shop_screen.gd | 2137 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | staff_gem_fx.gd | 233 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position,is_instance_valid) |
| C | stat_icon.gd | 75 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | su_yasami.gd | 293 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_node,get_tree().get_nodes,global_position,player) |
| C | surrender_vote_panel.gd | 287 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | tier_display.gd | 85 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | totem_aura_border.gd | 112 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: global_position,is_instance_valid) |
| C | totem_link_ribbon.gd | 126 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_node,global_position,target_) |
| C | touch_controls.gd | 197 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | tree_fall_fx.gd | 511 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: .to_local,_target,get_node,global_position,is_instance_valid,target_) |
| C | ui_pixel_sparkles.gd | 91 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | ui_ring_spinner.gd | 44 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | vampir_bat_swarm.gd | 214 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _target,_to,follow,global_position,is_instance_valid) |
| C | vampir_fx.gd | 268 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: follow,global_position,is_instance_valid) |
| C | wade_fx.gd | 423 | Node |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,get_first_node,get_global,get_node,get_viewport,global_position) |
| C | wait_overlay.gd | 264 | CanvasLayer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | weapon_stat_bars.gd | 89 | GridContainer |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | weapon_tip_glint.gd | 53 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: follow,global_position,is_instance_valid) |
| C | weather_wind.gd | 245 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _target,get_viewport) |
| C | wendigo_rock.gd | 93 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _to,global_position) |
| C | world_event_banner.gd | 304 | Control |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
| C | yildiz_tozu_dust.gd | 69 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: get_global) |
| C | yinyang_light.gd | 211 | Node2D |  | geometri oyun durumuna bagli (hedef/uc nokta/takip/kume: _from,_to,get_global,global_position,is_instance_valid) |
| C | yinyang_projectile.gd | 140 | "res://scripts/projectile.gd" |  | UI/kit/HUD: yerlesim ve veriye bagli, yalniz degisince yeniden cizilir (Godot canvas onbellegi) |
