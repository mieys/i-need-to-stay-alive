extends RefCounted

const LANGUAGES: Array = [["tr", "Türkçe"], ["en", "English"], ["de", "Deutsch"], ["es", "Español"], ["fr", "Français"], ["it", "Italiano"],
	["pt", "Português (BR)"], ["pl", "Polski"], ["ru", "Русский"], ["zh", "简体中文"]]
const SOURCE := "tr"
const PO_DIR := "res://localization/"
const PSEUDO_EXPANSION := 0.35

static var _loaded: Translation = null
static var _current: String = SOURCE


static func codes() -> Array:
	var out: Array = []
	for l in LANGUAGES:
		out.append(l[0])
	return out


static func names() -> Array:
	var out: Array = []
	for l in LANGUAGES:
		out.append(l[1])
	return out


static func index_of(code: String) -> int:
	return maxi(codes().find(code), 0)


static func current() -> String:
	return _current


static func os_default() -> String:
	var os_lang: String = OS.get_locale_language()
	if os_lang == SOURCE:
		return SOURCE
	if codes().has(os_lang) and ResourceLoader.exists(PO_DIR + os_lang + ".po"):
		return os_lang
	return "en" if ResourceLoader.exists(PO_DIR + "en.po") else SOURCE


static func apply(code: String) -> void:
	setup_font_fallbacks()
	if not codes().has(code):
		code = SOURCE
	if _loaded != null:
		TranslationServer.remove_translation(_loaded)
		_loaded = null
	if code != SOURCE:
		var path: String = PO_DIR + code + ".po"
		if ResourceLoader.exists(path):
			var t: Translation = load(path) as Translation
			if t != null:
				TranslationServer.add_translation(t)
				_loaded = t
		else:
			push_warning("Localization: %s yok, Türkçe kalıyor" % path)
			code = SOURCE
	_current = code
	TranslationServer.set_locale(code)
	_apply_pseudo()


const FONT_DIR := "res://assets/fonts/"
const FONT_CJK := "VonwaonBitmap-16px.ttf"
const FONT_FALLBACKS := {
	"m5x7.ttf": ["monogram-extended.ttf", FONT_CJK],
	"PixeloidSans.ttf": [FONT_CJK], "PixeloidSans-Bold.ttf": [FONT_CJK], "Nunito-SemiBold.ttf": [FONT_CJK],
	"monogram-extended.ttf": [FONT_CJK], "PixelifySans-Regular.ttf": [FONT_CJK], "PixelifySans-Medium.ttf": [FONT_CJK],
	"PixelifySans-SemiBold.ttf": [FONT_CJK], "PixelifySans-Bold.ttf": [FONT_CJK]}
static var _fonts_ready: bool = false


static func setup_font_fallbacks() -> void:
	if _fonts_ready:
		return
	_fonts_ready = true
	for base in FONT_FALLBACKS:
		if not ResourceLoader.exists(FONT_DIR + base):
			continue
		var f: Font = load(FONT_DIR + base) as Font
		var fb: Array[Font] = []
		for name in FONT_FALLBACKS[base]:
			if ResourceLoader.exists(FONT_DIR + name):
				fb.append(load(FONT_DIR + name) as Font)
		if f != null and not fb.is_empty():
			f.fallbacks = fb


static func t(msg: String) -> String:
	return TranslationServer.translate(msg)


static func t_short(msg: String) -> String:
	if _current == SOURCE:
		return msg
	var s: String = TranslationServer.translate(msg)
	return "" if s == msg else s


static func pct(s: String) -> String:
	if _current == SOURCE or s.find("%") < 0:
		return s
	var re := RegEx.new()
	re.compile("%(\\d+(?:[.,]\\d+)?)")
	return re.sub(s, "$1%", true)


static var _def_cache: Dictionary = {}


static func localized(cache_key: String, src: Dictionary) -> Dictionary:
	if _current == SOURCE or src.is_empty():
		return src
	var c: Array = _def_cache.get(cache_key, [])
	if c.size() == 2 and c[0] == _current:
		return c[1]
	var d: Dictionary = _deep(src)
	_def_cache[cache_key] = [_current, d]
	return d


static func _is_text_key(k: String) -> bool:
	return k == "name" or k == "desc" or k == "text" or k == "passive" or k.ends_with("_name") or k.ends_with("_desc")


static func _deep(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = (v as Dictionary).duplicate()
		for k in d:
			var x: Variant = d[k]
			if x is String and str(k).ends_with("short_desc"):
				var tx: String = t(x)
				if tx == x:
					var lk: String = str(k).trim_suffix("short_desc") + "desc"
					if not d.has(lk):
						lk = str(k).trim_suffix("_short_desc")
					if (v as Dictionary).get(lk) is String:
						tx = t(str((v as Dictionary)[lk]))
				d[k] = pct(tx)
			elif x is String and _is_text_key(str(k)):
				d[k] = pct(t(x))
			elif x is Dictionary or x is Array:
				d[k] = _deep(x)
		return d
	if v is Array:
		var a: Array = (v as Array).duplicate()
		for i in a.size():
			if a[i] is Dictionary or a[i] is Array:
				a[i] = _deep(a[i])
		return a
	return v


static func _apply_pseudo() -> void:
	var on: bool = OS.get_environment("DIL_SAHTE") == "1"
	if on == TranslationServer.pseudolocalization_enabled:
		return
	if on:
		ProjectSettings.set_setting("internationalization/pseudolocalization/replace_with_accents", false)
		ProjectSettings.set_setting("internationalization/pseudolocalization/expansion_ratio", PSEUDO_EXPANSION)
		ProjectSettings.set_setting("internationalization/pseudolocalization/prefix", "[")
		ProjectSettings.set_setting("internationalization/pseudolocalization/suffix", "]")
	TranslationServer.pseudolocalization_enabled = on
	TranslationServer.reload_pseudolocalization()
