extends Node2D
class_name OakleyBeeGuard

## Yaratık aday sorgusu (yeni yolda C++ ızgarası, eski yolda tüm "enemies" grubu; süzgeçler çağıranda aynen kalır).
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

## Oakley Q - Arı Sürüsü (skill id 33).
##
## Kullanıcı istekleri (2026-09-25): "oakleyin arı yeteneğini siliyoruz artık oakley arı yeteneğini açtığında kendisini
## takip eden minik arılar olsun ve kendisine yaklaşan düşmanları zehirleyip onları geriye itsin" + ardından "arılar
## düşmanlara saldırmamalı geniş bir şekilde karakterin etrafını sarmalı yaklaşanlar alandan etkilenip öyle hasar almalı".
## Eski sabit bal peteği alanı silindi; ilk sürümdeki "arı yaratığa dalıp sokar" davranışı da kaldırıldı.
##
## NASIL: bu düğüm Oakley'nin (ya da diğer ekranlarda kuklasının) ÇOCUĞU - sürü onunla birlikte yürür. BEE_COUNT minik arı
## karakterin etrafında GENİŞ, katmanlı bir halka halinde döner (her arının kendi yarıçapı/hızı). Halkanın alanına
## (ayak hizasından GUARD_RADIUS) giren yaratığa SÜRÜ HÜCUMU yapılır (kullanıcı 2026-12-01: "itiş arıların yaratıklara birleşip
## itmesiyle olsun, etrafta dolanıp hiçbir şey yapmadan itiyormuş gibi görünmesin"): halkadan en yakın CHARGE_BEES arı ayrılır,
## yaratığa doğru bir noktada KÜME olur (GATHER_TIME), küme halinde yaratığa dalar (DASH_TIME) ve ÇARPTIĞI AN bir arı zehri yükü
## (enemy.gd apply_bee_poison - eski alanla AYNI yük/hasar kuralı) + dışarı doğru geri itme (apply_knockback_distance) uygulanır;
## arılar sekip halkaya döner (RETURN_TIME). Boşta arı yoksa (kalabalık) yaratık bir sonraki karede yeniden denenir - itiş HER ZAMAN
## görünür bir çarpmayla gelir. Yaratığın üstünde efekt BIRAKILMAZ (kullanıcı isteği 2026-11-30, eski yeşil "sokma" halkası
## kaldırıldı). Aynı yaratık en fazla STING_INTERVAL'de bir hedeflenir (hücum çıkışından sayılır).
##
## SENKRON (CLAUDE.md): player.gd _play_and_broadcast_skill_fx bu sahneyi kasterde VE diğer oyunculardaki kuklasında kurar
## (yörünge formülü aynı, zamanla belirlenir). Etki (zehir/itme) SADECE kasterin kendi kopyasında (yerel oyuncu = "player"
## grubu) hesaplanır; uzak kopya sadece sürüyü çizer. Zehir/itme enemy.gd'de zaten host'a yönlenir. Hücum kasterde başlar ve
## "oakley_bee_charge" oyuncu efektiyle (arı sıraları + yaratığın ağ kimliği) uzak kopyaya gider: orada AYNI arılar aynı yaratığa
## dalar (remote_charge, etkisiz). Paket kaybolursa uzak ekranda o tek hücum görünmez, itiş yine host'tan gelir.
##
## Görseller tools/gen_oakley_fx.py: bee_tiny (minik arı), bee_swarm_burst (açılış).

const TEXEL := 1.212
const BEE_FRAMES := preload("res://assets/fx/oakley/bee_tiny_frames.tres")
const BURST_FRAMES := preload("res://assets/fx/oakley/bee_swarm_burst_frames.tres")
const BUZZ_PATH := "res://assets/audio/oakley/oakley_bees.wav"
const BUZZ_GAP := 0.8
const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")

## SKILL_TIMING[33] "duration" ile aynı (player.gd) - açıklama metni characters.gd DEFS[2] "skill_desc".
const DURATION := 10.0
const BEE_COUNT := 14
## Ayak hizasından ölçülen etki yarıçapı (dünya birimi) - arı halkasının dış kenarı da buraya yakın döner.
const GUARD_RADIUS := 130.0
const STING_INTERVAL := 1.0
const KNOCKBACK_DISTANCE := 70.0
## Etki başına bir zehir yükü: saldırı gücünün %20'si, 4 sn'ye yayılı (enemy.gd apply_bee_poison / BEE_POISON_*).
const DAMAGE_RATIO_PER_STACK := 0.20
const LEAVE_TIME := 0.5
const FEET := Vector2(0.0, 30.0)
## Halka: ayak hizasının biraz üstünde (arılar havada), zemin düzleminde yassı elips; arılar iç/dış katmanlara dağılır.
const ORBIT_CENTER := Vector2(0.0, 12.0)
const ORBIT_RX_MIN := 58.0
const ORBIT_RX_MAX := 118.0
const ORBIT_FLATTEN := 0.5
## bee_swarm_burst karesi 64x56, gövde ortası (32,30) - kare merkezi (32,28); gövde ortası kökün ~8 birim üstü.
const BURST_OFFSET := Vector2(0.0, -8.0 - 2.0 * TEXEL)
## Sürü hücumu (2026-12-01): hücum başına arı sayısı (boşta en az CHARGE_MIN_BEES varsa daha azıyla da çıkar), evreler (sn).
const CHARGE_BEES := 3
const CHARGE_MIN_BEES := 2
const GATHER_TIME := 0.14 ## halkadan kopup kümelenme
const DASH_TIME := 0.13 ## küme halinde yaratığa dalış (hızlanarak)
const RETURN_TIME := 0.34 ## çarpıp sekme + halkaya dönüş
## Kümelenme noktası: arıların ortası ile yaratık arasındaki yolun bu oranı. Küme yarıçapı (yerel birim, dalışta daralır).
const RALLY_T := 0.3
const CLUSTER_R := 3.5
## Çarpma noktası yaratığın ayağı değil gövdesi (dünya birimi).
const HIT_LIFT := Vector2(0.0, -8.0)
## Arı durumu ("st"): yörüngede / hücumda / dönüşte.
const ST_ORBIT := 0
const ST_CHARGE := 1
const ST_RETURN := 2

var _host: Node2D = null
var _authority: bool = false
var _damage_bonus: float = 0.0
var _t: float = 0.0
var _leave_t: float = -1.0
var _bees: Array = [] ## Dictionary: node, phase, speed, radius, wob, st, rk (dönüş zamanı), rfrom (dönüş başı)
var _recent: Dictionary = {} ## yaratık instance_id -> kalan bekleme
## Süren hücumlar: {"enemy", "bees": PackedInt32Array, "from": Array[Vector2], "k", "rally" (yerel), "wpos" (yaratığın son dünya konumu)}
var _charges: Array = []
var _sfx: AudioStreamPlayer2D = null

## ---- Yetenek evrimleri (madde 348) ----
## player.gd _skill_oakley_bee_swarm bunları _play_and_broadcast_skill_fx(props) ile add_child'dan ÖNCE atar (uzak kopya da aynı props'u
## alır: halka/süre görseli tutarlı kalsın). Evrimsiz oyuncuda props boş -> aşağıdaki varsayılanlar = eski sabitler.
var duration: float = DURATION ## Geniş Halka: +3 sn (SKILL_TIMING[33] ile aynı değer)
var range_mult: float = 1.0 ## Geniş Halka: etki yarıçapı + arı yörüngesi x1,3
var sting_interval: float = STING_INTERVAL ## Öfkeli Sürü: 0,7 sn
var flower_dust: bool = false ## Çiçek Tozu (sadece kasterde işler)
var plague: bool = false ## Salgın Zehir (sadece kasterde işler; zehir yüküne bayrak ekler)
## Çiçek Tozu: zehir taşıyan yaratık ölünce %10 çiçek, sürü başına en fazla 3.
const FLOWER_DUST_CHANCE := 0.10
const FLOWER_DUST_MAX := 3
const FLOWER_DUST_POLL := 0.1
var dust_chance: float = FLOWER_DUST_CHANCE ## (test kancası: 1,0 yapılınca her ölüm çiçek bırakır)
var _stung: Dictionary = {} ## yaratık instance_id -> {"node", "pos", "until"} (zehri hâlâ taşıyan, ölümü izlenenler)
var _dust_poll: float = 0.0
var _flowers_dropped: int = 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_host = get_parent() as Node2D
	_authority = _host != null and _host.is_in_group("player")
	if _authority and "damage_bonus" in _host:
		_damage_bonus = float(_host.get("damage_bonus"))
	var burst := AnimatedSprite2D.new()
	burst.sprite_frames = BURST_FRAMES
	burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	burst.scale = Vector2.ONE * TEXEL
	burst.position = BURST_OFFSET
	burst.z_index = 3
	add_child(burst)
	burst.animation_finished.connect(burst.queue_free)
	burst.play(&"burst")
	for i in range(BEE_COUNT):
		var node := AnimatedSprite2D.new()
		node.sprite_frames = BEE_FRAMES
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.scale = Vector2.ONE * TEXEL
		node.z_index = 3 ## karakterin/yaratıkların üstünden uçar
		add_child(node)
		node.play(&"fly")
		node.frame = i % 4
		## Deterministik dağılım (kaster ve uzak kopya aynı): katmanlı yarıçaplar, yarısı ters yönde, farklı hızlar.
		var layer: float = float(i % 4) / 3.0
		_bees.append({
			"node": node,
			"phase": TAU * float(i) / float(BEE_COUNT),
			"speed": (0.9 + 0.35 * float((i * 7) % 5) / 4.0) * (1.0 if i % 2 == 0 else -1.0),
			"radius": lerpf(ORBIT_RX_MIN, ORBIT_RX_MAX, layer) * range_mult,
			"wob": 0.6 + 0.15 * float(i % 4),
			"st": ST_ORBIT,
			"rk": 0.0,
			"rfrom": ORBIT_CENTER,
		})
		node.position = ORBIT_CENTER
	var stream: AudioStream = load(BUZZ_PATH) as AudioStream
	if stream != null:
		_sfx = AudioStreamPlayer2D.new()
		_sfx.stream = stream
		_sfx.volume_db = -11.0
		_sfx.max_distance = 900.0
		add_child(_sfx)
		## Vızıltılar arasında kısa sessizlik - 10 sn boyunca kesintisiz uğultu yorar.
		_sfx.finished.connect(func() -> void:
			get_tree().create_timer(BUZZ_GAP).timeout.connect(func() -> void:
				if is_instance_valid(self) and _leave_t < 0.0 and is_instance_valid(_sfx):
					_sfx.play()))
		_sfx.play()


## Yörüngedeki (yerel) konum - kaster ve uzak kopya AYNI formülü, AYNI zamanla (_t) kullanır.
func _orbit_pos(b: Dictionary) -> Vector2:
	var a: float = float(b["phase"]) + float(b["speed"]) * _t
	var r: float = float(b["radius"]) * (1.0 + 0.08 * sin(_t * 2.3 + float(b["phase"]) * 2.0))
	var bob: float = sin(_t * 9.0 + float(b["phase"]) * 3.0) * float(b["wob"]) * 2.0
	## Açılışta gövdeden dışarı doğru açılır.
	var open: float = clampf(_t / 0.55, 0.0, 1.0)
	open = 1.0 - pow(1.0 - open, 3.0)
	return ORBIT_CENTER + Vector2(cos(a) * r, sin(a) * r * ORBIT_FLATTEN + bob) * open


func _process(delta: float) -> void:
	_t += delta
	var host_down: bool = _host == null or not is_instance_valid(_host) or _host.get("is_dead") == true
	if _leave_t < 0.0 and (_t >= duration or host_down):
		_leave_t = 0.0
		if _sfx != null:
			_sfx.stop()
	if _leave_t >= 0.0:
		_process_leave(delta)
		return
	if _authority:
		_authority_area(delta)
		if flower_dust:
			_poll_poisoned_deaths(delta)
	_tick_bees(delta)


## Arıların karesi: yörüngedekiler halkada, hücumdakiler kümelenip yaratığa dalar (çarpınca etki), dönenler halkaya süzülür.
func _tick_bees(delta: float) -> void:
	var prev: Array = []
	prev.resize(_bees.size())
	for i in range(_bees.size()):
		prev[i] = (_bees[i]["node"] as Node2D).position
	_tick_charges(delta)
	for i in range(_bees.size()):
		var b: Dictionary = _bees[i]
		var node: AnimatedSprite2D = b["node"]
		var st: int = int(b["st"])
		if st == ST_ORBIT:
			node.position = _orbit_pos(b)
		elif st == ST_RETURN:
			b["rk"] = float(b["rk"]) + delta
			var u: float = clampf(float(b["rk"]) / RETURN_TIME, 0.0, 1.0)
			u = 1.0 - pow(1.0 - u, 3.0)
			node.position = Vector2(b["rfrom"]).lerp(_orbit_pos(b), u)
			if u >= 1.0:
				b["st"] = ST_ORBIT
		var dx: float = node.position.x - Vector2(prev[i]).x
		if absf(dx) > 0.05:
			node.flip_h = dx < 0.0


## Alana giren yaratıklar: boşta arılar sürü hücumuna çıkar (sadece kasterin kopyasında; etki çarpışta, _bee_impact).
func _authority_area(delta: float) -> void:
	for id in _recent.keys():
		_recent[id] = float(_recent[id]) - delta
		if float(_recent[id]) <= 0.0:
			_recent.erase(id)
	var free: Array = _free_bees()
	if free.size() < CHARGE_MIN_BEES:
		return
	var feet: Vector2 = global_position + FEET
	var radius: float = GUARD_RADIUS * range_mult
	for e in EnemyQueryScript.candidates(get_tree(), feet, radius + 1.0):
		if free.size() < CHARGE_MIN_BEES:
			break ## arıların hepsi hücumda - kalan yaratıklar arılar dönünce hedeflenir
		if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		var id: int = e.get_instance_id()
		if _recent.has(id) or _is_charge_target(e):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		if epos.distance_to(feet) > radius:
			continue
		if not VisionFogScript.can_target(e):
			continue
		_recent[id] = sting_interval
		var picked: PackedInt32Array = _pick_bees(free, to_local(epos + HIT_LIFT))
		_start_charge(e, picked, epos)
		if NetworkManager.is_multiplayer_active:
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_bee_charge", epos,
					{"b": picked, "e": int((e as Node).get_meta("network_enemy_id", 0))})


## Uzak kopya (network_manager "oakley_bee_charge"): kasterin seçtiği AYNI arılar aynı yaratığa dalar - etkisiz, sadece görsel.
## enemy null ise (ağ kimliği bu makinede yok) gönderilen konuma dalar.
func remote_charge(bee_idx: PackedInt32Array, enemy: Node, wpos: Vector2) -> void:
	if _authority or _leave_t >= 0.0:
		return
	var picked := PackedInt32Array()
	for i in bee_idx:
		if i >= 0 and i < _bees.size() and int(_bees[i]["st"]) != ST_CHARGE:
			picked.append(i)
	if picked.is_empty():
		return
	_start_charge(enemy, picked, wpos)


func _free_bees() -> Array:
	var out: Array = []
	for i in range(_bees.size()):
		if int(_bees[i]["st"]) != ST_CHARGE:
			out.append(i) ## dönüşteki arı da yeniden hücuma çıkabilir (kalabalıkta sürü boş kalmasın)
	return out


func _is_charge_target(e: Object) -> bool:
	for c in _charges:
		if c["enemy"] == e:
			return true
	return false


## Hedefe (yerel) en yakın CHARGE_BEES boşta arıyı seçer ve `free`'den düşer.
func _pick_bees(free: Array, target_local: Vector2) -> PackedInt32Array:
	free.sort_custom(func(a: int, b: int) -> bool:
		return (_bees[a]["node"] as Node2D).position.distance_squared_to(target_local) \
				< (_bees[b]["node"] as Node2D).position.distance_squared_to(target_local))
	var out := PackedInt32Array()
	while out.size() < CHARGE_BEES and not free.is_empty():
		out.append(int(free.pop_front()))
	return out


func _start_charge(enemy: Node, picked: PackedInt32Array, wpos: Vector2) -> void:
	var from: Array = []
	var mid := Vector2.ZERO
	for i in picked:
		var p: Vector2 = (_bees[i]["node"] as Node2D).position
		from.append(p)
		mid += p
		_bees[i]["st"] = ST_CHARGE
	mid /= float(picked.size())
	_charges.append({
		"enemy": enemy if is_instance_valid(enemy) else null,
		"bees": picked,
		"from": from,
		"k": 0.0,
		"rally": mid.lerp(to_local(wpos + HIT_LIFT), RALLY_T),
		"wpos": wpos,
	})


## Hücum evreleri: kümelenme (yumuşak varış) -> küme halinde dalış (hızlanarak, yaratığı izler) -> çarpış (etki) + sekip dönüş.
func _tick_charges(delta: float) -> void:
	var i: int = 0
	while i < _charges.size():
		var c: Dictionary = _charges[i]
		c["k"] = float(c["k"]) + delta
		var e: Variant = c["enemy"]
		if e != null and is_instance_valid(e) and (e as Node).get("is_dead") != true:
			c["wpos"] = (e as Node2D).global_position
		var k: float = float(c["k"])
		var bees: PackedInt32Array = c["bees"]
		var tgt: Vector2 = to_local(Vector2(c["wpos"]) + HIT_LIFT)
		var rally: Vector2 = c["rally"]
		if k >= GATHER_TIME + DASH_TIME:
			if _authority:
				_bee_impact(e)
			## Çarpınca küme dağılır: her arı kendi yönüne biraz sekip halkaya döner.
			for j in range(bees.size()):
				var b: Dictionary = _bees[bees[j]]
				b["st"] = ST_RETURN
				b["rk"] = 0.0
				b["rfrom"] = tgt + _cluster_off(j, bees.size()) * 2.5
				(b["node"] as Node2D).position = b["rfrom"]
			_charges.remove_at(i)
			continue
		for j in range(bees.size()):
			var node: Node2D = _bees[bees[j]]["node"]
			var off: Vector2 = _cluster_off(j, bees.size())
			if k < GATHER_TIME:
				var u: float = k / GATHER_TIME
				u = 1.0 - pow(1.0 - u, 2.0)
				node.position = Vector2(c["from"][j]).lerp(rally + off, u)
			else:
				var v: float = (k - GATHER_TIME) / DASH_TIME
				node.position = (rally + off).lerp(tgt + off * 0.4, v * v)
		i += 1


## Kümedeki j. arının yeri (yerel): sıkı bir top, hafif kıpırdar.
func _cluster_off(j: int, n: int) -> Vector2:
	var a: float = TAU * float(j) / float(maxi(n, 1)) + _t * 7.0
	return Vector2(cos(a), sin(a) * 0.7) * CLUSTER_R


## Çarpış: zehir yükü + Oakley'den dışarı itme (sadece kasterin kopyası). Yaratık yolda öldüyse bir şey olmaz.
func _bee_impact(e: Variant) -> void:
	if e == null or not is_instance_valid(e) or (e as Node).get("is_dead") == true:
		return
	var epos: Vector2 = (e as Node2D).global_position
	var feet: Vector2 = global_position + FEET
	if e.has_method("apply_bee_poison"):
		e.call("apply_bee_poison", (_damage_bonus * DAMAGE_RATIO_PER_STACK) / 4.0, plague)
		if flower_dust:
			## Zehir yükü 4 sn yaşar (enemy.gd BEE_POISON_STACK_DURATION): bu süre içinde ölürse Çiçek Tozu şansı.
			_stung[(e as Object).get_instance_id()] = {"node": e, "pos": epos, "until": _t + 4.0}
	if e.has_method("apply_knockback_distance") and (e as Node).get("is_boss") != true: ## ulti dışı yetenek bossu itmez (2026-10-19, enemy.gd apply_skill_push)
		var away: Vector2 = epos - feet
		e.call("apply_knockback_distance", away if away.length() > 0.01 else Vector2.RIGHT, KNOCKBACK_DISTANCE)


## Çiçek Tozu (Oakley evrimi, madde 348): sokulan yaratıkların ölümünü izler. Zehir ve ölüm host'ta yaşar ama kasterin kopyasında da
## yaratık düğümü ölür/silinir (is_dead ya da freed) - ölüm kancası enemy.gd'ye yazılmadı, çiçek zaten kasterin istemcisinde doğar
## (player.gd _spawn_oakley_flower_at ağ yayınıyla). 0,1 sn aralıkla yoklanır; son görülen konum çiçeğin düştüğü yerdir.
func _poll_poisoned_deaths(delta: float) -> void:
	_dust_poll -= delta
	if _dust_poll > 0.0 or _stung.is_empty():
		return
	_dust_poll = FLOWER_DUST_POLL
	for id in _stung.keys():
		var rec: Dictionary = _stung[id]
		var n: Variant = rec["node"]
		if is_instance_valid(n) and (n as Node).get("is_dead") != true:
			rec["pos"] = (n as Node2D).global_position
			if _t >= float(rec["until"]):
				_stung.erase(id) ## zehir bitti, ölürse artık zehirli sayılmaz
			continue
		_stung.erase(id)
		if _t <= float(rec["until"]) + FLOWER_DUST_POLL:
			_on_poisoned_death(Vector2(rec["pos"]))


func _on_poisoned_death(at: Vector2) -> void:
	if _flowers_dropped >= FLOWER_DUST_MAX or randf() > dust_chance:
		return
	if not is_instance_valid(_host) or _host.get("is_dead") == true or not _host.has_method("_spawn_oakley_flower_at"):
		return
	if GameManager.is_position_blocked_by_walls(at):
		return
	_flowers_dropped += 1
	_host.call("_spawn_oakley_flower_at", at, _host.global_position)


## Süre bitti / Oakley öldü: arılar dışa doğru dağılıp yukarı süzülerek söner, sonra düğüm silinir.
func _process_leave(delta: float) -> void:
	_leave_t += delta
	var k: float = clampf(_leave_t / LEAVE_TIME, 0.0, 1.0)
	if _authority and flower_dust:
		_poll_poisoned_deaths(delta) ## sürü çekildikten sonra da son sokulanların (4 sn zehir) ölümü izlenir
	if k < 1.0:
		for b in _bees:
			var node: Node2D = b["node"]
			var dir: Vector2 = (node.position - ORBIT_CENTER)
			dir = dir.normalized() if dir.length() > 0.5 else Vector2.RIGHT.rotated(float(b["phase"]))
			node.position += (dir * 90.0 + Vector2(0.0, -40.0)) * delta
	modulate.a = 1.0 - k
	if k >= 1.0:
		if _authority and flower_dust and not _stung.is_empty() and _leave_t < LEAVE_TIME + 4.5:
			return ## görünmez bekle: izlenen zehirli yaratık kalmayınca (en geç ~4,5 sn) silinir
		queue_free()
