extends Node

## SUYA DÜŞEN ÖDÜLLER KARAYA ÇEKİLİR (kullanıcı 2026-11-30: "suya düşen ödüllerin karaya yavaşça çekilmesini istiyorum"). Yerdeki her eşya
## doğunca watch() ile buraya yazılır (drop_attraction.gd place_on_ground + chest_drop.gd); DELAY sn sonra bir kez bakılır: karadaysa listeden
## çıkar (sonraki karelerde maliyeti yok), suda / dış adacıktaysa en yakın karaya SPEED hızıyla süzülür. Yalnız denizli ada haritasında
## (island_safety.gd). Host'un gerçek eşyası da istemcinin görsel kopyası da aynı haritadan aynı hedefi hesaplar: ağ mesajı yok.
## Uyuyan (fiziği kapalı) eşya da buradan taşınır; mıknatısla çekilen ve açılan sandık atlanır.

const IslandSafety := preload("res://scripts/island_safety.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

const DELAY := 0.6 ## suya düştüğü görünsün
const SPEED := 28.0 ## dünya px/sn (yürüme ~82)
const ACCEL := 28.0 ## ilk saniyede hızlanır

static var _ticker: Node = null

var _items: Array = [] ## {"drop": Node2D, "age": float, "speed": float, "to": Vector2}


static func watch(drop: Node2D) -> void:
	if not MapProfilesScript.creatures_from_sea() or drop == null or not drop.is_inside_tree():
		return
	if _ticker == null or not is_instance_valid(_ticker) or _ticker.is_queued_for_deletion():
		_ticker = (load("res://scripts/drop_shore_drift.gd") as GDScript).new()
		_ticker.name = "DropShoreDrift"
		drop.get_tree().root.add_child.call_deferred(_ticker)
	_ticker.get("_items").append({"drop": drop, "age": 0.0, "speed": 0.0, "to": Vector2.INF})


func _physics_process(delta: float) -> void:
	for i in range(_items.size() - 1, -1, -1):
		if not _step(_items[i], delta):
			_items.remove_at(i)


## false = listeden çıkar.
func _step(item: Dictionary, delta: float) -> bool:
	var raw: Variant = item["drop"] ## tipsiz: silinmiş düğüm tipli değişkene atanamaz
	if not is_instance_valid(raw):
		return false
	var drop: Node2D = raw as Node2D
	if drop.is_queued_for_deletion() or not drop.is_inside_tree():
		return false
	item["age"] = float(item["age"]) + delta
	if float(item["age"]) < DELAY or drop.get("is_magnetized") == true or drop.get("_is_opening") == true:
		return true
	var to: Vector2 = item["to"]
	if to == Vector2.INF:
		if not IslandSafety.is_drop_stranded(drop.global_position):
			return false
		to = IslandSafety.nearest_landing(drop.global_position)
		if to == Vector2.INF:
			return false
		item["to"] = to
	item["speed"] = minf(float(item["speed"]) + ACCEL * delta, SPEED)
	var next: Vector2 = drop.global_position.move_toward(to, float(item["speed"]) * delta)
	drop.global_position = next
	return next != to
