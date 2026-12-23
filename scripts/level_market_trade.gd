extends RefCounted


const Logic := preload("res://scripts/weapon_shop_logic.gd")
const StatIcon := preload("res://scripts/stat_icon.gd")

const ICON := 40.0
const BTN_W := 228.0

var view: Control = null
var heart: Button = null
var shard: Button = null
var _k = null


func _init(v: Control) -> void:
	view = v
	_k = v.get("_k")


func build(bar: HBoxContainer, height: float) -> void:
	heart = _button("BuyHeart", _k.icon(load(StatIcon.ICON_DIR + str(StatIcon.ICON_PATHS["revive"])), ICON), height, _on_buy_heart)
	shard = _button("BuyShard", _k.shard(ICON), height, _on_buy_shard)
	bar.add_child(heart)
	bar.add_child(shard)
	GameManager.revives_updated.connect(_on_revives_updated)


func set_shown(on: bool) -> void:
	heart.visible = on
	shard.visible = on


func refresh() -> void:
	_fill(heart, Logic.heart_gold_cost(), Logic.heart_block_reason(),
			view.tr("1 Kalp") + "\n" + view.tr("Dirilme hakkı %d/%d") % [GameManager.local_revives(), GameManager.local_revive_cap()])
	_fill(shard, Logic.shard_gold_cost(), Logic.shard_gold_block_reason(),
			view.tr("1 Silah Parçacığı") + "\n" + view.tr("Sende %d tane var") % GameManager.weapon_shards)


func _button(n: String, icon: Control, height: float, on_press: Callable) -> Button:
	var r: HBoxContainer = _k.h(10)
	r.add_child(icon)
	r.add_child(_k.lbl("+1", 32, _k.c("text")))
	r.add_child(_k.sp(4))
	var a: HBoxContainer = _k.amt(0, 32, _k.c("price"))
	r.add_child(a)
	var b: Button = _k.row_btn(r, "ghost", height, BTN_W)
	b.name = n
	b.set_meta("price", a.get_meta("label"))
	b.pressed.connect(on_press)
	return b


func _fill(b: Button, cost: int, reason: String, tip: String) -> void:
	var price: Label = b.get_meta("price")
	price.text = str(cost)
	price.add_theme_color_override("font_color", _k.c("bad") if GameManager.gold < cost else _k.c("price"))
	b.disabled = reason != ""
	(b.get_meta("row") as Control).modulate.a = 0.55 if b.disabled else 1.0
	b.tooltip_text = tip + ("\n" + view.tr(reason) if reason != "" else "")


func _on_revives_updated(_left: int) -> void:
	if is_instance_valid(heart) and heart.is_inside_tree():
		refresh()


func _on_buy_heart() -> void:
	if Logic.heart_block_reason() != "":
		return
	GameManager.buy_revive_heart(Logic.heart_gold_cost())
	view.call("on_columns_bought")


func _on_buy_shard() -> void:
	if Logic.buy_shard_with_gold():
		view.call("on_columns_bought")
