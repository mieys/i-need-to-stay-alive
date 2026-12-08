extends GridContainer


signal character_picked(char_id: int)

const CardScript: GDScript = preload("res://scripts/menu_character_card.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const LockBadgeScript: GDScript = preload("res://scripts/lock_badge.gd")
const COLUMNS := 6
const H_SEP := 4
const V_SEP := 6

var cards: Dictionary = {}


func build(cols: int = COLUMNS, k: float = 1.0, face: bool = false) -> void:
	columns = cols
	add_theme_constant_override("h_separation", H_SEP)
	add_theme_constant_override("v_separation", V_SEP)
	for child in get_children():
		child.queue_free()
	cards.clear()
	for char_id in Characters.display_ids():
		if not MetaProgressScript.is_unlocked(MetaProgressScript.CHAR, char_id):
			continue
		var card: Control = CardScript.new()
		card.name = "Card%d" % char_id
		add_child(card)
		card.setup(char_id, Characters.get_def(char_id), k, face)
		card.pressed.connect(_on_card_pressed)
		cards[char_id] = card
		if not MetaProgressScript.is_unlocked(MetaProgressScript.CHAR, char_id):
			card.set_locked(true)


static func grid_size(count: int) -> Vector2:
	var rows: int = int(ceil(float(count) / COLUMNS))
	return Vector2(COLUMNS * MenuKit.CARD_SIZE.x + (COLUMNS - 1) * H_SEP, rows * MenuKit.CARD_SIZE.y + (rows - 1) * V_SEP)


func select(char_id: int) -> void:
	for id in cards:
		cards[id].selected = (id == char_id)


func focus_card(char_id: int) -> void:
	if cards.has(char_id):
		(cards[char_id] as Control).grab_focus()


func _on_card_pressed(char_id: int) -> void:
	select(char_id)
	character_picked.emit(char_id)
