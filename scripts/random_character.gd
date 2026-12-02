extends RefCounted

## RASTGELE KARAKTER (2026-12-01): karakter seçimi ızgarasının BAŞINDAKİ "?" kartı. Kullanıcı: simge = Raven fa13 soru işareti; karakter oyun
## GERÇEKTEN başlarken belli olur (kartı seçince değil).
## - Arayüzde kimliği ID (0; Characters.DEFS'te yok, get_def Talon döndürür -> önce is_random sor).
## - Ağda: rastgele seçen oyuncunun char_id'si EKSİ sayıdır = -(önceden atılan zar). Herkes yalnız "?" görür; oyun başlarken her eş eksiyi
##   atar (network_manager.gd _resolve_random_characters) - ek RPC / ek tur yok. Zarı seçen kendi açık karakterlerinden atar (kilitler makineye özel).
## - Oyun başlayınca seçim biter: lobiye dönünce / sonraki koşuda en son çıkan karakter seçili gelir.
## Kullanım: const RandomCharacter := preload("res://scripts/random_character.gd") (class_name YOK).

const ID := 0
const NAME := "Rastgele"
const DESC := "Oyun başlayınca açık karakterlerinden biri rastgele seçilir."
const ICON := preload("res://assets/ui/random_char.png") ## 16x16, ekranda yüz portresiyle aynı katla
const MP := preload("res://scripts/meta_progress.gd")


static func is_random(char_id: int) -> bool:
	return char_id <= ID


## Sahip olunan (seçim ızgarasında görünen) karakterlerden biri.
static func pick() -> int:
	var pool: Array = Characters.DEFS.keys().filter(func(id: int) -> bool: return MP.is_unlocked(MP.CHAR, id))
	return int(pool.pick_random()) if not pool.is_empty() else 1


## Ağa gönderilecek değer: gizli zar.
static func net_token() -> int:
	return -pick()


## Oyun başlarken gerçek karakter kimliği. Gerçek kimlik olduğu gibi döner.
static func resolve(char_id: int) -> int:
	if char_id < ID:
		return -char_id
	return pick() if char_id == ID else char_id


static func display_name(char_id: int) -> String:
	return NAME if is_random(char_id) else str(Characters.get_def(char_id).get("name", ""))
