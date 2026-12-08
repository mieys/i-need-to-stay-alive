extends RefCounted

static var map: bool = false
static var clouds: bool = false
static var entities: bool = true


static func set_all(value: bool) -> void:
	map = value
	clouds = value
	entities = value
