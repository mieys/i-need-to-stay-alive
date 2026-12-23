extends RefCounted


const PATH := "user://last_loadout.cfg"
const MP := preload("res://scripts/meta_progress.gd")
const WC := preload("res://scripts/weapon_catalog.gd")
const PC := preload("res://scripts/pet_catalog.gd")
const SS := preload("res://scripts/spiritual_skills.gd")


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("last", "char", GameManager.selected_char_id)
	c.set_value("last", "pet", GameManager.selected_pet)
	c.set_value("last", "weapon", GameManager.selected_start_weapon)
	var spirit: String = GameManager.selected_spiritual
	if spirit == SS.DEFAULT_ID and SS.parked_id != "":
		spirit = SS.parked_id
	c.set_value("last", "spirit", spirit)
	c.save(PATH)


static func park_saved_spirit() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	var s: String = str(c.get_value("last", "spirit", ""))
	if SS.MULTIPLAYER_ONLY.has(s) and MP.is_unlocked(MP.SPIRIT, s):
		SS.parked_id = s


static func load_valid() -> Dictionary:
	var c := ConfigFile.new()
	var ok: bool = c.load(PATH) == OK
	var cid: int = int(c.get_value("last", "char", GameManager.selected_char_id)) if ok else GameManager.selected_char_id
	if not Characters.DEFS.has(cid) or not MP.is_unlocked(MP.CHAR, cid):
		cid = 1
	var w: String = str(c.get_value("last", "weapon", "")) if ok else GameManager.selected_start_weapon
	if not WC.is_valid(w) or not MP.is_unlocked(MP.WEAPON, w):
		w = WC.DEFAULT_KEY
	var p: String = str(c.get_value("last", "pet", "")) if ok else GameManager.selected_pet
	if not PC.is_playable(p) or not MP.is_unlocked(MP.PET, p):
		p = PC.DEFAULT_KEY
	var s: String = str(c.get_value("last", "spirit", "")) if ok else GameManager.selected_spiritual
	if not SS.is_valid(s) or not MP.is_unlocked(MP.SPIRIT, s):
		s = SS.DEFAULT_ID
	return {"char": cid, "pet": p, "weapon": w, "spirit": s}


static func summary(lo: Dictionary) -> String:
	return "%s, %s, %s" % [str(Characters.get_def(int(lo["char"])).get("name", "")), PC.display_name(str(lo["pet"])),
			WC.display_name(str(lo["weapon"]))]


static func apply(lo: Dictionary) -> void:
	GameManager.set_run_character(int(lo["char"]))
	GameManager.selected_pet = str(lo["pet"])
	GameManager.selected_start_weapon = str(lo["weapon"])
	SS.parked_id = ""
	GameManager.selected_spiritual = SS.resolve_for_mode(str(lo["spirit"]), true)
