extends Node

## Kullanıcı isteği doğrulaması: "haritamdaki 'su' ve 'ev' layerlarını
## collisionshape olarak atar mısın. yani bunların olduğu hiçbirşeye
## hiçkimse giremez yaratıklar orada spawnlanamaz içinden geçemez."
##
## Gerçek çözüm TileSet'e fiziksel collision EKLEMİYOR (bkz. game_manager.gd
## is_position_blocked_by_terrain yorumu - TileSet TÜM katmanlar arasında
## paylaşılıyor ve YATI her bake'te sıfırdan üretiyor) - bunun yerine
## harita_baked.tscn'deki "Su/Su" ve "ev/Ev" katmanlarına doğrudan karo
## sorgusu yapılıyor. Bu testler: (1) çekirdek sorgu fonksiyonunun bilinen
## su/ev/temiz hücrelerde doğru sonuç verdiğini, (2) player.gd'nin hareket engellemesinin hızı iptal ettiğini ve
## C++ EnemyWorld'deki yaratığın orman duvarına girmediğini,
## (3) enemy_spawner.gd'nin su/ev üstüne spawn ETMEDİĞİNİ doğruluyor.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const HaritaScene: PackedScene = preload("res://scenes/harita_baked.tscn")
const EnemySpawnerScript = preload("res://scripts/enemy_spawner.gd")
const EnemyWorldBridgeScript: GDScript = preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const TerrainCollisionScript: GDScript = preload("res://scripts/terrain_collision.gd")

## Bilinen hücreler (bkz. get_tilemap_layout ile doğrulanmış):
## - (8,8) piksel -> tile (0,0): Su/Su katmanında dolu (su).
## - Ev katmanı tile (189,119) -> piksel (3024,1904): dolu (ev duvarı).
## "Temiz" nokta artık sabit bir koordinat DEĞİL (bkz. _find_clear_point_near_house): eskiden
## Ev'in güneyi (3016,1930) "tamamen boş" diye sabitlenmişti, ama orman katmanı
## (plato/uçurum duvarları) sonradan oraya da uzandı (hem önceki hem yeni bake'te
## dolu) ve Tiled'da harita her düzenlendiğinde böyle bir sabit yeniden bayatlar.
const WATER_POINT := Vector2(8.0, 8.0)
const HOUSE_POINT := Vector2(3024.0, 1904.0)



## Zemin eski ana harita (harita_baked.tscn): oyunda yok ama genel çarpışma / yol kuralları onun üstünde sınanıyor.
func _ready() -> void:
	GameManager.selected_map = "ana"


func _inject_map_into_game_manager() -> Node:
	var harita: Node = HaritaScene.instantiate()
	add_child(harita)
	GameManager._terrain_su_layer = harita.get_node("Su/Su")
	GameManager._terrain_ev_layer = harita.get_node("ev/Ev")
	GameManager._terrain_forest_layer = harita.get_node("Orman parçaları/Orman parçaları")
	GameManager._terrain_layers_searched = true
	return harita


func _clear_game_manager_map() -> void:
	GameManager._terrain_su_layer = null
	GameManager._terrain_ev_layer = null
	GameManager._terrain_forest_layer = null
	GameManager._terrain_layers_searched = false


## Orman katmanında, HEMEN ÜSTÜNDEKİ komşusu (kuzey) boş olan bir hücre bulur ve
## {"wall": duvar hücresinin dünya merkezi, "above": duvarın hemen üstündeki
## boş hücrenin, duvara 1px kala dünya konumu} döner. Koridorun her iki yanı da
## boş olsun diye kuzey ve güney komşu kontrol edilir (dikey yaklaşma testi).
func _find_forest_wall_from_above(forest: TileMapLayer) -> Dictionary:
	for cell: Vector2i in forest.get_used_cells():
		if not Rect2i(4, 4, 248, 248).has_point(cell):
			continue ## dış çerçeve (madde 119) hücreleri değil, eski oyun alanındaki duvar parçaları
		var north: Vector2i = cell + Vector2i(0, -1)
		if forest.get_cell_source_id(north) != -1:
			continue
		var wall_top_y: float = forest.to_global(forest.map_to_local(cell)).y - 8.0
		var center_x: float = forest.to_global(forest.map_to_local(cell)).x
		return {"wall": forest.to_global(forest.map_to_local(cell)), "above": Vector2(center_x, wall_top_y - 1.0)}
	return {}


## Orman katmanında olmayan ve su/ev katmanlarında da olmayan boş bir hücrenin dünya merkezi.
func _find_clear_point(forest: TileMapLayer) -> Vector2:
	for x in range(100, 140):
		var cell := Vector2i(x, 128)
		var pos: Vector2 = forest.to_global(forest.map_to_local(cell))
		if not GameManager.is_position_blocked_by_terrain(pos):
			return pos
	return Vector2(-1.0, -1.0)


func test_forest_layer_is_found_and_blocks_its_own_cells() -> void:
	var harita: Node = _inject_map_into_game_manager()
	var forest: TileMapLayer = GameManager.get_forest_layer()
	assert(forest != null, "GameManager.get_forest_layer() 'Orman parçaları/Orman parçaları' katmanını bulamadı")
	assert(forest.get_used_cells().size() > 1000, "Orman katmanı beklenenden çok boş: %d hücre" % forest.get_used_cells().size())

	for cell: Vector2i in forest.get_used_cells().slice(0, 50):
		var center: Vector2 = forest.to_global(forest.map_to_local(cell))
		assert(GameManager.is_position_blocked_by_forest(center), "Orman karosu blok sayılmadı: %s" % str(cell))
		assert(GameManager.is_position_blocked_by_terrain(center), "is_position_blocked_by_terrain orman karosunu içermeli: %s" % str(cell))

	var clear: Vector2 = _find_clear_point(forest)
	assert(clear.x >= 0.0, "Test için boş bir nokta bulunamadı")
	assert(not GameManager.is_position_blocked_by_forest(clear), "Boş hücre orman olarak algılandı: %s" % str(clear))

	harita.queue_free()
	_clear_game_manager_map()


func test_forest_absent_means_never_blocked() -> void:
	_clear_game_manager_map()
	GameManager._terrain_layers_searched = true ## harita sahnede yok (ana menü): sorgu bulamayıp false dönmeli
	assert(GameManager.get_forest_layer() == null, "Harita yokken orman katmanı null olmalı")
	assert(GameManager.is_position_blocked_by_forest(Vector2(100.0, 100.0)) == false, "Harita yokken hiçbir nokta bloklu olmamalı")
	_clear_game_manager_map()


func test_player_blocked_moving_into_forest_but_free_sideways() -> void:
	var harita: Node = _inject_map_into_game_manager()
	var forest: TileMapLayer = GameManager.get_forest_layer()
	var found: Dictionary = _find_forest_wall_from_above(forest)
	assert(not found.is_empty(), "Test için üstü boş bir orman duvarı hücresi bulunamadı")

	var player = PlayerScene.instantiate()
	add_child(player)
	player.global_position = found["above"]
	## Duvara doğru (güney, +y) hareket: probe orman karosuna düşer, y hızı iptal olmalı.
	player.velocity = Vector2(0.0, 50.0)
	player._block_movement_into_terrain()
	assert(player.velocity.y == 0.0, "Oyuncu orman duvarına doğru hareket ederken engellenmedi (y hız iptal edilmeliydi)")

	## Duvardan UZAĞA (kuzey) hareket: engellenmemeli.
	player.velocity = Vector2(0.0, -50.0)
	player._block_movement_into_terrain()
	assert(player.velocity.y == -50.0, "Oyuncu duvardan uzaklaşırken engellendi")

	player.queue_free()
	harita.queue_free()
	_clear_game_manager_map()


func test_player_already_inside_forest_can_walk_out() -> void:
	var harita: Node = _inject_map_into_game_manager()
	var forest: TileMapLayer = GameManager.get_forest_layer()
	var cell: Vector2i = forest.get_used_cells()[0]

	var player = PlayerScene.instantiate()
	add_child(player)
	player.global_position = forest.to_global(forest.map_to_local(cell))
	player.velocity = Vector2(50.0, 50.0)
	player._block_movement_into_terrain()
	assert(player.velocity == Vector2(50.0, 50.0),
		"Zaten duvarın içindeki oyuncu kısıtlanmamalı (yoksa sonsuza dek hapsolur): %s" % str(player.velocity))

	player.queue_free()
	harita.queue_free()
	_clear_game_manager_map()


## Yaratık yeniden yazımı (2026-10-03): yaratık hareketi + orman duvarı probu C++ EnemyWorld'de (enemy.gd'deki eski
## _block_movement_into_terrain silindi). Test düğümü current_scene olduğu için yaratık kaydolur; köprüyü elle adımlarız.
func _step_bridge(frames: int, each: Callable = Callable()) -> void:
	var b: Node = EnemyWorldBridgeScript._instance
	b.set_physics_process(false)
	for i in frames:
		b._physics_process(1.0 / 60.0)
		if each.is_valid():
			each.call()
	b.set_physics_process(true)


func test_enemy_blocked_by_forest_and_free_when_inside() -> void:
	var harita: Node = _inject_map_into_game_manager()
	var forest: TileMapLayer = GameManager.get_forest_layer()
	var found: Dictionary = _find_forest_wall_from_above(forest)
	assert(not found.is_empty(), "Test için üstü boş bir orman duvarı hücresi bulunamadı")

	## Duvarın hemen altına (ardına) bir hedef: yaratık düz aşağı yürümek ister, duvara GİRMEMELİ.
	var target := Node2D.new()
	target.add_to_group("player")
	add_child(target)
	target.global_position = found["wall"] + Vector2(0.0, 160.0)
	var enemy = EnemyScene.instantiate()
	add_child(enemy)
	enemy.global_position = found["above"] + Vector2(0.0, -12.0)
	await get_tree().process_frame ## köprü ertelenerek eklenir
	var world: Object = enemy._ew_world
	assert(world != null, "Yaratık C++'a kaydolmalı")
	var entered: Array = [0]
	_step_bridge(120, func() -> void:
		if world.call("is_solid_at", enemy.global_position):
			entered[0] += 1)
	assert(entered[0] == 0, "Yaratık orman duvarına girdi (%d kare)" % entered[0])

	## Zaten duvarın içindeki yaratık hapsolmamalı (prob içerideyken atlanır, kendi çıkar).
	enemy.global_position = found["wall"]
	_step_bridge(2)
	var p0: Vector2 = enemy.global_position
	_step_bridge(60)
	assert(enemy.global_position.distance_to(p0) > 4.0, "Duvarın içindeki yaratık sonsuza dek hapsolmamalı")

	target.queue_free()
	enemy.queue_free()
	harita.queue_free()
	_clear_game_manager_map()

func test_spawner_never_picks_forest_position() -> void:
	var harita: Node = _inject_map_into_game_manager()
	var forest: TileMapLayer = GameManager.get_forest_layer()
	var found: Dictionary = _find_forest_wall_from_above(forest)
	assert(not found.is_empty(), "Test için üstü boş bir orman duvarı hücresi bulunamadı")
	## Merkez duvarın hemen üstü: halka (40-120px) çoğunlukla açık alana düşer, spawner
	## orman karolarına denk gelen adayları reddedip yeniden denemeli (en fazla 10 deneme).
	var center: Vector2 = found["above"]

	var spawner = EnemySpawnerScript.new()
	add_child(spawner)
	spawner.min_spawn_distance = 40.0
	spawner.max_spawn_distance = 120.0
	for _i in range(40):
		var pos: Vector2 = spawner._random_spawn_position(center, false)
		assert(not GameManager.is_position_blocked_by_forest(pos), "Spawner orman duvarının üstüne bir pozisyon seçti: %s" % str(pos))

	spawner.queue_free()
	harita.queue_free()
	_clear_game_manager_map()


## HOUSE_POINT'e EN YAKIN, su/ev/orman katmanlarının HİÇBİRİNDE dolu olmayan hücrenin
## dünya merkezi (yoksa Vector2.INF). Katmanlara doğrudan bakar, test edilen
## GameManager.is_position_blocked_by_terrain'i kullanmaz.
func _find_clear_point_near_house(harita: Node) -> Vector2:
	var layers: Array = [harita.get_node("Su/Su"), harita.get_node("ev/Ev"), harita.get_node("Orman parçaları/Orman parçaları")]
	var ev: TileMapLayer = layers[1]
	var origin_cell: Vector2i = ev.local_to_map(ev.to_local(HOUSE_POINT))
	for r: int in range(1, 60):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var world: Vector2 = ev.to_global(ev.map_to_local(origin_cell + Vector2i(dx, dy)))
				var clear: bool = true
				for layer: TileMapLayer in layers:
					if layer.get_cell_source_id(layer.local_to_map(layer.to_local(world))) != -1:
						clear = false
						break
				if clear:
					return world
	return Vector2.INF


func test_is_position_blocked_by_terrain_core_lookup() -> void:
	var harita: Node = _inject_map_into_game_manager()

	assert(GameManager.is_position_blocked_by_terrain(WATER_POINT) == true,
		"Su karosu blok olarak algılanmadı")
	assert(GameManager.is_position_blocked_by_terrain(HOUSE_POINT) == true,
		"Ev karosu blok olarak algılanmadı")
	var clear_point: Vector2 = _find_clear_point_near_house(harita)
	assert(clear_point != Vector2.INF, "Ev'in yakınında su/ev/orman olmayan temiz bir hücre bulunamadı")
	assert(GameManager.is_position_blocked_by_terrain(clear_point) == false,
		"Temiz (su/ev/orman olmayan) hücre yanlışlıkla blok sayıldı: %s" % str(clear_point))

	harita.queue_free()
	_clear_game_manager_map()


## DÜZELTME (kullanıcı bildirimi: "aşırı geniş olmuş" - probe_dist artık
## sabit 10.0, gövde yarıçapına bağlı değil) - test noktası artık ev
## duvarının (satır 119, dünya y:1904-1920) HEMEN güneyinde (y=1921, sadece
## 1px mesafede) - 10px'lik küçük yoklama bu mesafeden duvara ulaşabiliyor.
const HOUSE_ADJACENT_POINT := Vector2(3016.0, 1921.0)


## SU/BİNA/AĞAÇ/MADEN ENGELİ AÇIK (kullanıcı isteği 2026-10-08: "collision shapeleri herşey için yeniden hesapla"; 2026-10-03'ten beri bilerek kapalıydı) -
## ayrıntılı yürüme/yaratık/sis testleri tests/test_terrain_collision_objects.gd'de; burada eski iki testin yeni kuralı: bina tabanı hücresine doğru yürüyen
## oyuncunun hızı iptal edilir, sudaki hücre C++ yaratık ızgarasında engeldir.
func test_player_is_blocked_by_a_house_base_cell_now_that_house_collision_is_on() -> void:
	var harita: Node = _inject_map_into_game_manager()
	var forest: TileMapLayer = GameManager.get_forest_layer()
	TerrainCollisionScript.reset()
	TerrainCollisionScript.ensure(forest)
	var houses: Array = TerrainCollisionScript.by_category.get("houses", [])
	assert(not houses.is_empty(), "bina tabanı hücresi bulunamadı")
	var player = PlayerScene.instantiate()
	add_child(player)
	var done: bool = false
	for c: Vector2i in houses:
		## Hücrenin HEMEN altında (hücre dışında) dur; 10 px'lik yoklama hücrenin içine düşer.
		var start: Vector2 = forest.to_global(forest.map_to_local(c)) + Vector2(0.0, 10.0)
		if GameManager.is_position_blocked_by_walls(start) or not GameManager.is_position_blocked_by_walls(start + Vector2(0.0, -10.0)):
			continue
		player.global_position = start
		player.velocity = Vector2(0.0, -50.0)
		player._block_movement_into_terrain()
		assert(player.velocity.y == 0.0, "Ev tabanına doğru yürüyen oyuncunun hızı iptal edilmeli")
		done = true
		break
	assert(done, "denenecek bir ev tabanı hücresi bulunamadı")
	player.queue_free()
	harita.queue_free()
	_clear_game_manager_map()


func test_enemy_is_blocked_by_water_now_that_water_collision_is_on() -> void:
	var harita: Node = _inject_map_into_game_manager()
	var enemy = EnemyScene.instantiate()
	add_child(enemy)
	await get_tree().process_frame
	_step_bridge(1) ## ızgara köprüye yüklensin
	## C++ engel ızgarası orman + su/bina/ağaç/maden: su noktası (8,8) hücresi hareket için engel olmalı (görüşü kesmez, bkz. test_terrain_collision_objects).
	var forest: TileMapLayer = GameManager.get_forest_layer()
	var water_root_cell: Vector2i = TerrainCollisionScript.by_category.get("water", [Vector2i.ZERO])[0]
	assert(bool(enemy._ew_world.call("is_solid_at", forest.to_global(forest.map_to_local(water_root_cell)))),
		"Su engeli açıkken yaratık için su hücresi engel sayılmalı")
	enemy.queue_free()
	harita.queue_free()
	_clear_game_manager_map()


## Su üstünde duran AMA çevresindeki (10-40 px) noktaların >= %75'i açık olan bir nokta (nehir kıyısı). WATER_POINT (8,8) kuzeybatı deniz köşesi: 2026-10-13 dış çerçeve (madde 119)
## sonrası etrafı tamamen su/engel; eskiden harita dışı 'serbest' sayıldığı için spawner orada başarılı oluyordu.
func _find_water_edge_point(harita: Node) -> Vector2:
	var su: TileMapLayer = harita.get_node("Su/Su")
	for cell: Vector2i in su.get_used_cells():
		if cell.x < 20 or cell.y < 20 or cell.x > 235 or cell.y > 235:
			continue
		var c: Vector2 = su.to_global(su.map_to_local(cell))
		if not GameManager.is_position_blocked_by_terrain(c):
			continue
		var free: int = 0
		var total: int = 0
		for ang in range(0, 360, 30):
			for dist in [14.0, 26.0, 38.0]:
				total += 1
				if not GameManager.is_position_blocked_by_terrain(c + Vector2.from_angle(deg_to_rad(float(ang))) * dist):
					free += 1
		if free >= int(total * 0.75):
			return c
	return Vector2.ZERO


func test_spawner_never_picks_water_or_house_position() -> void:
	var harita: Node = _inject_map_into_game_manager()

	var spawner = EnemySpawnerScript.new()
	add_child(spawner)
	spawner.min_spawn_distance = 10.0
	spawner.max_spawn_distance = 40.0

	## Su noktasının hemen yanında bir "oyuncu" merkezi seçip defalarca
	## spawn pozisyonu üretiyoruz - hiçbiri su/ev üstüne düşmemeli.
	var center: Vector2 = _find_water_edge_point(harita)
	assert(center != Vector2.ZERO, "çevresi çoğunlukla açık bir su noktası bulundu")
	for _i in range(30):
		var pos: Vector2 = spawner._random_spawn_position(center, false)
		assert(not GameManager.is_position_blocked_by_terrain(pos),
			"Spawner su/ev üstüne bir pozisyon seçti: %s" % str(pos))

	spawner.queue_free()
	harita.queue_free()
	_clear_game_manager_map()


## Hata defteri 2026-11-14: Oakley'nin otomatik çiçeği su / engel içine düşüyordu. Kıyıda duran Oakley'nin çiçeği hep yürünür zemine düşer.
func test_oakley_auto_flower_never_lands_in_water() -> void:
	var harita: Node = _inject_map_into_game_manager()
	var forest: TileMapLayer = GameManager.get_forest_layer()
	TerrainCollisionScript.reset()
	TerrainCollisionScript.ensure(forest)
	var center: Vector2 = _find_water_edge_point(harita)
	assert(center != Vector2.ZERO, "kıyı noktası bulunamadı")
	## Oakley kıyıda (suyun hemen yanındaki açık zeminde) durur
	var origin: Vector2 = Vector2.ZERO
	for ang in range(0, 360, 30):
		var p: Vector2 = center + Vector2.from_angle(deg_to_rad(float(ang))) * 26.0
		if not GameManager.is_position_blocked_by_walls(p):
			origin = p
			break
	assert(origin != Vector2.ZERO, "kıyıda açık zemin yok")
	var PlayerScript: GDScript = preload("res://scripts/player.gd")
	var hit_water_before: int = 0
	for _i in range(200):
		var pos: Vector2 = PlayerScript.oakley_flower_auto_drop_pos(origin)
		assert(not GameManager.is_position_blocked_by_walls(pos), "çiçek engele/suya düştü: %s" % str(pos))
		assert(pos.distance_to(origin) <= PlayerScript.OAKLEY_FLOWER_DROP_RADIUS + 0.01)
		## eski yol (denetimsiz rastgele nokta) burada suya düşebiliyor muydu - testin anlamlı olduğunun kanıtı
		var raw: Vector2 = origin + Vector2.from_angle(randf() * TAU) * randf_range(0.0, PlayerScript.OAKLEY_FLOWER_DROP_RADIUS)
		if GameManager.is_position_blocked_by_walls(raw):
			hit_water_before += 1
	assert(hit_water_before > 0, "kıyı noktası suya yeterince yakın değil, test anlamsız")
	harita.queue_free()
	_clear_game_manager_map()
