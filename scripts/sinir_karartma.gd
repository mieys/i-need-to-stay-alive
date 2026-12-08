extends RefCounted


const PX := 4
const TILE := 16.0
const Z := 30


static func create(profile: Dictionary) -> Sprite2D:
	var path: String = str(profile.get("sinir_karartma", ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var s := Sprite2D.new()
	s.name = "SinirKarartma"
	s.texture = load(path) as Texture2D
	s.centered = false
	s.scale = Vector2.ONE * (TILE / float(PX))
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.z_index = Z
	return s
