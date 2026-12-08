extends Node

## Silah / yetenek hasar istatistiği (scripts/damage_stats.gd): balans sayaçlarından silah satırları, slot toplamları, yetenek
## satırları, can/kalkan sayacı, Shift ipucu metni ve oyun sonu tablosunun yeni bölümü.

const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const DamageStats: GDScript = preload("res://scripts/damage_stats.gd")
const BoardScript: GDScript = preload("res://scripts/game_over_board.gd")


func _begin() -> void:
	BalanceLogScript.reset()


func _end() -> void:
	BalanceLogScript.reset()


func test_weapon_rows_sorted_and_share() -> void:
	_begin()
	BalanceLogScript.on_hit("w:yay", 100.0, false)
	BalanceLogScript.on_hit("w:yay", 300.0, true)
	BalanceLogScript.on_hit("w:tabanca", 200.0, false)
	BalanceLogScript.on_hit("s:talon_dash", 400.0, false)
	var rows: Array = DamageStats.weapon_rows()
	assert(rows.size() == 2, "yalnız w: kaynakları silah satırı olmalı")
	assert(rows[0]["key"] == "yay" and absf(float(rows[0]["dmg"]) - 400.0) < 0.01, "çoktan aza sıralı")
	assert(int(rows[0]["crit"]) == 1 and int(rows[0]["hits"]) == 2)
	assert(absf(float(rows[0]["share"]) - 0.4) < 0.001, "pay = silah / TÜM hasar (1000)")
	_end()


func test_weapon_damage_lookup() -> void:
	_begin()
	assert(float(DamageStats.weapon_damage("yay")["dmg"]) == 0.0, "vurmayan silah 0")
	BalanceLogScript.on_hit("w:yay", 50.0, false)
	assert(absf(float(DamageStats.weapon_damage("yay")["dmg"]) - 50.0) < 0.01)
	_end()


func test_slot_totals_group_sources_and_exclude_weapons() -> void:
	_begin()
	BalanceLogScript.on_hit("s:buyucu_kasirga", 100.0, false)
	BalanceLogScript.on_hit("s:buyucu_sekme", 50.0, true)
	BalanceLogScript.on_hit("s:buyucu_meteor", 900.0, false)
	BalanceLogScript.on_hit("w:arcane", 5000.0, false)
	var e: Dictionary = DamageStats.slot_totals("e")
	assert(absf(float(e["dmg"]) - 150.0) < 0.01 and int(e["hits"]) == 2 and int(e["crit"]) == 1)
	assert((e["parts"] as Array).size() == 2 and (e["parts"] as Array)[0]["name"] == "Hortum", "büyük kaynak üstte")
	var r: Dictionary = DamageStats.slot_totals("r")
	assert(absf(float(r["dmg"]) - 900.0) < 0.01)
	var other: Dictionary = DamageStats.slot_totals("diger")
	assert(float(other["dmg"]) == 0.0, "silah hasarı 'diğer'e girmez")
	_end()


func test_unknown_tags_fall_to_other() -> void:
	_begin()
	BalanceLogScript.on_hit("dot:yanma", 10.0, false)
	BalanceLogScript.on_hit("s:evo_x", 20.0, false)
	BalanceLogScript.on_hit("s:bilinmeyen_yetenek", 30.0, false)
	BalanceLogScript.on_hit("", 40.0, false) ## etiketsiz -> "diger"
	assert(absf(float(DamageStats.slot_totals("diger")["dmg"]) - 100.0) < 0.01)
	assert(DamageStats.slot_of("dot:ari_zehri") == "q", "arı zehri Oakley Q")
	_end()


func test_gain_counted_per_source_and_ignores_unsourced() -> void:
	_begin()
	BalanceLogScript.on_gain("s:melek_can", 40.0, 0.0)
	BalanceLogScript.on_gain("s:melek_can", 10.0, 0.0)
	BalanceLogScript.on_gain("s:melek_kalkan", 0.0, 25.0)
	BalanceLogScript.on_gain("", 99.0, 99.0) ## kaynaksız kaydedilmez
	BalanceLogScript.on_gain("s:melek_can", 0.0, 0.0)
	var q: Dictionary = DamageStats.slot_totals("q")
	assert(absf(float(q["heal"]) - 50.0) < 0.01 and float(q["shield"]) == 0.0)
	var e: Dictionary = DamageStats.slot_totals("e")
	assert(absf(float(e["shield"]) - 25.0) < 0.01)
	assert(BalanceLogScript.gain_snapshot().size() == 2)
	_end()


func test_skill_rows_use_character_skill_names_and_skip_empty_slots() -> void:
	_begin()
	BalanceLogScript.on_hit("s:talon_dash", 700.0, false)
	BalanceLogScript.on_hit("s:talon_spin", 300.0, false)
	var rows: Array = DamageStats.skill_rows(0) ## Talon
	var def: Dictionary = Characters.get_def(0)
	assert(rows.size() == 2, "yalnız bir şey yapmış slotlar (Q, E)")
	assert(rows[0]["label"] == "Q" and rows[0]["name"] == str(def.get("skill_name", "")), "Q satırı karakterin Q adıyla")
	assert(rows[1]["label"] == "E" and rows[1]["name"] == str(def.get("skill2_name", "")))
	## 2026-11-12: dash yetenekleri E'de - Talon atılışı (talon_dash) E, dönen silahlar (talon_spin) Q.
	assert(absf(float(rows[0]["share"]) - 0.3) < 0.001 and absf(float(rows[1]["share"]) - 0.7) < 0.001)
	_end()


func test_reset_clears_gain_and_damage() -> void:
	BalanceLogScript.on_hit("w:yay", 5.0, false)
	BalanceLogScript.on_gain("s:melek_can", 5.0, 5.0)
	BalanceLogScript.reset()
	assert(DamageStats.weapon_rows().is_empty() and BalanceLogScript.gain_snapshot().is_empty())


## Oyun sonu ekranı silah/yetenek hasarını kayıt yazıldıktan (end_run_reset) SONRA okur: kopya görünmeli, yeni koşu (reset) silmeli.
func test_end_run_reset_keeps_final_copy_for_game_over_board() -> void:
	_begin()
	BalanceLogScript.on_hit("w:yay", 40.0, false)
	BalanceLogScript.on_hit("s:melek_can", 10.0, true)
	BalanceLogScript.on_gain("s:melek_can", 5.0, 5.0)
	BalanceLogScript.end_run_reset()
	assert(DamageStats.weapon_rows().size() == 1 and absf(float(DamageStats.weapon_rows()[0]["dmg"]) - 40.0) < 0.01)
	assert(not BalanceLogScript.gain_snapshot().is_empty())
	BalanceLogScript.reset() ## yeni koşu
	assert(DamageStats.weapon_rows().is_empty() and BalanceLogScript.gain_snapshot().is_empty())
	_end()


func test_tooltip_text_shows_damage_heal_shield_or_empty_note() -> void:
	_begin()
	var ink: Dictionary = UIKit.INK
	assert(DamageStats.tooltip_bbcode("e", ink).contains("henüz"), "hiçbir şey yapmadıysa not")
	BalanceLogScript.on_hit("s:talon_dash", 1234.0, true) ## Talon atılışı E (dash yetenekleri E'de, 2026-11-12)
	BalanceLogScript.on_gain("s:talon_dash", 0.0, 77.0)
	var t: String = DamageStats.tooltip_bbcode("e", ink)
	assert(t.contains("Hasar") and t.contains("1.234") and t.contains("Kalkan") and t.contains("77"), t)
	assert(not t.contains("Can:"), "can yoksa can satırı yok")
	_end()


func test_pet_totals_per_pet_and_dog_not_in_matthew_r() -> void:
	_begin()
	var ink: Dictionary = UIKit.INK
	assert(DamageStats.pet_tooltip_bbcode("kirpi", ink).contains("henüz"), "hiçbir şey yapmadıysa not")
	BalanceLogScript.on_hit("s:matthew_kopek", 500.0, false)
	BalanceLogScript.on_hit("s:matthew_kopek", 250.0, true)
	BalanceLogScript.on_hit("s:evcil_kirpi", 40.0, false)
	BalanceLogScript.on_prevented("s:evcil_kirpi", 12.0)
	BalanceLogScript.on_gain("s:evcil_peri", 90.0, 0.0)
	BalanceLogScript.on_pet_drop()
	BalanceLogScript.on_pet_drop()
	var dog: Dictionary = DamageStats.pet_totals("kopek")
	assert(is_equal_approx(float(dog["dmg"]), 750.0) and int(dog["hits"]) == 2, str(dog))
	assert(float(DamageStats.slot_totals("r")["dmg"]) == 0.0, "evcil köpek Matthew R'ye sayılmamalı")
	var k: String = DamageStats.pet_tooltip_bbcode("kirpi", ink)
	assert(k.contains("Hasar") and k.contains("40") and k.contains("Engellenen") and k.contains("12"), k)
	var p: String = DamageStats.pet_tooltip_bbcode("peri", ink)
	assert(p.contains("İyileştirme") and p.contains("90") and not p.contains("Hasar"), p)
	assert(DamageStats.pet_tooltip_bbcode("papagan", ink).contains("düşürülen eşya: [color=%s][b]2" % str(ink.get("value", "#9a6a10"))), "papağan eşya sayısı")
	assert(DamageStats.pet_tooltip_bbcode("kelebek", ink).contains("henüz"), "kelebek bir şey yapmadı")
	BalanceLogScript.reset()
	assert(BalanceLogScript.prevented_snapshot().is_empty() and BalanceLogScript.pet_drops() == 0, "reset evcil sayaçlarını da silmeli")
	_end()


func test_pet_slot_tooltip_shows_live_stats() -> void:
	_begin()
	var host := Control.new()
	add_child(host)
	var slot: Control = (load("res://scripts/hud_pet_slot.gd") as GDScript).new()
	slot.size = Vector2(36, 36)
	slot.position = Vector2(400, 600)
	host.add_child(slot)
	slot.call("set_pet", "kirpi")
	assert(slot.tooltip_text == "", "motorun düz ipucu kapalı olmalı (kendi levhası)")
	slot.call("_open_tooltip")
	var tip: Control = slot.get("tooltip_panel") as Control
	assert(tip != null and tip.get_parent() == host, "ipucu levhası HUD katmanına eklenmeli")
	var lbl: RichTextLabel = slot.get("_stats_label") as RichTextLabel
	assert(lbl.text.contains("BU OYUNDA") and lbl.text.contains("henüz"), lbl.text)
	BalanceLogScript.on_prevented("s:evcil_kirpi", 33.0)
	slot.call("_process", 1.0)
	assert(lbl.text.contains("Engellenen") and lbl.text.contains("33"), "açıkken canlı yenilenmeli: " + lbl.text)
	slot.call("_close_tooltip")
	assert(slot.get("tooltip_panel") == null)
	host.queue_free()
	_end()


## Madde 585: gerçek hud.tscn'de evcil yuvası FAREYLE açılır. CharacterCluster (STOP) tüm paneli kaplıyor ve yuvanın ÖNÜNDE çiziliyordu
## -> fare yuvaya hiç ulaşmıyor, ipucu çıkmıyordu (yukarıdaki test _open_tooltip'i doğrudan çağırdığı için yakalamadı). Evcil arka planı da çizilir.
func test_pet_slot_tooltip_opens_on_mouse_hover() -> void:
	_begin()
	var hud: Node = (load("res://scenes/hud.tscn") as PackedScene).instantiate()
	add_child(hud)
	for i in 4:
		await get_tree().process_frame
	var slot: Control = hud.get_node_or_null("DockPet") as Control
	if slot == null: ## telefon HUD'unda yuva yok
		hud.free()
		_end()
		return
	slot.call("set_pet", "hayalet")
	assert(slot.get("_bg") != null, "evcilin kendi arka planı yüklenmeli (assets/ui/pet_bg/hayalet.png)")
	var ev := InputEventMouseMotion.new()
	ev.position = slot.get_global_rect().get_center()
	ev.global_position = ev.position
	get_viewport().push_input(ev, true)
	await get_tree().process_frame
	assert(get_viewport().gui_get_hovered_control() == slot, "fare yuvaya ulaşmalı, üstteki: %s" % get_viewport().gui_get_hovered_control())
	assert(slot.get("tooltip_panel") != null, "üstüne gelince ipucu açılmalı")
	var away := InputEventMouseMotion.new()
	away.position = Vector2(4, 4)
	away.global_position = away.position
	get_viewport().push_input(away, true)
	await get_tree().process_frame
	assert(slot.get("tooltip_panel") == null, "fare ayrılınca ipucu kapanmalı")
	hud.free()
	_end()


## Madde 287: hasar dışı fayda - engellenen hasar, dosttan üstlenilen hasar, kontrol sayısı, etki penceresi, sayılar.
func test_utility_metrics_in_slot_and_tooltip() -> void:
	_begin()
	var ink: Dictionary = UIKit.INK
	BalanceLogScript.on_prevented("s:sovalye_pasif", 120.0)
	BalanceLogScript.on_util("s:sovalye_bariyer", "ally", 300.0)
	BalanceLogScript.on_prevented("s:sovalye_kubbe", 950.0)
	BalanceLogScript.on_gain("s:sovalye_kiskirtma", 0.0, 40.0)
	assert(absf(float(DamageStats.slot_totals("p")["prevented"]) - 120.0) < 0.01, "Şovalye pasifi P slotunda")
	assert(absf(float((DamageStats.slot_totals("e")["util"] as Dictionary).get("ally", 0.0)) - 300.0) < 0.01, "Şovalye E dosttan üstlenilen")
	var te: String = DamageStats.tooltip_bbcode("e", ink)
	assert(te.contains("Dostlardan üstlenilen hasar") and te.contains("300"), te)
	var tr: String = DamageStats.tooltip_bbcode("r", ink)
	assert(tr.contains("Engellenen hasar") and tr.contains("950"), tr)
	assert(DamageStats.tooltip_bbcode("q", ink).contains("40"), "Şovalye Q temel yenilemesi kalkan sayılır")
	_end()


func test_cc_counted_once_per_application_and_not_on_boss() -> void:
	_begin()
	var e := Node2D.new()
	e.set_meta("x", 1)
	add_child(e)
	BalanceLogScript.on_cc("s:oakley_sarmasik", "root", e, 4.0)
	BalanceLogScript.on_cc("s:oakley_sarmasik", "root", e, 4.0) ## süre dolmadan tazeleme: sayılmaz
	var util: Dictionary = DamageStats.slot_totals("e")["util"]
	assert(int(util.get("root", 0.0)) == 1, "aynı yaratığa tazeleme bir kez: %s" % str(util))
	var boss_script := GDScript.new()
	boss_script.source_code = "extends Node2D\nvar is_boss: bool = true\n"
	boss_script.reload()
	var boss := Node2D.new()
	boss.set_script(boss_script)
	add_child(boss)
	assert(boss.get("is_boss") == true)
	BalanceLogScript.on_cc("s:melek_korku", "fear", boss, 5.0)
	assert(not (DamageStats.slot_totals("r")["util"] as Dictionary).has("fear"), "boss korkmaz -> sayılmaz")
	BalanceLogScript.on_cc("s:melek_korku", "slow", boss, 5.0)
	assert(int((DamageStats.slot_totals("r")["util"] as Dictionary).get("slow", 0.0)) == 1, "boss yavaşlaması sayılır")
	assert(DamageStats.tooltip_bbcode("e", UIKit.INK).contains("Sabitlenen yaratık"))
	e.queue_free()
	boss.queue_free()
	_end()


func test_buff_window_counts_weapon_damage_only_while_open() -> void:
	_begin()
	BalanceLogScript.on_hit("w:yay", 100.0, false) ## pencere kapalı
	BalanceLogScript.set_window("s:elara_gercek_hasar", true, true)
	BalanceLogScript.on_hit("w:yay", 250.0, false)
	BalanceLogScript.on_hit("s:talon_dash", 999.0, false) ## silah değil: sadece-silah penceresine girmez
	BalanceLogScript.set_window("s:elara_gercek_hasar", false, true)
	BalanceLogScript.on_hit("w:yay", 70.0, false)
	var util: Dictionary = DamageStats.slot_totals("q")["util"] ## Elara Gerçek Hasar Q (2026-11-12)
	assert(absf(float(util.get("during_w", 0.0)) - 250.0) < 0.01, "pencere açıkken silah hasarı: %s" % str(util))
	BalanceLogScript.set_window("s:assasin_pasif", true, false)
	BalanceLogScript.on_hit("s:assasin_dash2", 40.0, true)
	BalanceLogScript.set_window("s:assasin_pasif", false, false)
	assert(absf(float((DamageStats.slot_totals("p")["util"] as Dictionary).get("during", 0.0)) - 40.0) < 0.01, "Assasin pasifi tüm isabetler")
	BalanceLogScript.reset()
	assert(BalanceLogScript.util_snapshot().is_empty(), "reset ölçüleri siler")
	_end()


## Madde 531 (kullanıcı: "petlerin/pasiflerin/ruhanilerin ne kadar fayda sağladığı gösterilmiyor"): ruhani sayaçları (Para altın + indirim + kâr,
## Savaş Şevki saldırı gücü + infaz, kullanım sayıları), Shaman/Hadime pasifleri, Minik Cadı / Hayalet / Kelebek / Papağan ipucu satırları.
func test_spiritual_pet_and_passive_counters_madde_531() -> void:
	_begin()
	var ink: Dictionary = UIKit.INK
	BalanceLogScript.on_util("s:ruhani_para", "gold", 15.0)
	BalanceLogScript.on_util("s:ruhani_para", "discount", 40.0)
	BalanceLogScript.on_util("s:ruhani_para", "profit", 55.0)
	var f: String = DamageStats.tooltip_bbcode("f", ink)
	assert(f.contains("Kazanılan altın") and f.contains("Dükkan indirimiyle tasarruf") and f.contains("40") and f.contains("Toplam kâr") and f.contains("55"), f)
	assert(f.contains(str(ink.get("value", "#9a6a10"))), "altın ölçüleri altın renginde: " + f)
	BalanceLogScript.on_util("s:ruhani_savas_sevki", "ap", 2.0)
	BalanceLogScript.on_util("s:ruhani_savas_sevki", "execute", 7.0)
	BalanceLogScript.on_hit("s:ruhani_tank", 600.0, false)
	BalanceLogScript.on_util("s:ruhani_tank", "uses")
	f = DamageStats.tooltip_bbcode("f", ink)
	assert(f.contains("Kazanılan kalıcı saldırı gücü") and f.contains("İnfaz edilen düşman") and f.contains("Hasar") and f.contains("600") and f.contains("Kullanım"), f)
	## Shaman pasifi (totem yakması) + Hadime pasifi (Ruh Göçü) artık P slotunda
	BalanceLogScript.on_hit("dot:shaman_pasif", 80.0, false)
	BalanceLogScript.on_util("s:hadime_pasif", "uses")
	assert(is_equal_approx(float(DamageStats.slot_totals("p")["dmg"]), 80.0), "Shaman pasif yakması P'de")
	var p_txt: String = DamageStats.tooltip_bbcode("p", ink)
	assert(p_txt.contains("80") and p_txt.contains("Kullanım"), p_txt)
	## Minik Cadı: büyü sayısı + büyü sürerken verilen hasar; Hayalet: örtü sayısı; Kelebek/Papağan sabit etki satırı
	BalanceLogScript.on_util("s:evcil_slime", "uses")
	BalanceLogScript.set_window("s:evcil_slime", true, false)
	BalanceLogScript.on_hit("w:yay", 321.0, false)
	BalanceLogScript.set_window("s:evcil_slime", false, false)
	var sl: String = DamageStats.pet_tooltip_bbcode("slime", ink)
	assert(sl.contains("Kullanım") and sl.contains("Etki sürerken verilen hasar") and sl.contains("321") and sl.contains("ulti bekleme süresi"), sl) ## Slime: saldırı gücü yerine ulti bekleme azaltması (SLIME_ULT_CDR)
	BalanceLogScript.on_util("s:evcil_hayalet", "uses")
	assert(DamageStats.pet_tooltip_bbcode("hayalet", ink).contains("Kullanım"), "Hayalet örtü sayısı")
	assert(DamageStats.pet_tooltip_bbcode("kelebek", ink).contains("saldırı hızı"), "Kelebek verdiği saldırı hızı")
	assert(DamageStats.pet_tooltip_bbcode("papagan", ink).contains("şans"), "Papağan verdiği şans")
	## Dükkan indirimi: yalnız Para seçiliyken, ödenen tutardan geri hesaplanır; spend_shop_gold altını da düşer
	var old_gold: int = GameManager.gold
	var old_spirit: String = str(GameManager.selected_spiritual)
	GameManager.selected_spiritual = "adc"
	assert(GameManager.para_discount_saved(90) == 0.0, "Para seçili değilken indirim sayılmaz")
	GameManager.selected_spiritual = "para"
	var saved: float = GameManager.para_discount_saved(90)
	assert(saved > 0.0 and saved <= 12.0, "90 altına alınan şeyde ~10 altın tasarruf: %s" % saved)
	BalanceLogScript.reset()
	GameManager.gold = 500
	GameManager.spend_shop_gold(90)
	assert(GameManager.gold == 410, "spend_shop_gold altını düşer")
	var u: Dictionary = DamageStats.slot_totals("f")["util"]
	assert(float(u.get("discount", 0.0)) > 0.0 and is_equal_approx(float(u.get("discount", 0.0)), float(u.get("profit", 0.0))), str(u))
	assert(DamageStats.tooltip_bbcode("f", ink).contains("dükkan indirimi"), "Para canlı satırı: şu anki indirim")
	GameManager.gold = old_gold
	GameManager.selected_spiritual = old_spirit
	_end()


## Morgana pasif ipucu (kullanıcı isteği 2026-11-16): "BU OYUNDA" toplam toplanan ruhu değil MEVCUT (harcanmamış) ruhu gösterir.
func test_corvina_passive_tooltip_shows_current_souls_not_total() -> void:
	_begin()
	var ink: Dictionary = UIKit.INK
	var old_char: int = GameManager.selected_char_id
	var fake_src := GDScript.new()
	fake_src.source_code = "extends Node\nvar souls: int = 0\nfunc get_necro_souls() -> int:\n\treturn souls\n"
	fake_src.reload()
	var fake: Node = fake_src.new()
	fake.add_to_group("player")
	add_child(fake)
	GameManager.selected_char_id = 11
	BalanceLogScript.on_util("s:necro_ruh", "souls", 34.0) ## birikimli sayaç 34 (eskiden satırda bu görünüyordu)
	fake.set("souls", 7) ## ama 27'si iskelete harcandı -> mevcut 7
	var t: String = DamageStats.tooltip_bbcode("p", ink)
	assert(t.contains("[b]7[/b]"), "mevcut ruh (7) görünmeli: " + t)
	assert(not t.contains("34") and not t.contains("Toplanan ruh"), "toplam toplanan ruh görünmemeli: " + t)
	fake.set("souls", 0)
	assert(DamageStats.tooltip_bbcode("p", ink).contains("[b]0[/b]"), "0 ruh da gösterilir (henüz etkisi yok notu değil)")
	GameManager.selected_char_id = old_char
	fake.remove_from_group("player")
	fake.queue_free()
	_end()


func test_assasin_slots_match_keys() -> void:
	## 2026-11-12 (dash yetenekleri E'de): E = Şahin Hamlesi (dash2), Q = Gölge Adımı (görünmezlik), R = Gölge Hücumu (dash) - eskiden R hasarı Q'ya yazılıyordu.
	assert(DamageStats.slot_of("s:assasin_dash2") == "e")
	assert(DamageStats.slot_of("s:assasin_gorunmez") == "q")
	assert(DamageStats.slot_of("s:assasin_dash") == "r")
	assert(DamageStats.slot_of("s:oakley_agac") == "r", "Hayat Ağacı R (eskiden Diğer'e düşüyordu)")
	assert(DamageStats.slot_of("s:shaman_kalkan_totemi") == "e" and DamageStats.slot_of("s:shaman_kalkan_alan") == "e")


func test_fmt() -> void:
	assert(DamageStats.fmt(0.0) == "0" and DamageStats.fmt(999.4) == "999" and DamageStats.fmt(12345.0) == "12.345")
	assert(DamageStats.fmt(25_000_000.0) == "25.0 Mn")


func test_game_over_board_grows_with_damage_section() -> void:
	_begin()
	var board: Control = BoardScript.new()
	add_child(board)
	board.set_summary({"time": 100.0, "tier": 2, "kills": 5, "layer": 0, "level": 3}, {})
	## Madde 919: pano sabit boylu, dört sayfalı -> silah/yetenek verisi HASAR sayfasında + telefonun satırlarında.
	assert((board.get("_own_weapons") as Array).is_empty())
	BalanceLogScript.on_hit("w:yay", 100.0, false)
	BalanceLogScript.on_hit("s:talon_dash", 100.0, false)
	board.set_summary({"time": 100.0, "tier": 2, "kills": 5, "layer": 0, "level": 3}, {})
	assert((board.get("_own_weapons") as Array).size() == 1 and (board.get("_own_skills") as Array).size() == 1, "silah/yetenek satırları")
	board.call("set_page", BoardScript.PAGE_DAMAGE)
	board.queue_redraw()
	await get_tree().process_frame ## _draw hatasız çalışmalı
	board.queue_free()
	_end()
