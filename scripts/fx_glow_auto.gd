extends RefCounted

## EFEKTLERE HAFİF PARILTI (2026-11-20, madde 800; kullanıcı: "matthew'in yetenek efektlerinin dış kısmına eklediğimiz (aynı şekilde büyücü kızın
## arcane patlamasına da) özel efektleri oyundaki tüm efektlere uygulamak ..." + "kendi shaderı olan efektlere yapmayalım" + parça parça kendi
## seçimi: https://claude.ai/artifact/4YZeQXsVJcQKTyzaPDfXuL).
## atmosphere.gd _on_node_added her Sprite2D / AnimatedSprite2D için queue() çağırır (gece ışığı kataloğuyla aynı kanca: yerel + uzak kopyalar aynı
## sahne / betik yolundan doğduğu için MP'de kendiliğinden, ek senkron yok). Bir kare sonra (efekt _ready'de kendi malzemesini takabilsin) düğümün
## PARÇA ANAHTARI hesaplanır; scripts/fx_glow_secim.gd ONAY listesindeyse ve düğüm / atası malzeme taşımıyorsa scripts/fx_pixel_glow.gd malzemesi
## takılır (Matthew / Arcane ile aynı hale + nefes). Kendi shader'ı olanlar, parçacık / Line2D / Polygon2D / _draw ile çizilenler dokunulmaz.
## Parça anahtarı tools/fx_parilti/canli_tarama.gd _key_of ile BİREBİR aynı kural (seçim sayfası o taramadan kuruldu) - birini değiştirirsen ikisini.
## Seçimi değiştirmek: sayfada seç -> python tools/fx_parilti/karar_yaz.py (ArtifactData ile out/secimler'e indirilen kararlardan) -> fx_glow_secim.gd.

const FxPixelGlow := preload("res://scripts/fx_pixel_glow.gd")
const Secim := preload("res://scripts/fx_glow_secim.gd")

## Genel yardımcı betikler: anahtara doku adı eklenir (aynı betik birçok farklı efekti çizer).
const GENERIC_SCRIPTS: Array[String] = ["fx_oneshot_sprite", "fx_animation", "fx_animation_sequence", "fx_pixel_burst", "fx_buyucu_sheet",
	"fx_matthew_sheet", "fx_evo_burst", "fx_evo_loop", "fx_ring", "fx_slash", "fx_enchant_sprite", "fx_enchant_pixel", "fx_enemy_ability",
	"fx_hit_blood", "fx_particle_trail", "fx_projectile_orb", "item_trigger_fx_base"]
## Tür başına güç (GLOW x): küçük / sık efektler (vuruş kıvılcımı, namlu, mermi isabeti) hafif - kalabalıkta göz yormasın.
const STRENGTH_SMALL := 0.6
const SMALL_PREFIXES: Array[String] = ["fx_hit_", "fx_namlu_", "fx_tabanca_", "fx_tufek_", "fx_pompali_", "fx_revolver_", "fx_makineli_",
	"fx_crossbow_", "fx_sword_hit", "fx_mizrak_hit", "fx_poison_hit"]
## Ayar: false = hiçbir efekt parlamaz (eski görünüş birebir).
static var enabled := true


static func strength_for(key: String) -> float:
	var base := key.split(":")[0]
	for p: String in SMALL_PREFIXES:
		if base.begins_with(p):
			return STRENGTH_SMALL
	return 1.0


## atmosphere.gd node_added: yalnız sprite'lar, bir kare sonra karar (efektin kendi _ready'si bitsin).
static func queue(node: Node) -> void:
	if enabled and (node is Sprite2D or node is AnimatedSprite2D):
		_apply_deferred.call_deferred(node)


## Dokusunu add_child'dan SONRA alan efektler (setup(), ilk karede kare seçimi): doku yokken anahtar "...:doku" / kare 0 çıkar -> birkaç kare
## sonra yeniden bakılır (gerçek oyun doğrulaması: 13 onaylı parça ilk bakışta dokusuzdu).
const RETRY_FRAMES := 4


static func _apply_deferred(node: Node, tries: int = 0) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or node.is_queued_for_deletion():
		return
	var ci := node as CanvasItem
	if _has_material(ci):
		return
	var key := key_of(node)
	var cell := _cell_px(node)
	if (key.ends_with(":doku") or cell == Vector2.ZERO) and tries < RETRY_FRAMES:
		node.get_tree().process_frame.connect(_apply_deferred.bind(node, tries + 1), CONNECT_ONE_SHOT)
		return
	if key == "" or not Secim.ONAY.has(key) or cell == Vector2.ZERO:
		return
	ci.material = FxPixelGlow.material(cell, false, strength_for(key))
	applied[key] = int(applied.get(key, 0)) + 1


## Parlatılan parça -> sayı (doğrulama / test; tools/fx_parilti/dogrula.gd).
static var applied := {}


## Parça anahtarı ("" = efekt değil: arayüz, yaratık / oyuncu gövdesi, harita). canli_tarama.gd _key_of ile aynı.
static func key_of(n: Node) -> String:
	if (n as CanvasItem).get_canvas_layer_node() != null:
		return ""
	var tree := n.get_tree()
	var top: Node = tree.current_scene if tree else null
	var p: Node = n
	while p != null and p != top and p != (tree.root if tree else null):
		var is_player: bool = p.is_in_group("player") or p.is_in_group("remote_players")
		if is_player or p.is_in_group("enemies") or p.name == "Harita":
			if p == n.get_parent() or p == n:
				return ("oyuncu_ek:" + _tex_name(n)) if is_player else ""
			break
		var sp: String = p.scene_file_path
		if sp != "":
			if sp.begins_with("res://scenes/creatures/") or sp.ends_with("/player.tscn") or sp.ends_with("remote_player.tscn"):
				return ""
			return sp.get_file().get_basename()
		var sc: Script = p.get_script()
		if sc != null and sc.resource_path != "":
			var b: String = sc.resource_path.get_file().get_basename()
			if b == "player" or b == "remote_player" or b.begins_with("enemy"):
				return ""
			return b + (":" + _tex_name(n) if GENERIC_SCRIPTS.has(b) else "")
		p = p.get_parent()
	return "doku:" + _tex_name(n)


static func _tex_name(n: Node) -> String:
	if n is Sprite2D and (n as Sprite2D).texture:
		var t: Texture2D = (n as Sprite2D).texture
		if t is AtlasTexture and (t as AtlasTexture).atlas:
			t = (t as AtlasTexture).atlas
		return t.resource_path.get_file().get_basename() if t.resource_path != "" else "doku"
	if n is AnimatedSprite2D and (n as AnimatedSprite2D).sprite_frames:
		var sf: SpriteFrames = (n as AnimatedSprite2D).sprite_frames
		if sf.resource_path != "" and not sf.resource_path.contains("::"):
			return sf.resource_path.get_file().get_basename()
		var a := (n as AnimatedSprite2D).animation
		if sf.has_animation(a) and sf.get_frame_count(a) > 0:
			var t2: Texture2D = sf.get_frame_texture(a, 0)
			if t2 is AtlasTexture and (t2 as AtlasTexture).atlas:
				t2 = (t2 as AtlasTexture).atlas
			if t2 and t2.resource_path != "":
				return t2.resource_path.get_file().get_basename()
	return "doku"


## Kökü (ve kök altındaki uygun sprite'ları) seçimden bağımsız parlatır - önce/sonra çekim araçları (tools/fx_parilti/) için.
static func apply(root: Node, strength: float = 1.0) -> int:
	if strength <= 0.0:
		return 0
	var n := 0
	for node: Node in [root] + root.find_children("*", "", true, false):
		if not (node is Sprite2D or node is AnimatedSprite2D) or _has_material(node as CanvasItem):
			continue
		var cell := _cell_px(node)
		if cell == Vector2.ZERO:
			continue
		(node as CanvasItem).material = FxPixelGlow.material(cell, false, strength)
		n += 1
	return n


static func _has_material(ci: CanvasItem) -> bool:
	var p: Node = ci
	while p is CanvasItem:
		var c := p as CanvasItem
		if c.material != null:
			return true
		if not c.use_parent_material:
			return false
		p = p.get_parent()
	return false


## Shader'ın kare ızgarası (doku pikseli): komşu kare haleye sızmasın.
static func _cell_px(node: Node) -> Vector2:
	if node is Sprite2D:
		var s := node as Sprite2D
		if s.texture == null:
			return Vector2.ZERO
		if s.texture is AtlasTexture:
			return (s.texture as AtlasTexture).region.size / Vector2(s.hframes, s.vframes)
		var base: Vector2 = s.region_rect.size if s.region_enabled else s.texture.get_size()
		return base / Vector2(s.hframes, s.vframes)
	var a := node as AnimatedSprite2D
	if a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation) or a.sprite_frames.get_frame_count(a.animation) == 0:
		return Vector2.ZERO
	var t: Texture2D = a.sprite_frames.get_frame_texture(a.animation, 0)
	if t is AtlasTexture:
		return (t as AtlasTexture).region.size
	return t.get_size() if t else Vector2.ZERO
