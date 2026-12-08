extends Node

## Düşük can hırpalanması (madde 896): kaplama can eşiğin altına inince gövdenin çocuğu olarak doğar, gövdenin karesini izler,
## can dolunca / ölünce / gövdede başka materyal varken gizlenir; gövdenin materyaline HİÇ dokunmaz (Talon/Hadime formu,
## death_blood "materyal boşsa tak" kuralıyla çalışır). Yerel oyuncu VE kukla aynı sync çağrısını yapmalı (MP iki-yer).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemoteScene: PackedScene = preload("res://scenes/remote_player.tscn")
const LowHpWounds := preload("res://scripts/low_hp_wounds.gd")

var _spawned: Array[Node] = []


func _cleanup() -> void:
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _overlay(host: Node) -> Node:
	var o = host.get_meta(LowHpWounds.META) if host.has_meta(LowHpWounds.META) else null
	return o if o != null and is_instance_valid(o) else null


func test_damage_curve() -> void:
	assert(is_equal_approx(LowHpWounds.damage_for_ratio(1.0), 0.0), "tam can: leke yok")
	assert(is_equal_approx(LowHpWounds.damage_for_ratio(0.75), 0.0), "%75: daha başlamadı")
	assert(LowHpWounds.damage_for_ratio(0.6) > 0.0, "%60: ilk leke")
	assert(is_equal_approx(LowHpWounds.damage_for_ratio(0.425), 0.5), "%42,5: yarı")
	assert(is_equal_approx(LowHpWounds.damage_for_ratio(0.10), 1.0), "%10: tam")
	assert(is_equal_approx(LowHpWounds.damage_for_ratio(0.0), 1.0), "0: tam (taşmaz)")


func test_local_player_overlay_lifecycle() -> void:
	NetworkManager.is_multiplayer_active = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	var body: AnimatedSprite2D = p.get("anim")
	assert(body != null, "oyuncunun gövde sprite'ı")
	var mat_before: Material = body.material
	p.max_health = 100.0
	p.health = 100.0
	LowHpWounds.sync(p)
	assert(_overlay(p) == null, "tam canda kaplama doğmaz")
	p.health = 30.0
	LowHpWounds.sync(p)
	var o: AnimatedSprite2D = _overlay(p)
	assert(o != null and o.get_parent() == body, "can düşünce gövdenin çocuğu olarak doğar")
	assert(body.material == mat_before, "gövdenin materyaline dokunmaz")
	assert(o.visible and o.is_processing(), "can düşükken görünür ve kareyi izler")
	var dmg: float = float((o.material as ShaderMaterial).get_shader_parameter("damage"))
	assert(is_equal_approx(dmg, LowHpWounds.damage_for_ratio(0.3)), "shader'a hasar oranı gider: %s" % dmg)
	assert(o.sprite_frames == body.sprite_frames and o.animation == body.animation and o.frame == body.frame, "aynı kare")
	assert(o.offset == body.offset and o.flip_h == body.flip_h, "aynı ofset/çevirme")
	## Gövde başka bir kareye geçince kaplama da geçer (her karede _follow).
	var n: int = body.sprite_frames.get_frame_count(body.animation)
	if n > 1:
		body.frame = (body.frame + 1) % n
		o.call("_follow")
		assert(o.frame == body.frame, "kareyi izler")
	## Başka bir sistem gövdeye materyal takarsa (form/hayalet) kaplama gizlenir, materyal geri kalkınca döner.
	body.material = ShaderMaterial.new()
	o.call("_follow")
	assert(not o.visible, "gövdede başka materyal varken gizli")
	body.material = mat_before
	o.call("_follow")
	assert(o.visible, "materyal kalkınca geri gelir")
	## Can dolunca gizlenir ve kareyi izlemeyi bırakır.
	p.health = 100.0
	LowHpWounds.sync(p)
	assert(not o.visible and not o.is_processing(), "can dolunca gizli")
	## Ölü/yere düşmüş: death_blood devralır.
	p.health = 20.0
	LowHpWounds.sync(p)
	assert(o.visible, "yeniden düşünce görünür")
	p.is_dead = true
	LowHpWounds.sync(p)
	assert(not o.visible, "ölüyken gizli (death_blood devralır)")
	p.is_dead = false
	_cleanup()


func test_remote_puppet_gets_same_overlay() -> void:
	var r: Node2D = RemoteScene.instantiate()
	add_child(r)
	_spawned.append(r)
	r.set("peer_id", 77)
	r.set("max_health", 200.0)
	r.set("health", 40.0)
	LowHpWounds.sync(r)
	var o: AnimatedSprite2D = _overlay(r)
	assert(o != null and o.get_parent() == r.get("anim"), "kuklada da gövdenin çocuğu")
	var seed_v: float = float((o.material as ShaderMaterial).get_shader_parameter("seed"))
	assert(is_equal_approx(seed_v, float(77 % 50)), "leke düzeni kuklada peer_id'den (her istemcide aynı)")
	_cleanup()


## MP iki-yer: iki taraf da sync'i çağırmalı - biri unutulursa diğer oyuncunun ekranında lekeler hiç görünmez.
func test_both_sides_call_sync() -> void:
	for path in ["res://scripts/player.gd", "res://scripts/remote_player.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		assert(src.contains("LowHpWounds.sync(self)"), "%s LowHpWounds.sync(self) çağırmalı" % path)
	var warm: String = FileAccess.get_file_as_string("res://scripts/fx_warmup.gd")
	assert(warm.contains("res://shaders/low_hp_wounds.gdshader"), "shader açılışta ısıtılmalı (ilk can kaybında takılma)")
