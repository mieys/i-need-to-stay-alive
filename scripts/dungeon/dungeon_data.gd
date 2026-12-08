extends Resource
class_name DungeonData


const CELL_EMPTY := 0
const CELL_WALL := 1
const CELL_SOLID := 2
const CELL_HIDE := 3
const CELL_GATE := 4
const CELL_WATER := 5

@export var id: String = ""
@export var title: String = ""
@export var size: Vector2i = Vector2i.ZERO
@export var cells: PackedByteArray = PackedByteArray()
@export var objects: Array = []


func cell_at(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y:
		return CELL_WALL
	return cells[c.y * size.x + c.x]


func objects_of(type: String) -> Array:
	var out: Array = []
	for o: Dictionary in objects:
		if str(o.get("type", "")) == type:
			out.append(o)
	return out
