extends Control
const Loc := preload("res://scripts/localization.gd")
const CastleWaves := preload("res://scripts/castle_waves.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTooltip := preload("res://scripts/hud_tooltip.gd")


const WIDTH := 30.0
const HEIGHT := 42.0
const ICON_DIR := "res://assets/ui/status/"
static var _icon_cache: Dictionary = {}


static func _icon_for(kind: String) -> Texture2D:
	if _icon_cache.has(kind):
		return _icon_cache[kind]
	var tex: Texture2D = load(ICON_DIR + kind + ".png") as Texture2D
	_icon_cache[kind] = tex
	return tex
const ITEM_KINDS := {"gunes": "gunesin_iradesi", "light_guard": "isigin_muhafizi", "breeze": "esintinin_lutfu"}
const INFO := {
	"team_boon": ["Takım Güçlendirmesi", "{gain} (koşu boyunca kalıcı)"],
	"talon_stack": ["Güç (Talon Pasifi)", "Yetenek kullandıkça yığılan güç: her yük +%5 güç, +%4 hasar azaltma verir (en fazla 5 yük). Yeni bir kullanım olmazsa yükler zamanla azalır."],
	"speed": ["Hız Artışı", "Geçici hareket hızı bonusu."],
	"invuln": ["Yenilmezlik", "Ruhani Yetenek \"Kalkan\" aktif - bu süre boyunca hiç hasar almazsın."],
	"bat": ["Yarasa Formu", "Damian'ın yarasa formu aktif: daha hızlısın ama sürekli can harcarsın."],
	"shield_slow": ["Mana Kalkanı Yenilemesi Yavaş", "Bir yetenek kullandın - mana kalkanı yenilenme hızın 5 saniyeliğine %20 düştü."],
	"burn": ["Yanma", "Bir İblis'in ateş topu seni tutuşturdu - 3 saniye boyunca yanarak hasar alırsın."],
	"bleed": ["Kanama", "Bir yarasa seni ısırdı - 4 saniye boyunca saniyede 5 hasar alırsın."],
	"poison": ["Zehir", "Zehirli bir bitki ya da yılan ısırdı - 4 saniye boyunca zehir hasarı alırsın."],
	"petrify": ["Taşlaşma", "Medusa'nın bakışına doğru yürüdün - taş kesildin, 2 saniye hiçbir şey yapamazsın. Taşken yılanları sana iki kat vurur."],
	"stone_slow": ["Taş Ağırlığı", "Medusa'nın bakışı bacaklarını taşa çevirdi - 2 saniye %30 yavaşsın."],
	"hucum": ["Hücum Çağrısı", "Takımın hücuma kalktı: 10 saniye boyunca %30 silah hızı ve %15 hareket hızı."],
	"pixie_q": ["Peri Işıltısı", "Pixie silahlarını parıldattı: silahların daha hızlı vurur ve her isabet Pixie'nin gücünden ek hasar verir."],
	"pixie_e": ["Kanat Rüzgarı", "Pixie'nin kanat rüzgarı: %25 daha hızlı koşarsın."],
	"pixie_rq": ["Güç Dileği", "Pixie'nin dileği: hasarın arttı ve yeteneklerin mana harcamaz."],
	"pixie_re": ["Şifa Dileği", "Pixie'nin dileği: her saniye canın ve mana kalkanın yenilenir."],
	"pixie_rr": ["Final Formu", "Pixie final formunda: güç, can, mana kalkanı ve yenilenme en az iki katına çıkar, %25 daha hızlı koşar."],
	"pixie_joy": ["Peri Neşesi", "Güçlendirdiğin her takım arkadaşı için 6 saniye boyunca +%5 güç."],
	"katana": ["Sessiz Kesik", "Katanayla kritik vurarak öldürdüğün düşman sayısı. Her 25 öldürmede kritik hasarın kalıcı olarak %1 artar (Usta Eli ile 20)."],
	"savas_sevki": ["Savaş Şevki", "Öldürdükçe yığılan savaş şevki - 50'de kalıcı +1 gücüne dönüşür; her dönüşümde gereken şevk 5 artar."],
	"golem": ["Elemental Golem", "Golem formundasın: aldığın hasar %40 azalır ve yeteneklerin mana kalkanı harcamaz."],
	"time_frozen": ["Zaman Durdu", "Güvenli alandasın (demirci veya seyyar satıcının koruması): can ve mana kalkanı yenilenmez; yetenek, ruhani yetenek ve eşya bekleme süreleri ilerlemez; pasif yetenekler, evcil hayvanın ve totemler çalışmaz. Alandan çıkınca her şey kaldığı yerden devam eder."],
	"slime_buyu": ["Minik Cadı Büyüsü", "Evcil hayvanının büyüsü: canın, hasarın, boyun ve menzilin %15 arttı. Menzilin ince pembe çizgiyle görünür."],
	"ari_bal": ["Bal", "Arının balı: 8 saniye boyunca bütün statların %8 arttı."],
	"golge_ikizi": ["Gölge İkizi", "Kopyan sahada: yaratıkların dikkatini çeker, yok olunca etrafa bıçak saçar ve yaratıkları korkutur."],
	"hayalet_ortu": ["Hayalet Örtüsü", "Hayaletin bedeniyle üstünü kapladı: görünmez ve dokunulmazsın, yaratıkların içinden geçebilirsin."],
	"kalkan_bagi": ["Kalkan Bağı", "Arkadaşınla mana kalkanınız birbirine bağlı - hasar/bedel/artış %50-%50 paylaşılıyor, ikinizin de mana kalkanı daha hızlı yenileniyor."],
	"cold": ["Üşüme", "Ateşten uzaktasın: yavaş yavaş üşüyüp %10'a kadar yavaşlarsın. Alttaki sayı donmaya kalan süre - bir meşale, mangal, kamp ateşi ya da sıcak kaynağın yanında birkaç saniyede ısınırsın."],
	"freeze": ["Donma", "Çok uzun süre soğukta kaldın ve donmaya başladın: %30'a kadar yavaşlarsın. Hemen bir ateşin ya da sıcak kaynağın yanına git."],
	"sandstorm": ["Kum Fırtınası", "Çölde kum fırtınası esiyor: rüzgâra karşı yürürken %20'ye kadar yavaşlar, rüzgârla birlikte yürürken %15'e kadar hızlanırsın. Görüşün daralır; arkadaşlarını yalnız kendi görüşünde görürsün (haritada da). Fırtına dinince her şey geri gelir."],
	"blizzard": ["Kar Fırtınası", "Ayaz Zirvesi'nde kar fırtınası esiyor: açık havada 2,5 kat hızlı üşürsün. Bir ateşin yanında ya da içeride ısınabilirsin."],
	"sink": ["Çamura Gömüldün", "Bataklık suyunda 1,5 saniye kıpırdamadan durdun, ayakların çamura gömüldü. Yürümeye kalkınca 0,6 saniye yerinden kıpırdayamazsın. Suda hareket etmeye devam et."],
	"stun": ["Sersemleme", "Sersemledin: yürüyemez, yetenek kullanamaz ve ateş edemezsin. Alttaki sayı kalan süre."],
	"slow": ["Yavaşlama", "Bir buz saldırısı ya da rakibin yeteneği seni yavaşlattı. Alttaki sayı kalan süre."],
	"wade": ["Sığ Su", "Suyun içinde yürüyorsun: %25 yavaşsın. Karaya çıkınca hızın geri gelir."],
	"brush_hidden": ["Saklı", "Saklanma çalılığındasın ve kimse seni görmüyor: yaratıklar seni hedef alamaz, silahların ateş etmez. Etrafındaki halkaya giren yaratık seni görür; hasar veren bir yetenek kullanırsan açığa çıkarsın."],
	"brush_spotted": ["Görüldün", "Çalıdasın ama bir yaratık seni gördü: o ve çevresindekiler sana saldırabilir. Çalıdan çıkıp yeniden girersen yine saklanırsın."],
	"item_regen": ["Yenilenme Özütü", "Hasar aldın: 6 saniye boyunca can yenilenmen artar."],
	"gunes": ["Güneşin İradesi", "Canın düştü: {time} saniyede canının %{heal} kadarı yenilenir."],
	"item_invuln": ["Dokunulmazlık", "Gündüz ve Gece ya da Tanrının Eli seni ölümden kurtardı: kısa bir süre hasar almazsın."],
	"light_guard": ["Işığın Muhafızı", "Bir arkadaşının Işığın Muhafızı Parşomeni seni iyileştirdi ya da sana kalkan verdi: {time} saniye boyunca %{attack_speed} silah hızı ve +{power} güç."],
	"breeze": ["Esintinin Lütfu", "Bir arkadaşının Esintinin Lütfu seni iyileştirdi ya da sana kalkan verdi: {time} saniye boyunca %{dodge} sıvışma ve %{speed} hareket hızı."],
	"urkek": ["Ürkek Yürek", "Canın %25'in altına düştü: 6 saniye boyunca daha hızlısın, artış giderek azalır."],
	"kemik": ["Kemik Kolye", "Yetenek kullandın: sonraki saldırıların ek hasar verir. Sayı kalan güçlü saldırı."],
}

@onready var panel: Panel = $Panel
@onready var icon: TextureRect = $Panel/Icon
@onready var stack_label: Label = $Panel/StackBadge
@onready var time_label: Label = $TimeLabel

var _def: Dictionary = {}
var _tooltip: PanelContainer = null


func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UIKit.panel_style("status_badge"))
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _process(_delta: float) -> void:
	if _tooltip and is_instance_valid(_tooltip):
		_update_tooltip_position()


func _exit_tree() -> void:
	_hide_tooltip()


func apply(def: Dictionary) -> void:
	_def = def
	var icon_path: String = str(def.get("icon_path", ""))
	icon.texture = (load(icon_path) as Texture2D) if not icon_path.is_empty() else _icon_for(str(def.get("kind", "")))
	var stacks: int = int(def.get("stacks", 0))
	stack_label.visible = stacks > 0
	stack_label.text = str(stacks)
	var remaining: float = float(def.get("remaining", -1.0))
	if remaining >= 0.0:
		time_label.visible = true
		time_label.text = str(maxi(1, int(ceil(remaining))))
	else:
		time_label.visible = false
	if _tooltip and is_instance_valid(_tooltip):
		_refresh_tooltip_text()


func _on_mouse_entered() -> void:
	_hide_tooltip()
	var layer: Node = _find_canvas_layer()
	if not layer:
		return
	_tooltip = HudTooltip.make_panel(420.0)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.name = "Box"
	_tooltip.add_child(vbox)
	var title_lbl: Label = HudTooltip.make_label("", UIKit.FS_BODY, HudTheme.ACCENT)
	title_lbl.name = "Title"
	vbox.add_child(title_lbl)
	vbox.add_child(HudTooltip.make_divider())
	var desc_lbl: Label = HudTooltip.make_label("", UIKit.FS_BODY, HudTheme.TEXT)
	desc_lbl.name = "Desc"
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_lbl.custom_minimum_size = Vector2(400, 0)
	vbox.add_child(desc_lbl)
	var extra_lbl: Label = HudTooltip.make_label("", UIKit.FS_BODY, HudTheme.PRICE)
	extra_lbl.name = "Extra"
	vbox.add_child(extra_lbl)
	layer.add_child(_tooltip)
	_refresh_tooltip_text()
	_tooltip.reset_size()
	_update_tooltip_position()


func _on_mouse_exited() -> void:
	_hide_tooltip()


func _hide_tooltip() -> void:
	if _tooltip and is_instance_valid(_tooltip):
		_tooltip.queue_free()
	_tooltip = null


func _refresh_tooltip_text() -> void:
	if not (_tooltip and is_instance_valid(_tooltip)):
		return
	var kv: Array = INFO.get(str(_def.get("kind", "")), ["?", ""])
	var debuff: bool = not bool(_def.get("is_buff", true))
	var title_lbl: Label = _tooltip.get_node("Box/Title")
	title_lbl.text = Loc.t(str(kv[0])) + (Loc.t(" (DEBUFF)") if debuff else "")
	title_lbl.add_theme_color_override("font_color", HudTheme.BAD if debuff else HudTheme.ACCENT)
	var desc: String = str(kv[1])
	var item_key: String = str(ITEM_KINDS.get(str(_def.get("kind", "")), ""))
	if item_key != "":
		desc = Loc.pct(Loc.t(desc).format(Items.format_map(Items.get_def(item_key))))
	if str(_def.get("kind", "")) == "team_boon":
		var boon: String = str(_def.get("boon", ""))
		desc = Loc.pct(Loc.t(desc).format({"gain": "%s %s" % [Loc.t(str(CastleWaves.BOONS[boon]["ad"])), CastleWaves.boon_text(boon, float(_def.get("gain", 0.0)))]}))
	(_tooltip.get_node("Box/Desc") as Label).text = desc
	var extra: Label = _tooltip.get_node("Box/Extra")
	var stacks: int = int(_def.get("stacks", 0))
	var remaining: float = float(_def.get("remaining", -1.0))
	var parts: Array = []
	if stacks > 1:
		parts.append(Loc.t("Yük: %d") % stacks)
	if remaining >= 0.0:
		parts.append(Loc.t("Kalan: %.0fs") % remaining)
	extra.visible = not parts.is_empty()
	extra.text = " | ".join(parts)


func _update_tooltip_position() -> void:
	if not (_tooltip and is_instance_valid(_tooltip)):
		return
	HudTooltip.place_above(_tooltip, self)


func _find_canvas_layer() -> Node:
	var n: Node = self
	while n:
		if n is CanvasLayer:
			return n
		n = n.get_parent()
	return get_tree().current_scene if is_inside_tree() else null
