extends RefCounted


static var enabled: bool = false
static var merchant_enabled: bool = true


static func set_enabled(value: bool) -> void:
	enabled = value


static func set_merchant_enabled(value: bool) -> void:
	merchant_enabled = value

const SMITHY_NODE := "WeaponShop"
const MERCHANT_NODE := "TravelingMerchant"
const SHOP_NODES: Array[String] = [SMITHY_NODE, MERCHANT_NODE]
const BUILDING_LAYERS: Array[String] = ["ev/Blacksmith", "ev/blacksmith kapı", "ev/baca duman"]
const SHARED_BUILDING_LAYERS: Array[String] = ["ev/Ev ayrıntı", "ev/Ev Çatı 1"]
const BUILDING_CELLS: Rect2i = Rect2i(76, 138, 15, 11)


static func strip_shops(main: Node) -> void:
	if main == null:
		return
	if not merchant_enabled:
		_free_child(main, MERCHANT_NODE)
	if not enabled:
		_free_child(main, SMITHY_NODE)
		strip_building(main.get_node_or_null("Harita"))


static func _free_child(main: Node, node_name: String) -> void:
	var n: Node = main.get_node_or_null(node_name)
	if n != null:
		main.remove_child(n)
		n.free()


static func strip_building(harita: Node) -> void:
	if enabled or harita == null:
		return
	for path: String in BUILDING_LAYERS:
		var layer: Node = harita.get_node_or_null(path)
		if layer != null:
			layer.get_parent().remove_child(layer)
			layer.free()
	for path: String in SHARED_BUILDING_LAYERS:
		var shared := harita.get_node_or_null(path) as TileMapLayer
		if shared == null:
			continue
		for cell: Vector2i in shared.get_used_cells():
			if BUILDING_CELLS.has_point(cell):
				shared.erase_cell(cell)
