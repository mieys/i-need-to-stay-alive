extends Node

## Grup paneli aç/kapa (masaüstü, 2026-12-02, kullanıcı: "oyun içinde grup penceresi açılıp kapatılabilsin ... yandan açılan bir pencere"):
## tepsinin solunda ikonlu kulp (_GroupTab); kapanınca kök sağa kayar, Background gizlenir (görev satırları / modal alan saymaz), kulp + kök
## görünür kalır ve kulp sağ sütuna yerleşir; tekrar basınca geri gelir.

const PartyPanelScript = preload("res://scripts/party_panel.gd")


func _fake_ally() -> Node2D:
	var s := GDScript.new()
	s.source_code = "extends Node2D\nvar match_damage_dealt: float = 0.0\nvar match_damage_taken: float = 0.0\nvar player_name: String = \"Mira\"\n" \
			+ "var peer_id: int = 4321\nvar char_id: int = 10\nvar health: float = 300.0\nvar max_health: float = 500.0\n" \
			+ "var item_shield_hp: float = 50.0\nvar item_shield_max: float = 100.0\nvar is_downed: bool = false\nvar is_dead: bool = false\n"
	s.reload()
	var n := Node2D.new()
	n.set_script(s)
	return n


func test_group_tab_slides_panel_closed_and_open() -> void:
	if not PartyPanelScript._tray_ui():
		return ## telefonda eski aç/kapa (hud.gd _toggle_mobile_party)
	var ally := _fake_ally()
	ally.add_to_group("remote_players")
	add_child(ally)
	var panel: Control = PartyPanelScript.new()
	add_child(panel)
	panel.call("_rebuild_rows")
	panel.call("_update_slide", 0.0)
	var tab: Button = panel.get_node_or_null("GroupTab") as Button
	var bg: Control = panel.get_node_or_null("Background") as Control
	var has_tab: bool = tab != null
	var open_visible: bool = panel.visible and bg != null and bg.visible
	var open_off: float = panel.offset_left
	var open_tab_x: float = tab.global_position.x if tab else 0.0
	var open_bg_left: float = bg.global_position.x if bg else 0.0

	if tab:
		tab.pressed.emit()
	panel.call("_update_slide", 1.0) ## kaymanın sonuna atla
	var closed_root_visible: bool = panel.visible
	var closed_bg_visible: bool = bg.visible if bg else true
	var closed_off: float = panel.offset_left
	var tab_open_flag: bool = bool(tab.get("is_open")) if tab else true
	var col_right: float = panel.global_position.x - (closed_off + PartyPanelScript.RIGHT_MARGIN)
	var closed_tab_right: float = tab.global_position.x + tab.size.x if tab else 0.0
	var tab_visible_closed: bool = tab.is_visible_in_tree() if tab else false

	if tab:
		tab.pressed.emit()
	panel.call("_update_slide", 1.0)
	var reopened: bool = bg.visible if bg else false
	var reopen_off: float = panel.offset_left

	panel.free()
	ally.free()
	assert(has_tab, "masaüstünde grup kulbu olmalı")
	assert(open_visible, "müttefik varken panel açık başlar")
	assert(is_equal_approx(open_off, -PartyPanelScript.RIGHT_MARGIN), "açıkken kök yerinde")
	assert(open_tab_x + PartyPanelScript.GROUP_TAB_SIZE.x <= open_bg_left, "açıkken kulp tepsinin solunda")
	assert(closed_root_visible and tab_visible_closed, "kapalıyken kulp görünür kalmalı")
	assert(not closed_bg_visible, "kapalıyken satırlar (Background) gizli")
	assert(closed_off > 0.0, "kapalıyken kök sağa kaymış")
	assert(not tab_open_flag, "kulp kapalı durumu gösterir")
	assert(absf(closed_tab_right - col_right) <= 1.0, "kapalıyken kulp sağ sütunda: %s vs %s" % [closed_tab_right, col_right])
	assert(reopened and is_equal_approx(reopen_off, -PartyPanelScript.RIGHT_MARGIN), "ikinci basış paneli geri açar")
