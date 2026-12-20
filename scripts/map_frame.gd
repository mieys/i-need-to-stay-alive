extends RefCounted


const MapProfilesScript := preload("res://scripts/map_profiles.gd")

const PLAY_CELLS := Rect2i(0, 0, 256, 256)
const RING_X := 32
const RING_Y := 20
const PATH_RING_KEEP := 8


static func in_path_grid(cell: Vector2i) -> bool:
	return play_cells().grow(PATH_RING_KEEP).has_point(cell)


static func play_cells_of(harita: Node) -> Rect2i:
	if harita != null and harita.has_meta(&"oyun_alani"):
		return harita.get_meta(&"oyun_alani")
	return play_cells()


static func play_cells() -> Rect2i:
	var p: Dictionary = MapProfilesScript.current()
	if p.has("oyun_alani"):
		return p["oyun_alani"]
	return PLAY_CELLS
