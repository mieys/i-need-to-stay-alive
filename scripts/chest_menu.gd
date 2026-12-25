extends CanvasLayer
const Loc := preload("res://scripts/localization.gd")

signal closed

var _player: Node = null
var _is_elite: bool = false
var _reward_tier: int = 1
var _phone: bool = false
var _chest_icon: Control = null
var _back_layer: Control = null
var _stage: Control = null
var _fx_layer: Control = null
var _view: Control = null

var _has_chosen: bool = false
@onready var countdown_panel: PanelContainer = $CenterContainer/VBox/CountdownPanel
@onready var countdown_label: Label = $CenterContainer/VBox/CountdownPanel/VBox/CountdownLabel

const ChestOpenAnim := preload("res://scripts/chest_open_anim.gd")
const GoldRewardFx := preload("res://scripts/gold_reward_fx.gd")
const ChestRewardView := preload("res://scripts/chest_reward_view.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const HT := preload("res://scripts/hud_theme.gd")
const BgBlur := preload("res://scripts/menu_bg_blur.gd")
const WEAPON_KEYS := ["dagger", "fire_staff", "lightning_staff", "tabanca", "tuftuf", "tufek", "arcane", "yay", "crossbow", "boomerang", "buz_asasi", "fisek", "pence", "topuz", "uzunkilic", "katana", "gokkusagi", "mizrak", "kalkan", "mincika", "yinyang", "pompali", "makineli", "civi"]
const WEAPON_NAMES := {
	"dagger": "Bıçak", "fire_staff": "Ateş Asası", "lightning_staff": "Yıldırım Asası", "tabanca": "Tabanca",
	"tuftuf": "Zehir Asası", "tufek": "Tüfek", "arcane": "Arcane Asası", "yay": "Yay",
	"crossbow": "Arbalet", "boomerang": "Çakram", "buz_asasi": "Buz Asası", "fisek": "Dinamit",
	"pence": "Tırpan", "topuz": "Balyoz", "uzunkilic": "Uzunkılıç", "katana": "Katana", "gokkusagi": "Gökkuşağı Asası", "mizrak": "Mızrak", "kalkan": "Kalkan", "mincika": "Mıncıka", "yinyang": "Sihirli Küre", "pompali": "Pompalı Tüfek", "makineli": "Hafif Makineli Tüfek", "civi": "Ninja Çivisi",
}
const WEAPON_ICON_TEXTURES := {
	"dagger": "res://assets/weapons/yeni/bicak.png",
	"fire_staff": "res://assets/weapons/yeni/fire_staff.png",
	"lightning_staff": "res://assets/weapons/yeni/yildirim_asasi.png",
	"tabanca": "res://assets/weapons/yeni/tabanca.png",
	"tuftuf": "res://assets/weapons/yeni/zehir_asasi.png",
	"tufek": "res://assets/weapons/yeni/tufek.png",
	"arcane": "res://assets/weapons/yeni/arcane.png",
	"yay": "res://assets/weapons/yeni/yay.png",
	"crossbow": "res://assets/weapons/yeni/arbalet.png",
	"boomerang": "res://assets/weapons/yeni/chakram.png",
	"buz_asasi": "res://assets/weapons/yeni/buz_asasi.png",
	"fisek": "res://assets/weapons/yeni/dinamit.png",
	"pence": "res://assets/weapons/yeni/tirpan.png",
	"topuz": "res://assets/weapons/yeni/topuz.png",
	"uzunkilic": "res://assets/weapons/yeni/uzunkilic.png",
	"gokkusagi": "res://assets/weapons/yeni/gokkusagi.png",
	"mizrak": "res://assets/weapons/zanaat/mizrak_L1.png",
	"kalkan": "res://assets/weapons/zanaat/kalkan_L1.png",
	"mincika": "res://assets/weapons/mincika/mincika.png",
	"katana": "res://assets/weapons/katana/ikon.png",
	"yinyang": "res://assets/weapons/yeni/yinyang_kure.png",
	"pompali": "res://assets/weapons/pompali/icon.png",
	"makineli": "res://assets/weapons/makineli/icon.png",
	"civi": "res://assets/weapons/civi/ikon.png",
}
const WEAPON_COST_BASE := {
	"dagger": 60, "fire_staff": 80, "lightning_staff": 120, "tabanca": 100, "tuftuf": 90, "tufek": 100, "arcane": 110, "yay": 100,
	"crossbow": 100, "boomerang": 110, "buz_asasi": 95, "fisek": 120, "pence": 90, "topuz": 105, "uzunkilic": 100, "gokkusagi": 120, "mizrak": 100,
	"kalkan": 100, "mincika": 100, "katana": 110, "yinyang": 110, "pompali": 105, "makineli": 105, "civi": 105,
}

func _get_game_manager() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/GameManager")

func _get_ui_sound() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/UISound")

const ReadingUiWatcher := preload("res://scripts/reading_ui_watcher.gd")
func _enter_tree() -> void:
	add_to_group(ReadingUiWatcher.GROUP)


const ELITE_CARD_TIER := 3


static func item_pool(elite: bool, char_id: int = -1, player: Node = null) -> Array:
	var kademe: int = Items.KADEME_EPIK if elite else Items.KADEME_PARCA
	var pool: Array = Items.KEYS.filter(func(k) -> bool:
		return Items.kademe(str(k)) == kademe and Items.is_available(str(k), char_id))
	if elite:
		var fresh: Array = pool.filter(func(k) -> bool: return not Items.owns(GameManager.owned_items, str(k)))
		if not fresh.is_empty():
			pool = fresh
	if player != null and is_instance_valid(player) and player.has_method("item_has_capped_stat"):
		var useful: Array = pool.filter(func(k) -> bool: return not player.item_has_capped_stat(str(k)))
		if not useful.is_empty():
			return useful
	return pool


func setup(player: Node, _chest_tier: int, elite: bool = false) -> void:
	_player = player
	_is_elite = elite
	_phone = MobileUIScript.enabled
	_chest_gold = GameManager.pop_pending_chest_gold(elite)
	if has_node("Dim"):
		($Dim as ColorRect).color = Color(HT.DEEP, 0.72)
		move_child(BgBlur.add_to(self, BgBlur.GAME_LOD), $Dim.get_index())
	_dock_countdown()

	var parts: Array = item_pool(_is_elite, GameManager.selected_char_id, _player)
	var item_key: String = str(parts[randi() % parts.size()]) if not parts.is_empty() else ""
	_reward_tier = ELITE_CARD_TIER if _is_elite else 1
	_play_chest_open_sequence({"type": "item", "key": item_key} if item_key != "" else {"type": "empty"})


func _dock_countdown() -> void:
	if not countdown_panel:
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var dock := CenterContainer.new()
	dock.name = "CountdownDock"
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.theme = UIKit.theme()
	add_child(dock)
	countdown_panel.reparent(dock, false)
	countdown_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	dock.position = Vector2(0.0, COUNTDOWN_Y)
	dock.size = Vector2(view.x, COUNTDOWN_H)
	var wl: Label = countdown_panel.get_node_or_null("VBox/WaitingLabel") as Label
	if wl:
		UIKit.style_label(wl, 32, HT.DIM, 6)
	if countdown_label:
		UIKit.style_label(countdown_label, 48, HT.PRICE, 6)


const COUNTDOWN_Y := 826.0
const COUNTDOWN_H := 96.0
const CHEST_Y := 406.0


func _play_chest_open_sequence(candidate: Dictionary) -> void:
	_back_layer = _make_layer("ChestBack")
	_stage = _make_layer("ChestStage")
	_fx_layer = _make_layer("RewardFx")
	var view: Vector2 = get_viewport().get_visible_rect().size
	_back_layer.add_child(ChestRewardView.radial(HT.DEEP, 0.9, Vector2(view.x * 0.5, 500.0), 230.0))

	var anim: Control = ChestOpenAnim.new()
	anim.setup(_is_elite, _reward_tier)
	anim.chime_on_burst = false
	_stage.add_child(anim)
	anim.size = anim.custom_minimum_size
	anim.position = Vector2(roundf((view.x - anim.size.x) * 0.5), CHEST_Y)
	_chest_icon = anim
	_chest_center = anim.position + anim.size * Vector2(0.5, 0.52)

	anim.pivot_offset = anim.custom_minimum_size * 0.5
	anim.scale = Vector2(0.6, 0.6)
	anim.modulate.a = 0.0
	var pop_in := create_tween()
	pop_in.set_parallel(true)
	pop_in.set_ease(Tween.EASE_OUT)
	pop_in.set_trans(Tween.TRANS_BACK)
	pop_in.tween_property(anim, "modulate:a", 1.0, 0.2)
	pop_in.tween_property(anim, "scale", Vector2.ONE, 0.3)
	anim.burst.connect(func() -> void:
		if is_instance_valid(self):
			_on_chest_burst(candidate, anim)
	, CONNECT_ONE_SHOT)


const CHEST_GOLD_CARD_DELAY := 1.0
const CHEST_GOLD_SKIPPED_DELAY := 0.3


static func chest_card_delay(gold: int, skipped: bool) -> float:
	if gold <= 0:
		return 0.0
	return CHEST_GOLD_SKIPPED_DELAY if skipped else CHEST_GOLD_CARD_DELAY


func _on_chest_burst(candidate: Dictionary, anim: Control) -> void:
	if str(candidate.get("type", "")) == "empty":
		_reveal_empty_chest()
		return
	_release_chest_gold()
	_reveal_reward(candidate, chest_card_delay(_chest_gold, bool(anim.get("skipped"))))


var _chest_center: Vector2 = Vector2(960.0, 560.0)


func _make_layer(layer_name: String) -> Control:
	var c := Control.new()
	c.name = layer_name
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _reveal_reward(candidate: Dictionary, delay: float = 0.0) -> void:
	var tier: int = _reward_tier
	_view = _build_view(candidate, delay)
	_view.landed.connect(func() -> void: ChestOpenAnim.play_reward_chime(get_tree(), tier, _is_elite))
	if AutoPickScript.enabled():
		get_tree().create_timer(delay + AUTO_PICK_AFTER, true).timeout.connect(_auto_pick_best_card)
	if NetworkManager.net_active(self):
		NetworkManager.chest_countdown_tick.connect(_on_countdown_tick)
		if countdown_panel:
			countdown_panel.visible = NetworkManager.chest_countdown_active
			if countdown_panel.visible and countdown_label:
				countdown_label.text = "%ds" % int(ceil(NetworkManager.chest_countdown))


func _build_view(candidate: Dictionary, delay: float = 0.0) -> Control:
	var item_key: String = candidate.get("key", "")
	var item_cost: int = Items.cost(item_key)
	var refund: int = int(round(item_cost * Items.SELL_REFUND_RATIO))
	var block: String = ""
	var gm = _get_game_manager()
	if _player and is_instance_valid(_player) and gm and "owned_items" in gm:
		var part_slots: int = 1
		if _player.has_method("get_max_item_slots"):
			part_slots = _player.get_max_item_slots()
		var reason: String = Items.purchase_block_code(item_key, gm.owned_items, part_slots, {"consume": []})
		if reason != "":
			block = _slot_block_label(reason)
	var view: Control = ChestRewardView.new()
	view.name = "RewardView"
	(_fx_layer if is_instance_valid(_fx_layer) else self as Node).add_child(view)
	view.setup(item_key, _chest_gold, delay, block, refund, _is_elite, _phone, _back_layer)
	view.al_button.pressed.connect(_on_al_pressed.bind(candidate, item_cost))
	view.sat_button.pressed.connect(_on_sat_pressed.bind(item_key, refund))
	var ui_sound = _get_ui_sound()
	if ui_sound and ui_sound.has_method("connect_all_buttons"):
		ui_sound.connect_all_buttons(view)
	return view


const EMPTY_CHEST_HOLD := 1.6


var _chest_gold: int = 0
var _chest_gold_released: bool = false


func _release_chest_gold() -> void:
	if _chest_gold_released:
		return
	_chest_gold_released = true
	GoldRewardFx.give_direct(get_tree(), _chest_gold)


func _exit_tree() -> void:
	if not _chest_gold_released and _chest_gold > 0 and is_inside_tree():
		_release_chest_gold()


func _reveal_empty_chest() -> void:
	_release_chest_gold()
	_has_chosen = true
	var lbl := Label.new()
	lbl.text = "Sandık boş"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.style_label(lbl, UIKit.FS_TITLE, UIKit.C_CREAM, 6)
	var view: Vector2 = get_viewport().get_visible_rect().size
	var parent: Control = _fx_layer if is_instance_valid(_fx_layer) else null
	if parent:
		parent.add_child(lbl)
	else:
		add_child(lbl)
	lbl.position = Vector2(0.0, _chest_center.y - 150.0)
	lbl.size = Vector2(view.x, 64.0)
	lbl.modulate.a = 0.0
	create_tween().tween_property(lbl, "modulate:a", 1.0, 0.2)
	_hide_chest()
	get_tree().create_timer(EMPTY_CHEST_HOLD, true).timeout.connect(_on_empty_chest_done)


func _on_empty_chest_done() -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		_close()


func _hide_chest() -> void:
	if not is_instance_valid(_chest_icon):
		return
	var chest: Control = _chest_icon
	var tw := create_tween().set_parallel(true)
	tw.tween_property(chest, "modulate:a", 0.0, 0.3).set_delay(0.1)
	tw.tween_property(chest, "position:y", chest.position.y + 40.0, 0.4).set_delay(0.1).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(chest):
			chest.queue_free()
	)


func _unhandled_input(event: InputEvent) -> void:
	if _has_chosen or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if not is_instance_valid(_view) or not _view.is_ready_to_choose():
		return
	var btn: Button = null
	match event.keycode:
		KEY_1, KEY_KP_1:
			btn = _view.al_button
		KEY_2, KEY_KP_2:
			btn = _view.sat_button
	if btn == null or btn.disabled:
		return
	if _player and is_instance_valid(_player) and bool(_player.get("is_chat_typing")):
		return
	get_viewport().set_input_as_handled()
	btn.pressed.emit()


func _on_countdown_tick(remaining: float) -> void:
	if countdown_panel:
		countdown_panel.visible = true
	if countdown_label:
		countdown_label.text = "%ds" % int(ceil(remaining))
	if remaining <= 0.0 and not _has_chosen:
		_auto_pick_random_card()


const AutoPickScript := preload("res://scripts/auto_pick.gd")
const AUTO_PICK_AFTER := AutoPickScript.DELAY + 0.6


func _auto_pick_best_card() -> void:
	if not is_instance_valid(self) or _has_chosen or not is_instance_valid(_view):
		return
	if not _view.al_button.disabled:
		_view.al_button.pressed.emit()
	else:
		_view.sat_button.pressed.emit()


func _auto_pick_random_card() -> void:
	if _has_chosen:
		return
	if not is_instance_valid(_view) or _view.al_button.disabled:
		_close()
		return
	_view.al_button.pressed.emit()


func _slot_block_label(code: String) -> String:
	if code == "owned":
		return "ZATEN SENDE"
	if code == "copies":
		return "KOPYA DOLU"
	if code == "slots_%d" % Items.KADEME_PARCA:
		return "PARÇA DOLU"
	if code == "slots_%d" % Items.KADEME_EPIK:
		return "EPİK DOLU"
	if code == "slots_%d" % Items.KADEME_EFSANEVI:
		return "EFSANEVİ DOLU"
	return "SLOTLAR DOLU"


func _on_al_pressed(candidate: Dictionary, item_cost: int, power_mult: float = 1.0) -> void:
	if is_queued_for_deletion():
		return
	_has_chosen = true
	if not _player or not is_instance_valid(_player):
		_close()
		return

	var gm = _get_game_manager()
	if not gm:
		_close()
		return

	var item_key: String = candidate.get("key", "")
	if candidate.get("type", "item") == "weapon":
		var max_w: int = 3
		if _player.has_method("get_max_owned_weapons"):
			max_w = _player.get_max_owned_weapons()
		if gm.owned_weapons.size() >= max_w or gm.owns_weapon(item_key):
			return
		gm.owned_weapons.append(EnchantDefs.new_weapon_entry(item_key, 1, 0))
		if _player.has_method("buy_weapon_copy"):
			_player.buy_weapon_copy(item_key, 1)
		_close()
		return

	if _player.has_method("acquire_item") and not _player.acquire_item(item_key, {"cost": 0, "consume": [], "full": item_cost}, 0):
		return

	_close()

func _on_sat_pressed(_item_key: String, refund_amount: int) -> void:
	if is_queued_for_deletion():
		return
	_has_chosen = true
	GoldRewardFx.give_direct(get_tree(), refund_amount)
	_spawn_gold_floating_text(refund_amount)
	_close()

func _spawn_gold_floating_text(amount: int) -> void:
	if not _player or not is_instance_valid(_player):
		return
	var FloatingTextScene = load("res://scenes/floating_text.tscn")
	if FloatingTextScene:
		var ft = FloatingTextScene.instantiate()
		get_tree().current_scene.add_child(ft)
		ft.follow_target = _player
		ft.follow_offset = Vector2(0, -30)
		ft.global_position = _player.global_position + Vector2(0, -30)
		ft.setup("+%d" % amount, Color(1.0, 0.82, 0.2), true)

func _close() -> void:
	if NetworkManager.chest_countdown_tick.is_connected(_on_countdown_tick):
		NetworkManager.chest_countdown_tick.disconnect(_on_countdown_tick)
	get_tree().paused = false
	closed.emit()
	queue_free()


static func top_fade(width: float, h: float = 190.0, alpha: float = 0.75) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.03, 0.06, alpha))
	g.set_color(1, Color(HT.DEEP, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	var tr := TextureRect.new()
	tr.name = "PhoneTopFade"
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = Vector2.ZERO
	tr.size = Vector2(width, h)
	return tr
