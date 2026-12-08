extends RefCounted


const ID := 0
const NAME := "Rastgele"
const DESC := "Oyun başlayınca açık karakterlerinden biri rastgele seçilir."
const ICON := preload("res://assets/ui/random_char.png")
const MP := preload("res://scripts/meta_progress.gd")


static func is_random(char_id: int) -> bool:
	return char_id <= ID


static func pick() -> int:
	var pool: Array = Characters.DEFS.keys().filter(func(id: int) -> bool: return MP.is_unlocked(MP.CHAR, id))
	return int(pool.pick_random()) if not pool.is_empty() else 1


static func net_token() -> int:
	return -pick()


static func resolve(char_id: int) -> int:
	if char_id < ID:
		return -char_id
	return pick() if char_id == ID else char_id


static func display_name(char_id: int) -> String:
	return NAME if is_random(char_id) else str(Characters.get_def(char_id).get("name", ""))
