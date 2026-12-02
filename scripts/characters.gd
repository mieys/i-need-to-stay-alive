class_name Characters
const Loc := preload("res://scripts/localization.gd") ## dil desteği: Loc.t / Loc.pct (madde 446)

const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")

## Oyunun karakter kayıt defteri: karakterler LPC generator'da tasarlanıp
## kare kare export ediliyor, atlas + SpriteFrames'e çevrilip buraya
## ekleniyor. Yetenekler player.gd'deki eski yetenek kimlikleriyle (1-9,
## artık 10+ de olabilir) eşleştirilir - "skill" alanı
## GameManager.selected_character'a yazılır ve yetenek kodu hiç değişmeden
## çalışır. Bir karakterin isteğe bağlı ikinci (temel) bir aktif yeteneği
## olabilir: "skill2" alanı (bkz. Öykü) - varsa ayrı bir tuşla (bkz.
## game_manager.gd "skill2" action) tetiklenir, kendi süre/bekleme
## süresine sahiptir (bkz. player.gd SKILL2_TIMING). "passive" alanı hem
## seçim ekranında metin olarak gösterilir hem de (varsa "passive_icon")
## HUD'da küçük bir ikonla gösterilir; oynanışa etkisi varsa
## player.gd _process_character_passive içinde "skill" id'sine göre
## işlenir.
##
## Yeni karakter eklemek için: atlas/frames/portre dosyalarını üret,
## DEFS'e yeni bir kayıt ekle - seçim ekranı kartı otomatik oluşturur.

## TÜM karakterlerin PAYLAŞILAN taban hareket hızı (bkz. player.gd "speed"
## export'unun varsayılanı, oradan buraya taşındı). remote_player.gd, hızlı
## hareket ederken yürüme animasyonunu (speed_scale) player.gd ile AYNI
## oranda hızlandırabilmek için gözlemlediği ağ hızını bu değere bölüyor -
## iki tarafın da AYNI sayıyı ayrı ayrı yazmaması için (bkz. CLAUDE.md
## paylaşılan formül kuralı) tek kaynak burası.
const BASE_MOVE_SPEED := 252.0

const DEFS := {
	1: {
		"name": "Talon",
		## Kullanıcı isteği (YENİ KİT - eski Devleşme/Yer Sarsıntısı kitinin
		## TAMAMEN yerine geldi): "Talon yeni skilleri" - silah temalı 3 aktif
		## yetenek + yığılan bir pasif (bkz. player.gd _skill_talon_weapon_
		## salvo/_skill_talon_dash/_skill_talon_mirror_form). İkonlar bu kitin
		## kendi ikonları (kullanıcı 2026-11-15 doğruladı; eski "geçici ikon"
		## notu bayattı).
		## DÜZELTME (kullanıcı isteği: "R ile Q'nun yerini değiştir") - id
		## NUMARALARI (38=Q/ULTİ, 37=skill3/R) AYNI kaldı, sadece HANGİ
		## fonksiyonun hangi id'ye bağlı olduğu player.gd'de swap edildi (bkz.
		## _activate_skill/_activate_skill3 match blokları, SKILL_TIMING[38]/
		## SKILL3_TIMING[37]) - Ayna Formu artık R'de, Hamle Vuruşu Q'da.
		## SONRAKİ TUR DÜZELTME (kullanıcı bildirimi: "talonun q su ulti olarak
		## algılandığı için çok fazla kalkan harcıyor, ultisinin R tuşu olması
		## gerek") - Q/R TUŞLARI (yukarıdaki "skill"/"skill3" id'leri) bir daha
		## DEĞİŞMEDİ, SADECE hangisinin "gerçek ulti" (ağır kalkan bedeli +
		## metindeki "ULTİ:" etiketi) sayıldığı player.gd _activate_skill()/
		## _activate_skill3()'te swap edildi - Hamle Vuruşu (Q, 4sn bekleme,
		## çok sık kullanılıyor) artık HAFİF/TEMEL bedeli ödüyor, Ayna Formu
		## (R, 120sn bekleme, gerçekten ulti hissi veren yetenek) artık AĞIR/
		## ULTİ bedelini ödüyor - metin etiketleri de buna göre aşağıda swap
		## edildi.
		## ===== DASH YETENEKLERİ E'DE (kullanıcı kararı 2026-11-12, KALICI) =====
		## "dash atma ile ilgili tüm yetenekler E ile değişsin (Elara Q, Assasin Q, Talon Q) - Q'ya basıp dash atmak E'ye göre çok zor. Bu kalıcı bir
		## değişim: ilerde 'E yeteneğini güçlendir' denince E = DASH yeteneğidir." Talon: E = Hamle Vuruşu (id 38, atılış), Q = Silah Salvosu (id 36).
		## Slot değişimi TAM yapıldı: DEFS skill/skill2, player.gd _activate_skill/_activate_skill2 + SKILL_TIMING/SKILL2_TIMING + bitiş fonksiyonları, evrim
		## yuvaları VE kimlikleri (talon_e* = Hamle Vuruşu, talon_q* = Silah Salvosu), damage_stats.gd SLOT tablosu. Açılış seviyesi yuvaya bağlı: Q 1., E 5.
		## seviye (dash artık 5'te açılır). Aşağıdaki eski notlardaki "Q/E" harfleri 2026-11-12 öncesini anlatır.
		"skill": 36,
		"skill_name": "Silah Salvosu",
		## 2026-09-28 yetenek evrimleri: kalkan yenileme "Kalkan Hamlesi" evrimine geçti, bekleme 4 -> 10 sn.
		"skill_desc": "YETENEK: 3sn boyunca tüm silahların dışa dönük olarak etrafında 2 tur atıp sürekli saldırır, bu esnada %400 saldırı hızı kazanırlar ancak hasarları %25 azalır. (20sn bekleme)",
		"skill_short_desc": "YETENEK: 3sn boyunca silahların etrafında dönüp %400 saldırı hızıyla ateş eder (hasarları %25 azalır).",
		"skill_icon": "res://assets/skills/talon_yer_sarsintisi_icon.png",
		"skill2": 38,
		"skill2_name": "Hamle Vuruşu",
		"skill2_desc": "TEMEL: İleri kısa bir hamle yapar, isabet ettiği düşmanlara tüm silahlarının toplam hasarının %60'ı kadar hasar verir; hamle bitince tüm silahlar 3 atışı üst üste ateşler. (10sn bekleme)",
		"skill2_short_desc": "TEMEL: İleri atılıp silahlarının toplam hasarının %60'ını vurur; ardından tüm silahlar 3 kez ateşler.",
		"skill2_icon": "res://assets/skills/talon_devlesme_icon.png",
		"skill3": 37,
		"skill3_name": "Ayna Formu",
		"skill3_desc": "ULTİ: 15sn boyunca her silahının bir aynalı kopyası belirir (silah sayısı 2 katına çıkar, hepsi eşit aralıklarla etrafını sarar) - her kopya bağımsız ateş eder. Kopya başına saldırı gücü %4 azalır. (120sn bekleme)",
		"skill3_short_desc": "ULTİ: 15sn boyunca her silahının bağımsız ateş eden aynalı bir kopyası belirir.",
		## DÜZELTME (kullanıcı isteği: gerçek sanat eseri ikonlar) - eskiden
		## Q ile AYNI geçici "talon_devlesme_icon.png" dosyasını paylaşıyordu,
		## artık kendi özel ikonu var.
		"skill3_icon": "res://assets/skills/talon_ayna_formu_icon.png",
		"passive": "Yetenek kullandıkça yığılan güç: her kullanımda 6sn süren bir yük kazanır (en fazla 5, +%5 saldırı gücü / +%4 hasar azaltma her yük) - yetenek kullanılmazsa yükler 2sn'de bir azalır.",
		"passive_short_desc": "Her yetenek kullanımı 6sn süren bir yük verir (en fazla 5): yük başına +%5 saldırı gücü ve +%4 hasar azaltma.",
		"passive_icon": "res://assets/skills/talon_passive_icon.png",
		"frames": "res://assets/characters/talha_frames.tres",
		"portrait": "res://assets/characters/talha_portrait.png",
		## Kullanıcı isteği (2026-09-22, new characters.zip): yeni 48x48 sprite sayfaları (idle/walk/run/eat/hurt/read/shrug/downed/death + kullanılmayan
		## strike/chop/pickup - tools/import_character_sheets.py). Gömülü gölge YOK: piksel elips ayak gölgesi (ground_shadow.gd).
		## Kullanıcı isteği (boyut): "Elara, büyücü kız, vampir çocuk, talon, melek ve korsan ... boyutunu %25 arttır" -
		## ölçek 1.78947 x 1.25 = 2.2368375 (EntityScale 0.95 ile oyun içi 2.125 px/sanat pikseli).
		## Karakter büyüyünce ayaklar aşağı kayacağı için offset.y telafi edildi: (41 - 24 - 1.8) x 2.125 = 32.3 px,
		## yani ayaklar eskisi gibi zemin çizgisinde kalır ve gölge (ground_shadow_y = 32.5) aynı yerde durur.
		## Gölge yarıçapı da karakterle orantılı büyütüldü (x1.25).
		## "run" klibi hareket hızı bonusu %15'i aşınca oynar (talimat) - eski "always_walk" kaldırıldı.
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(17.5, 6.25),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
	},
	## DÜZELTME (kullanıcı isteği: "Oakley yeni yetenekleri", sonra "Oakley ve
	## Melek aynı karakter değil, sadece aynı yetenekleri kullanıyorlardı -
	## Melek'e sakın dokunma") - eski kit (Can Basma ULTİ + Kalkan Yenileme
	## TEMEL) SADECE Oakley'de TAMAMEN yeni bir kitle değiştirilmişti: Çiçek
	## (Q, yük tabanlı), Sarmaşıklar (E), Arı Sürüsü (R). Melek (char 10)
	## KENDİ eski kitini AYNEN koruyor - iki karakter geçmişte skill/skill2
	## numaralarını (1/10) PAYLAŞIYORDU ama bu SADECE sayısal id paylaşımıydı.
	## SONRAKİ TAM KİT DEĞİŞİKLİĞİ (kullanıcı isteği: "Oakleyin pasifi
	## silinecek ve Q su bundan sonra pasifi olacak... Oakleyin R yeteneği
	## artık boşta kalan Q yeteneği olacak... Yeni R yeteneği ise canı en az
	## olan arkadaşına koruyucu bir büyü yapar") - üç yönlü rotasyon: Çiçek
	## (eski Q, id 1) artık bir tuş yeteneği DEĞİL, tamamen otomatik bir
	## PASİF (bkz. player.gd _process_oakley_passive/_spawn_oakley_flower_
	## auto - 2 yük sistemi kaldırıldı, artık tek sabit aralıkla kendiliğinden
	## düşüyor); Arı Sürüsü (eski R, id 33) Q'ya taşındı; yepyeni bir yetenek
	## (Koruyucu Büyü, id 39) R'nin yeni sahibi. Eski düşük-can tetiklemeli
	## kalkan/can pasifi TAMAMEN silindi. player.gd tarafında Oakley'e özel
	## dallar SADECE "GameManager.selected_char_id == 2" kontrolüyle
	## ayrılıyor, Melek'in roster id'si (10) bunların hiçbirine dahil değil.
	2: {
		"name": "Oakley",
		## DÜZELTME (kullanıcı isteği: "Oakleyin R yeteneği artık boşta kalan Q
		## yeteneği olacak") - Arı Sürüsü buraya taşındı, id/metin/ikon
		## DEĞİŞMEDİ (bkz. eski skill3 alanları, artık burada).
		"skill": 33,
		"skill_name": "Arı Sürüsü",
		## 2026-09-25 ikinci tasarım (sabit alan yerine takip eden koruyucu sürü) - bkz. fx_oakley_bee_guard.gd sabitleri.
		"skill_desc": "YETENEK: 10sn boyunca etrafını geniş bir halka halinde saran minik arılar çağırır. Halkaya giren yaratıklar geri itilir ve zehirlenir: her etki 1 zehir yükü ekler (en fazla 10), her yük 4sn boyunca toplam saldırı gücünün %20'si kadar hasar verir. Aynı yaratık saniyede en fazla bir kez etkilenir. (20sn bekleme)",
		"skill_short_desc": "YETENEK: 10sn etrafını saran arılar, halkaya giren yaratıkları geri itip zehirler.",
		"skill_icon": "res://assets/skills/oakley_ari_suru_icon.png",
		"skill2": 10,
		"skill2_name": "Sarmaşıklar",
		"skill2_desc": "TEMEL: Yakındaki yaratıklara doğru ilerleyen 3 sarmaşık yaratır (6sn). İsabet eden yaratığı 4sn yere sabitler (hareket edemez, saldırabilir) ve saldırı gücünün %40'ı kadar hasar verir (aynı hedef bir kullanımda yalnız 1 kez hasar alır). Bosslar sabitlenmez, bunun yerine %30 yavaşlar. (16sn bekleme)",
		"skill2_short_desc": "TEMEL: Yaratıklara 3 sarmaşık salar; isabet edeni 4sn yere sabitler ve saldırı gücünün %40'ı kadar hasar verir (hedef başına 1 kez).",
		"skill2_icon": "res://assets/skills/oakley_sarmasik_icon.png",
		## DÜZELTME (kullanıcı isteği: "Yeni R yeteneği ise canı en az olan
		## arkadaşına koruyucu bir büyü yapar...") - bkz. player.gd
		## _skill_oakley_bond/OAKLEY_BOND_* sabitleri.
		## Kullanıcı isteği: "oakleyin ultisinin ikonunu 1-2 gün önce yüklediğimiz ve sonra
		## kaldırdığımız pasif ikonu olarak göster" - oakley_passive_icon.png 17 Eylül'de
		## eklenmişti, pasif Çiçek'e dönüşünce (bkz. "passive_icon" aşağıda, artık
		## oakley_cicek_icon.png) kullanımdan çıkmıştı; ULTİ (Koruyucu Büyü) ikonu olarak geri geldi.
		## 2026-10-18 (madde 266): id 39 artık HAYAT AĞACI (Koruyucu Büyü bağlı değil). Sayılar scripts/oakley_tree.gd sabitleri
		## (DURATION, HEAL_*, SHIELD_AP_RATIO, ROOT_*), metin testi tests/test_oakley_abilities.gd. İkon şimdilik eski R ikonu.
		"skill3": 39,
		"skill3_name": "Hayat Ağacı",
		"skill3_icon": "res://assets/skills/oakley_passive_icon.png",
		"skill3_desc": "ULTİ: Önüne bir tohum eker, tohum 20sn ayakta kalan bir Hayat Ağacı'na dönüşür ve büyüdüğü an çevresindeki yaratıkları geri iter. Bir oyuncunun görüş alanı kadar geniş gölgesindeki dostlar (kendisi dahil) her saniye saldırı gücünün %15'i + azami canın %1'i kadar can ve saldırı gücünün %8'i kadar mana kalkanı yeniler. Her 1sn'de kökleri en yakın 4 yaratığa uzanır, saldırı gücünün %40'ı kadar hasar verip 6sn yere sabitler (bosslar sabitlenmez, %30 yavaşlar). Ağaç solarken etrafına 3 çiçek bırakır. (60sn bekleme)",
		"skill3_short_desc": "ULTİ: 20sn ayakta kalan bir Hayat Ağacı diker: gölgesindeki dostları iyileştirir, kökleri yaratıklara vurup onları sabitler.",
		## DÜZELTME (kullanıcı isteği: "Oakleyin pasifi silinecek ve Q su
		## bundan sonra pasifi olacak, ve otomatik olarak yakınlarına çiçek
		## bırakacak... 2 yük olayı falan yok bunda dolduğu anda oakleyin
		## yakınında rasgele yerlere bıraksın") - eski düşük-can tetiklemeli
		## kalkan/can pasifi TAMAMEN kaldırıldı, yerine Çiçek geldi (bkz.
		## player.gd _process_oakley_passive/OAKLEY_FLOWER_AUTO_INTERVAL).
		## Çiçeğin ALINDIĞINDA verdiği etkiler (can/kalkan/hız, büyüme) hiç
		## değişmedi - bkz. oakley_flower.gd, SADECE tetikleme yöntemi
		## (yük yerine otomatik zamanlayıcı + rastgele yakın konum) değişti.
		"passive": "Her 18 saniyede bir yakınına rastgele bir noktaya kendiliğinden bir çiçek bırakır (kendisi veya bir dost alabilir, 180sn yerde kalır, sihirli yeşil bir aurayla haritadaki dekorlardan ayırt edilir). Alınırsa saldırı gücünün %50'si kadar can + alanın %2 max mana kalkanı ve saldırı gücünün %15'i kadar mana kalkanı yeniler, ayrıca alanı 2sn boyunca azalarak kaybolan %25 hıza kavuşturur; alınmazsa 5sn'de bir büyüyüp verdiği can/kalkanı kümülatif %40 arttırır (en fazla 2 büyüme).",
		"passive_short_desc": "18 saniyede bir yakınına çiçek düşer; alan can, mana kalkanı ve kısa süreli hız kazanır.",
		## DÜZELTME (kullanıcı isteği: gerçek sanat eseri ikonlar) - eskiden
		## Melek ile AYNI geçici "oyku_ulti_can_basma_icon.png" dosyasını
		## paylaşıyordu, artık pasif haline gelen Çiçek'in KENDİ ikonu.
		"passive_icon": "res://assets/skills/oakley_cicek_icon.png",
		"frames": "res://assets/characters/oyku_frames.tres",
		"portrait": "res://assets/characters/oyku_portrait.png",
		## Kullanıcı isteği (2026-09-25, new characters.zip #3): eski LPC atlası (oyku_atlas.png, silindi) yerine yeni 48x48 sayfalar
		## (tools/import_character_sheets.py, anahtar "oakley" -> assets/characters/oakley/sheets; dosya adları oyku_*
		## korundu). Aynı üretici kanvası (OLCU: gövde 14x37, ayak satırı 40) - Talon/Elara'yla AYNI ölçek/offset/gölge
		## yüksekliği; gölge genişliği aynı gövde genişliğindeki (14) Matthew'in küçültme öncesi değeri.
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(15.25, 6.25),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
	},
	3: {
		"name": "Matthew",
		## Kullanıcı isteği (2026-09-22): "Matthew'in yeni skili (diğer yeteneklerini bozmadan bunu Q'ya
		## yerleştir hız yeteneğini E'ye kalkan yeteneğini de R'ye yerleştir)" - Tilki Hücumu (yeni, id 43)
		## Q'ya geldi, Vahşi Hız (id 21) E'de DEĞİŞMEDEN kaldı, Feda Kalkanı (id 9) R/skill3'e taşındı
		## (bkz. player.gd _activate_skill/_activate_skill3 - eşleşen "Matthew Q/R yer değişimi" notları).
		"skill": 43,
		## 2026-10-08 (kullanıcı: "matthewin tilkisini wolf-hellhound spritesheet'indeki ile değiştir... adını köpek yapalım"): evcil hayvan
		## artık KÖPEK - Tilki Hücumu -> Köpek Hücumu (skill id 43 ve kod içi `fox` adları BİLEREK aynı kaldı).
		## 2026-10-12 REWORK (madde 98, kullanıcı: "Q bundan sonra köpeğiyle değil kendi şimşek gücüyle alakalı ... artık köpek yok ama
		## dosyalarını silme"): köpek gitti, kit şimşek oldu. Q aynı kurallar (id 43) - köpek yerine şimşek; E YENİ (Elektrik Topu, id 50;
		## eski Vahşi Hız id 21 kalktı); R aynı kalkan (id 9) ama köpek gerektirmez, yıldırım temalı; pasif YENİ (Yıldırım Hızı).
		## Sayılar scripts/matthew_lightning.gd'de; ikonlar tools/gen_matthew_lightning_fx.py (eski köpek/pati/tilki ikonları duruyor).
		"skill_name": "Şimşek Hücumu",
		"skill_desc": "YETENEK: Görüş alanındaki en yakın 6 düşmana sırayla yıldırım hızıyla atılıp vurursun, her vuruş saldırı gücünün %110'u kadar hasar verir; sonra başladığın yere dönersin. Atılırken hasar almazsın. (10sn bekleme)",
		"skill_short_desc": "YETENEK: En yakın 6 düşmana sırayla atılıp vurursun (her biri saldırı gücünün %110'u), sonra geri dönersin; atılırken hasar almazsın.",
		"skill_icon": "res://assets/skills/matthew_simsek_hucumu_icon.png",
		"skill2": 50,
		"skill2_name": "Elektrik Topu",
		## Madde 787 2. tur (kullanıcı seçimi): sabit %20 hız kalktı -> her çarpma 1 sn +%5 toplam hareket hızı (en çok %25).
		"skill2_desc": "TEMEL: 3 saniye boyunca elektrik topuna dönüşürsün: dokunulmaz olursun ve silahların içe çekilir. Değdiğin yaratık saldırı gücünün %200'ü kadar hasar alıp fırlar; fırlayan yaratık başka bir yaratığa çarparsa o da aynı hasarı alır. Her çarpma 1 saniyeliğine %5 toplam hareket hızı verir (en fazla %25). (20sn bekleme)",
		"skill2_short_desc": "TEMEL: 3sn dokunulmaz bir elektrik topuna dönüşürsün; çarptığın yaratıklar saldırı gücünün %200'ü kadar hasar alıp fırlar.",
		"skill2_icon": "res://assets/skills/matthew_elektrik_topu_icon.png",
		"skill3": 9,
		## Madde 787 (2026-11-19): eski "Yıldırım Kalkanı" artık kalkan DEĞİL ("artık kalkan veren bir skill değil") -> Plazma Yükü:
		## 15 sn hareketle şarj biriktirir (patlama %400 -> tam şarjda %700 SG), R'ye tekrar basınca ya da süre sonunda patlar.
		"skill3_name": "Plazma Yükü",
		## 2. tur (2026-11-19): ulti açıkken %20 toplam hareket hızı, şarj TAVANSIZ ve gidilen yoldan (taban hızla 1 sn'lik yol = +%20 SG).
		"skill3_desc": "ULTİ: 15 saniye boyunca bedenin yıldırımla dolar: gözlerin sarı parlar, %20 toplam hareket hızı kazanırsın ve attığın her adım sınırsız şarj biriktirir (taban hızla her saniyelik yol saldırı gücünün %20'si kadar; ne kadar hızlı ve uzağa gidersen o kadar büyür); şarj arttıkça bedenin plazmaya döner. R'ye tekrar basarak istediğin an patlayabilirsin, yoksa süre dolunca kendiliğinden patlarsın: çevrendeki yaratıklara saldırı gücünün %400'ü + biriken şarj kadar hasar verip onları itersin. (120sn bekleme)",
		"skill3_short_desc": "ULTİ: 15sn %20 hızlanırsın, gittiğin yol sınırsız şarj biriktirir; R'ye tekrar basınca ya da süre bitince patlarsın.",
		"skill3_icon": "res://assets/skills/matthew_yildirim_kalkani_icon.png",
		"passive": "Yıldırım Hızı: hareket ettiğin her saniye %1 hareket hızı kazanırsın (en fazla %15); durunca bonus 5 saniyede söner. Her kaynaktan kazandığın toplam hareket hızının her %1'i sana %0,5 saldırı hızı verir (toplam saldırı hızı sınırı %600). Koşarken arkanda hızınla uzayan hayalet bir iz bırakırsın. Tam hızda iz güçlenir: değdiği yaratığı 1 saniye sersemletir ve saldırı gücünün %80'i kadar hasar verir.",
		"passive_short_desc": "Yıldırım Hızı: Hareket ettikçe hız kazanırsın (en fazla %15) ve hız saldırı hızı da verir; tam hızdaki izin yaratıkları sersemletir.",
		"passive_icon": "res://assets/skills/matthew_yildirim_hizi_icon.png",
		"frames": "res://assets/characters/matthew_frames.tres",
		"portrait": "res://assets/characters/matthew_portrait.png",
		## Kullanıcı isteği (2026-09-23, new characters.zip #2): yeni 48x48 sprite sayfaları
		## (idle/walk/run/eat/hurt/read/shrug/down/death + kullanılmayan strike/chop/pickup -
		## tools/import_character_sheets.py). Diğer 48x48 kitin (Talon/Büyücü/Elara/Korsan/
		## Melek) AYNI ölçek/offset/ground_shadow_y sabitleri kullanıldı - aynı üretici/kanvas
		## düzeninden geldiği için (ayak satırı hepsinde 40/48) bu değerler karakterler arası
		## SABİT, sadece gölge genişliği (ground_shadow.x) ölçülen gövde genişliğine göre değişir.
		## DÜZELTME (kullanıcı isteği: "Matthew'in boyutunu %20 küçült") - "scale" x0.8
		## (2.2368375 -> 1.78947, tam olarak diğer 48x48 karakterlerin %25 büyütülmeden ÖNCEki
		## taban ölçeği). "offset" DEĞİŞMEDİ (art-piksel biriminde, sahne ölçeğiyle otomatik
		## küçülür) ama "ground_shadow"/"ground_shadow_y" EKRAN piksели cinsinden SABİT
		## değerlerdi - ölçekle orantılı küçültülmezse gölge artık ayakların altında değil
		## daha AŞAĞIDA kalırdı, bu yüzden ikisi de AYNI x0.8 ile çarpıldı.
		## Kullanıcı isteği (2026-09-23): "matthewi %10 büyüt" - scale x1.1 (1.78947 -> 1.968417); yukarıdaki
		## gerekçeyle gölge (ground_shadow/ground_shadow_y, ekran pikseli) de AYNI x1.1 ile büyütüldü.
		"scale": Vector2(1.968417, 1.968417),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(13.42, 5.5),
		"ground_shadow_y": 28.6,
		"run_speed_ratio": 1.15,
	},
	4: {
		"name": "Lyra",
		"title_name": "Yıldız Çağıran", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Büyücü Kız")
		## Kullanıcı isteği (rework #2): "artık 3 skill sistemine geçtiğimiz
		## için büyücü kızın ultisi diğer 2 skilin varyasyonunu değiştirecek.
		## diğer 2 skill de varolan 4 varyasyonlu temel yeteneği ile 2 parçaya
		## ayrılacak" - eski TEK slot (E, 4 varyasyon arasında dönen) artık
		## İKİ SABİT SET'e bölündü: Set 0 = {E: Arcane Lanet, R: Hortum},
		## Set 1 = {E: Don Nova, R: Meteor Patlaması} (bkz. player.gd
		## BUYUCU_SET_E_VARIATIONS/BUYUCU_SET_R_VARIATIONS). ULTİ artık İKİ
		## slotu da AYNI ANDA diğer sete geçiriyor (bkz.
		## _skill_buyucu_switch_variation - buyucu_variation_set 0<->1).
		"skill": 3,
		"skill_name": "Büyü Değişimi",
		## Kullanıcı isteği (2026-09-24): Büyücü Kız'ın E'si de 1. seviyede açık (diğerlerinde 5) - bkz. skill_unlock_level.
		"skill2_unlock_level": 1,
		"skill_desc": "YETENEK: TEMEL (E) ve ULTİ (R) setini birlikte değiştirir (Set 1: Arcane Lanet + Don Nova <-> Set 2: Hortum + Meteor Patlaması). (1sn bekleme)",
		"skill_short_desc": "YETENEK: E ve R yetenek setini değiştirir (Arcane Lanet + Don Nova <-> Hortum + Meteor Patlaması).",
		## DÜZELTME (kullanıcı bildirimi: "büyücü kızın skill ikonları
		## görünmüyor"): eskiden hem ULTİ hem pasif ikonu, ULTİ tamamen
		## kaldırılmış ESKİ "Hızlı Ateş" yeteneğinin ikonuna
		## (buyucu_hizli_ates_icon.png) işaret ediyordu - assets/skills
		## klasöründe bu kit için özel olarak üretilmiş gerçek ikonlar
		## (buyucu_ulti_buyu_degisimi_icon.png, buyucu_passive_kadim_patlama_
		## icon.png, buyucu_skill_*_icon.png) zaten vardı ama hiçbiri buraya
		## hiç bağlanmamıştı.
		"skill_icon": "res://assets/skills/buyucu_ulti_buyu_degisimi_icon.png",
		## "skill2"/"skill3" alanları SADECE HUD'un ikonlarını göstermesi
		## için (bkz. hud.gd _setup_ability_icons has_skill2/has_skill3
		## kontrolü) - gerçek varyasyon kimlikleri çalışma zamanında
		## player.gd'nin get_skill2_id()/get_skill3_id() override'ları
		## tarafından belirleniyor (bkz. BUYUCU_VARIATION_SKILL2_IDS/
		## BUYUCU_SET_E_VARIATIONS/BUYUCU_SET_R_VARIATIONS). Ad/açıklama de
		## HER KAREDE player.gd'nin get_buyucu_variation_name/desc()'iyle
		## ÜZERİNE YAZILIYOR (bkz. hud.gd _process, skill_icon.gd name_
		## override/desc_override) - buradaki metinler sadece ilk karede/geri
		## düşüş (fallback) değeri.
		"skill2": 22,
		"skill2_name": "Arcane Lanet (Set 1/2)",
		"skill2_desc": "TEMEL (2 setli - Q ile değiştirilir):\n1) Arcane Lanet (mana kalkanı harcamaz): yaratıklar arasında 4 kez sekip her sekişte saldırı gücünün %80'i kadar hasar verir. (4sn bekleme)\n2) Hortum: 15sn boyunca dolaşan 3 hortum çıkarır, her biri değdiği yaratığa saniyede en fazla 1 kez saldırı gücünün %90'ı kadar hasar verir. (30sn bekleme)",
		"skill2_short_desc": "TEMEL (Q ile değişir):\n1) Arcane Lanet: 4 kez seken büyü, sekiş başı %80 hasar.\n2) Hortum: 15sn dolaşan 3 hortum, %90 hasar.",
		## bkz. hud.gd _process (GameManager.selected_char_id == 4 dalı) -
		## HER karede o anki set'e göre skill2_icon.custom_texture'ı burdan
		## (buyucu_variation_set index'iyle, 0 veya 1) seçiyor. Sıra: 0=Arcane
		## Lanet, 1=Don Nova.
		"skill2_icon": "res://assets/skills/buyucu_skill_arcane_lanet_icon.png",
		"skill2_variation_icons": [
			"res://assets/skills/buyucu_skill_arcane_lanet_icon.png",
			"res://assets/skills/buyucu_skill_hortum_icon.png",
		],
		## Karakter seçiminde Q satırına tıklayınca E/R satırları öbür seti gösterir (lobby_select_desktop.gd _set_view). Ad / ikon / metin
		## Set 2 için buradan: "<yuva>_b_name" (Set 1'inki "<yuva>_name"), "<yuva>_variation_icons[1]", skill2/3_desc + _short_desc'in
		## "2) ..." satırı (bkz. set_part). Oyun içi HUD bunları OKUMAZ (hud.gd varyasyon adını player.gd'den alır).
		"skill_set_count": 2,
		"skill2_b_name": "Hortum (Set 2/2)",
		"skill3_b_name": "Meteor Patlaması (Set 2/2)",
		## Kullanıcı isteği (rework #2 devamı): eski Hortum/Meteor Patlaması
		## varyasyonları artık YENİ 3. yetenek (R) slotuna taşındı - bkz.
		## player.gd _buyucu_try_activate_variation_r/BUYUCU_SET_R_VARIATIONS.
		"skill3": 24,
		"skill3_name": "Don Nova (Set 1/2)",
		## 2026-10-04: Don Nova artık dondurmuyor, 6 sn %80 yavaşlatıyor ("donma olayı geliştirmelere eklenecek" - R finali).
		"skill3_desc": "ULTİ (2 setli - Q ile değiştirilir):\n1) Don Nova: 0.5sn durup odaklanır, sonra yavaşça yayılan buz dalgası değdiği yaratıkları 6sn boyunca %80 yavaşlatır ve saldırı gücünün %200'ü kadar hasar verir. (35sn bekleme)\n2) Meteor Patlaması: 3sn odaklanıp (yürüyebilirsin) çevrendeki yaratıkların üstüne saldırı gücünün %120'si kadar hasar veren meteorlar yağdırır. (75sn bekleme)",
		"skill3_short_desc": "ULTİ (Q ile değişir):\n1) Don Nova: buz dalgası 6sn %80 yavaşlatır, %200 hasar.\n2) Meteor Patlaması: 3sn odaklanıp meteor yağdırır, %120 hasar.",
		"skill3_variation_icons": [
			"res://assets/skills/buyucu_skill_don_nova_icon.png",
			"res://assets/skills/buyucu_skill_meteor_icon.png",
		],
		## Statik R ikonu (skill2_icon gibi ilk kare/geri düşüş): evrim kartı (level_up_screen.gd) ve karakter seçimi okur - eskiden
		## yoktu, R satırı ikonsuz kalıyordu. HUD her karede o anki setin ikonunu yazar (hud.gd).
		"skill3_icon": "res://assets/skills/buyucu_skill_don_nova_icon.png",
		## Yetenek evrimleri (2026-10-04) yuvadaki İKİ varyasyonu birden güçlendirir - evrim kartında yuvanın adı ikisini birden
		## söylesin (level_up_screen.gd "<yuva>_evo_name", yoksa "<yuva>_name").
		"skill_evo_name": "Büyü Değişimi",
		"skill2_evo_name": "Arcane Lanet / Hortum",
		"skill3_evo_name": "Don Nova / Meteor Patlaması",
		## (Eski "Kadim Patlama" pasifi 2026-09-23'te silinmişti.) Kullanıcı isteği (2026-10-04): yeni pasif "Büyü Dalgası" - mekanik
		## player.gd _buyucu_on_skill_used + weapon.gd arcane_surge (BUYUCU_PASSIVE_SHOT_MULT). Q (set değişimi) de yetenek sayılır.
		## İkon tools/gen_buyucu_passive_icon.py (48x48 kare ikon - Elara/Korsan pasifleriyle aynı dil).
		"passive": "Büyü Dalgası: E veya ulti yeteneğini kullandığında silahların hedefin tersine sertçe geri tepip aynı anda ateş eder - saldırı bekleme süreleri sıfırlanır ve bu atış %60 daha fazla hasar verir.",
		"passive_short_desc": "Büyü Dalgası: E ya da R kullanınca silahların beklemesi sıfırlanır ve hemen %60 fazla hasarla ateş ederler.",
		"passive_icon": "res://assets/skills/buyucu_passive_icon.png",
		"frames": "res://assets/characters/buyucu_frames.tres",
		"portrait": "res://assets/characters/buyucu_portrait.png",
		## Kullanıcı isteği (2026-09-22, new characters.zip): yeni 48x48 sprite sayfaları (idle/walk/run/eat/hurt/read/shrug/downed/death + kullanılmayan
		## strike/chop/pickup - tools/import_character_sheets.py). Gömülü gölge YOK: piksel elips ayak gölgesi (ground_shadow.gd).
		## Kullanıcı isteği (boyut): "%25 büyüt" - ölçek 1.78947 x 1.25 = 2.2368375 (EntityScale 0.95 ile oyun içi 2.125 px/sanat pikseli).
		## Ayaklar zemin çizgisinde (~32 px) kalsın diye offset.y = -1.8: (41 - 24 - 1.8) x 2.125 = 32.3 px.
		## Gölge yarıçapı da orantılı büyütüldü (x1.25); ground_shadow_y aynı kaldı (ayak çizgisi değişmedi).
		## "run" klibi hareket hızı bonusu %15'i aşınca oynar (talimat) - eski "always_walk" kaldırıldı.
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(18.75, 6.875),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
		## (eski "always_walk" kaldırıldı: yeni sayfalarda gerçek "run" klibi var)
		"projectile_scene": "res://scenes/buyucu_projectile.tscn",
		"projectile_rotation_offset": -2.3999243,
	},
	5: {
		"name": "Felix", ## 2026-11-19: "Kestrel" -> "Felix" (kullanıcı kararı; yalnız görünen ad, id 5 / dosya adları aynı)
		"title_name": "Gölge Şahin", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Assasin Çocuk")
		## DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q skillinin
		## yerini değiştir") - Talon'un "R ile Q'nun yerini değiştir" isteğiyle
		## AYNI desen (bkz. o karakterin DEFS'indeki üstteki not): id NUMARALARI
		## (16=Q/ULTİ, 30=skill3/R) AYNI kaldı, sadece HANGİ fonksiyonun hangi
		## id'ye bağlı olduğu player.gd'de swap edildi (bkz. _activate_skill/
		## _activate_skill3 match blokları, SKILL_TIMING[16]/SKILL3_TIMING[30],
		## use_ulti_tier/hafif tarife istisnası) - Gölge Adımı artık Q'da,
		## Gölge Hücumu artık R'de. Eski yorum (aşağıda referans için
		## bırakıldı): eski ULTİ (Görünmezlik, id 5) TEMEL/E slotuna taşınmıştı
		## (bkz. skill2 aşağıda, SKILL2_TIMING[5], _activate_skill2()), yeni
		## bir ULTİ (Gölge Hücumu, id 16) onun yerini almıştı (bkz. player.gd
		## _skill_assasin_dash/SKILL_TIMING[16]) - o değişiklik E'yi
		## ETKİLEMEDİ, hâlâ geçerli.
		## Kullanıcı isteği (2026-09-30): "assasin çocuğun E yeteneği artık Q, Q yeteneği de artık E olsun" - Şovalye/Shaman
		## değişimleriyle AYNI desen: id'ler yuvalar arasında taşındı (5 = Şahin Hamlesi artık Q, 30 = Gölge Adımı artık E).
		## player.gd: hamle Q tuşunda yük dalıyla (_physics_process "skill" dalı, _try_assasin_dash2), Gölge Adımı standart
		## skill2 makinesinde (SKILL2_TIMING[30], _activate_skill2 / _end_skill2_effects); evrim listeleri de yuvalarıyla
		## birlikte taşındı (skill_evolutions.gd DEFS[5]).
		## DÜZELTME (kullanıcı isteği: yeni temel yetenek) - Görünmezlik'in
		## yerine 8 yönlü, 3 yüklü bir hamle geldi (bkz. player.gd
		## ASSASIN_DASH2_*/_try_assasin_dash2 üstündeki not).
		## ===== DASH YETENEKLERİ E'DE (2026-11-12, KALICI - bkz. Talon notu): Assasin E = Şahin Hamlesi (id 5, yük tabanlı hamle), Q = Gölge Adımı (id 30).
		## Evrimler: assasin_e* = Şahin Hamlesi, assasin_q* = Gölge Adımı. Aşağıdaki eski notlardaki "Q/E" harfleri 2026-11-12 öncesini anlatır.
		"skill": 30,
		"skill_name": "Gölge Adımı",
		## 2026-09-30 (yetenek evrimleri): "artık 3 yük yerine 2 yüke sahip çünkü geliştirmelere eklenecek" (evrim "Üçüncü Hamle").
		## Aynı gün: "dash yeteneğinin bekleme süresini de 10 saniyeye düşür" - yük başına 12 -> 10 sn; 2026-10-08: 10 -> 8 sn (ASSASIN_DASH2_RECHARGE_TIME).
		"skill_desc": "YETENEK: 2 saniye odaklanıp yavaşça kaybolur, sonra 16 saniye boyunca görünmez olur ve yaratıkların içinden geçebilir. Görünmezken mana kalkanı saniyede %1 azalır ve yenilenmez. (60sn bekleme)",
		"skill_short_desc": "YETENEK: 2sn odaklanıp kaybolur; 16sn görünmez olur, yaratıkların içinden geçer; kalkan saniyede %1 erir.",
		"skill_icon": "res://assets/skills/assasin_golge_adimi_icon.png",
		"skill2": 5,
		"skill2_name": "Şahin Hamlesi",
		## Kullanıcı isteği (2026-09-30, yetenek evrimleri): "görünmezlik artık saldırı gücünü arttırmıyor çünkü geliştirmelere
		## eklenecek" - eski "+%30 saldırı gücü" temelden çıktı (evrim "Pusu": +%25, bkz. skill_evolutions.gd DEFS[5]).
		"skill2_desc": "TEMEL: Yürüdüğü yöne (8 yön) hızla hamle yapıp içinden geçtiği düşmanlara tüm silahlarının toplam hasarının %150'si kadar hasar verir. 2 yükü vardır, her yük ayrı ayrı 8sn'de yenilenir.",
		"skill2_short_desc": "TEMEL: Yürüdüğün yöne atılıp geçtiğin düşmanlara silahlarının toplam hasarının %150'sini vurur (2 yük).",
		## DÜZELTME (kullanıcı isteği: gerçek sanat eseri ikonlar) - eskiden
		## E ile AYNI geçici "assasin_gorunmezlik_icon.png" dosyasını
		## paylaşıyordu, artık kendi özel ikonu var.
		"skill2_icon": "res://assets/skills/assasin_sahin_hamlesi_icon.png",
		## Kullanıcı isteği: Assasin Çocuk'un eski ULTİ'si (Gölge Hücumu) -
		## yakındaki yaratıklara sırayla hızla çarpar (bkz. player.gd
		## _skill_assasin_dash, skill id 16) - artık 3. yetenek/R'de.
		"skill3": 16,
		"skill3_name": "Gölge Hücumu",
		## 2026-09-30 (yetenek evrimleri): "R artık saldırı hızına göre artmıyor çünkü geliştirmelere eklenecek" - tempo sabit
		## (saniyede ~4,5 çarpış, eski kartsız tempoyla aynı); saldırı hızına bağlanması evrim "Hızlanan Hücum".
		## Kullanıcı isteği (2026-10-16): bekleme 90 -> 10 sn, sadece KENDİ görüş alanındaki yaratıklar, en fazla 20 çarpış.
		## Kullanıcı isteği (2026-11-06): bekleme 18 sn, en fazla 15 çarpış, hasar %300 -> %450.
		"skill3_desc": "ULTİ: Görüş alanındaki yaratıklara sırayla hızla çarpar, en fazla 15 kez; her çarpış saldırı gücünün %450'si kadar hasar verir (saniyede yaklaşık 4,5 çarpış). Vurulmamış yaratık kalmazsa (tek yaratık olsa bile) aynı yaratıklara tekrar saldırır. Bitince kullandığı konuma geri döner. (18sn bekleme)",
		"skill3_short_desc": "ULTİ: Görüşteki yaratıklara 15 kez hızla çarpar (her biri saldırı gücünün %450'si), sonra yerine döner.",
		"skill3_icon": "res://assets/skills/assasin_golge_hucumu_icon.png", ## madde 421: anahtar eksikti (seçim ekranında boş kare, HUD'da yedek şekil)
		"passive": "Bıçak Uzmanlığı: her yetenek kullanımından sonraki 3 saniye boyunca +%30 kritik şansı ve +%15 hareket hızı kazanır, birimlerin içinden geçebilir.", ## madde 770 rework (2026-11-16): eski "garantili kritik" kalktı
		"passive_short_desc": "Bıçak Uzmanlığı: Yetenekten sonra 3 sn +%30 kritik, +%15 hız; birimlerin içinden geçer.",
		"passive_icon": "res://assets/skills/assasin_passive_icon.png",
		"frames": "res://assets/characters/assasin_frames.tres",
		"portrait": "res://assets/characters/assasin_portrait.png",
		## Kullanıcı isteği (2026-09-23, new characters.zip #2) - bkz. Matthew DEFS'indeki
		## AYNI notun üstündeki gerekçe (ölçüm: OLCU idle_down govde 16x38, ayak satiri 40).
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(17.5, 6.25),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
	},
	7: {
		"name": "Aldric",
		"title_name": "Sarsılmaz", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Şovalye Adam")
		## Kullanıcı isteği (2026-09-25): "şovalye adamın Q su R olacak. E si yeni Q olacak R si de E olacak" - Matthew'in
		## Q/R değişimiyle AYNI desen: id'ler yuvalar arasında taşındı (player.gd _activate_skill/_activate_skill2/
		## _activate_skill3 + SKILL*_TIMING eşleşen "2026-09-25 slot değişimi" notları). Eski E (Kalkan Yenileme, skill2
		## id 10 - Melek/Oakley ile paylaşılan id) Q'ya Şovalye'ye özel yeni id 45 ile geldi; Koruma Bariyeri (29) E'ye,
		## Koruma Baloncuğu (11) R'ye geçti. Açılış seviyeleri yuvaya bağlı (Q 1, E 5, R 10).
		"skill": 45,
		"skill_name": "Kışkırtma",
		## 2026-09-28 yetenek evrimleri: kışkırtma temel yetenekten çıktı ("Meydan Okuma" evrimi).
		"skill_desc": "YETENEK: 6 saniye boyunca her saniye EKSİK mana kalkanının %5'i + MAKSİMUM mana kalkanının %5'i kadar mana kalkanı yeniler. (22,5sn bekleme)",
		"skill_short_desc": "YETENEK: 6sn boyunca her saniye mana kalkanının %5'i + eksik kalkanının %5'i kadar yenilenir.",
		"skill_icon": "res://assets/skills/sovalye_kiskirtma_icon.png",
		"skill2": 29,
		"skill2_name": "Koruma Bariyeri",
		"skill2_desc": "TEMEL: Yakındaki dostların etrafında 15sn boyunca dönen bir bariyer oluşturur, aldıkları hasarın %30'unu kendine yansıtır (kendi mana kalkanından geçer). Aktifken kendin %30 daha az hasar alırsın. Dost çok uzaklaşırsa bariyeri kaybolur. Canı %25'in altındayken yansıtmaz. (54sn bekleme)",
		"skill2_short_desc": "TEMEL: 15sn yakındaki dostların aldığı hasarın %30'unu kendi üstüne alır; aktifken sen %30 az hasar alırsın.",
		## Kullanıcı isteği (2026-09-25): ikonu yoktu - tools/gen_sovalye_icons.py.
		"skill2_icon": "res://assets/skills/sovalye_koruma_bariyeri_icon.png",
		## Kullanıcı bildirimi: "bazı karakterlerin pasifi oyun içindeyken
		## görünmüyor" - kök neden Şovalye Adam'ın hiç pasifi olmamasıydı. 2026-10-12 REWORK (kullanıcı isteği): eski "Dikenli Zırh"
		## (hasarın %10'unu yansıt) kalktı; yerine canı %40'un altındayken aldığı hasar %20 azalır (bkz. player.gd
		## low_hp_damage_reduction / _low_hp_passive_active / take_damage). "passive_vector_id" (skill_icon.gd _icon_thorns) sadece yedek -
		## 2026-09-25'ten beri gerçek piksel ikonu var (tools/gen_sovalye_icons.py).
		"passive": "Dirençli Duruş: Canı %40'un altına düştüğünde aldığı hasar %20 azalır.",
		"passive_icon": "res://assets/skills/sovalye_passive_icon.png",
		"passive_vector_id": 16,
		"low_hp_damage_reduction": 0.20,
		"low_hp_threshold": 0.40,
		"skill3": 11,
		"skill3_name": "Koruma Baloncuğu",
		"skill3_desc": "ULTİ: Mana kalkanı bitene kadar içine düşman/mermi girmeyen koruma alanı açar (%30 menzil, mana kalkanı hasarı %92 azalır). Hareket edemez. (108sn bekleme)",
		"skill3_short_desc": "ULTİ: Mana kalkanı bitene dek düşman ve merminin giremediği bir koruma alanı açar; bu sırada hareket edemez.",
		"skill3_icon": "res://assets/skills/sovalye_ulti_koruma_baloncugu_icon.png",
		"frames": "res://assets/characters/sovalye_frames.tres",
		"portrait": "res://assets/characters/sovalye_portrait.png",
		## Kullanıcı isteği (2026-09-23, new characters.zip #2) - bkz. Matthew DEFS'indeki
		## AYNI notun üstündeki gerekçe (ölçüm: OLCU idle_down govde 16x33, ayak satiri 40).
		## Kullanıcı isteği (2026-10-20): "şovalye adamın boyutunu %10 arttır" - scale x1.1 (2.2368375 -> 2.46052125); Matthew'in %10
		## büyütmesindeki gerekçeyle gölge (ground_shadow/ground_shadow_y, ekran pikseli) de AYNI x1.1 ile büyüdü (ayak çizgisi 1.1 kat aşağı iner).
		"scale": Vector2(2.46052125, 2.46052125),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(19.25, 6.875),
		"ground_shadow_y": 35.75,
		"run_speed_ratio": 1.15,
	},
	8: {
		"name": "Elara",
		## DÜZELTME (kullanıcı isteği: "Elaranın R ile Q yeteneğinin yerini
		## değiştir") - Talon'un AYNI isteğiyle (bkz. characters.gd DEFS[1]
		## üstündeki "R ile Q'nun yerini değiştir" notu) BİREBİR aynı desen:
		## id NUMARALARI (12=Çift Tetik, 31=Kalkan Sıçraması) ve "skill"/
		## "skill3" alanlarının HANGİ id'yi taşıdığı DEĞİŞMEDİ - SADECE
		## player.gd'de hangi fonksiyonun/bekleme süresinin/bedelin hangi
		## id'ye bağlı olduğu swap edildi (bkz. _activate_skill/
		## _activate_skill3 match blokları, SKILL_TIMING[12]/SKILL3_TIMING[31]
		## üstündeki eşleşen notlar) - Kalkan Sıçraması artık Q'da (hafif/
		## sık), Çift Tetik artık R'de (ağır/gerçek ulti). Buradaki metin
		## alanları da buna göre yer değiştirdi.
		## SONRAKİ DÜZELTME (kullanıcı isteği 2026-09-22): "Elaranın Q yeteneği artık dash atmak yerine
		## azalarak kaybolacak şekilde 3sn boyunca %60 hareket hızı, %50 sıvışma ve birimlerin içinden
		## geçebilme kazandırır (sıvışma sınırını aşabilir), 10sn bekleme" - Kalkan Sıçraması (dash) TAMAMEN
		## kaldırıldı, id 12 AYNI kaldı (bkz. player.gd _skill_elara_evasion).
		## ===== DASH YETENEKLERİ E'DE (2026-11-12, KALICI - bkz. Talon notu): Elara E = Sıvışma (id 12), Q = Gerçek Hasar (id 11). Evrimler:
		## elara_e* = Sıvışma, elara_q* = Gerçek Hasar. Aşağıdaki eski notlardaki "Q/E" harfleri 2026-11-12 öncesini anlatır.
		"skill": 11,
		"skill_name": "Gerçek Hasar",
		## 2026-09-25: hız %100 (azalan) -> %50 SABİT; sıvışma hâlâ azalarak (bkz. player.gd ELARA_EVASION_SPEED_PERCENT).
		## 2026-09-28 yetenek evrimleri: sıvışma "Rüzgar Adımı" evrimine geçti, hız %50 -> %30.
		"skill_desc": "YETENEK: 6 saniye boyunca saldırı hızın, normal saldırı hızının %30'u kadar artar. Basınca şarjörler anında dolar ve silahlar hemen ateşler. (20sn bekleme)",
		## Kullanıcı isteği (2026-09-24): Elara + Korsan'ın TÜM yetenek ikonları 48x48 piksel sanat olarak yeniden
		## çizildi (tools/gen_elara_korsan_icons.py) - Q'nun (Sıvışma) daha önce hiç ikonu yoktu (vektör yedeğine
		## düşüyordu), artık kanatlı çizme ikonu var.
		"skill_icon": "res://assets/skills/elara_gercek_hasar_icon.png",
		"skill2": 12,
		"skill2_name": "Sıvışma",
		## 2026-09-25: 6 saldırı -> 6 saniye, +%50 hasar kaldırıldı, saldırı hızı TOPLAMIN %30'u, bekleme 35 -> 25 sn.
		## 2026-09-28 yetenek evrimleri: gerçek hasar kaldırıldı ("Delici Oklar" evrimi ek %15 gerçek hasar), saldırı hızı artık
		## TOPLAM değil normal (taban) saldırı hızının %30'u ("Tam Odak" evrimi toplama çevirir) - bkz. weapon.gd _effective_fire_wait.
		"skill2_desc": "TEMEL: 3 saniye boyunca %30 hareket hızı kazandırır ve yaratıkların içinden geçebilmeni sağlar. Kalkan harcamaz. (10sn bekleme)",
		"skill2_short_desc": "TEMEL: 3sn %30 hızlanır ve yaratıkların içinden geçer.",
		"skill2_icon": "res://assets/skills/elara_sivisma_icon.png",
		"skill3": 31,
		"skill3_name": "Çift Tetik",
		"skill3_desc": "ULTİ: 15 saniye boyunca saldırılar 2 kez tetiklenir ama %70 hasar verir. Basınca şarjörler anında dolar ve silahlar hemen ateşler. (100sn bekleme)",
		"skill3_icon": "res://assets/skills/elara_cift_tetik_icon.png",
		"passive": "Seviye başına %1 saldırı hızı kazanır. (En fazla %40)",
		"passive_icon": "res://assets/skills/elara_passive_icon.png",
		"frames": "res://assets/characters/elara_frames.tres",
		"portrait": "res://assets/characters/elara_portrait.png",
		## Kullanıcı isteği (2026-09-22, new characters.zip): yeni 48x48 sprite sayfaları (idle/walk/run/eat/hurt/read/shrug/downed/death + kullanılmayan
		## strike/chop/pickup - tools/import_character_sheets.py). Gömülü gölge YOK: piksel elips ayak gölgesi (ground_shadow.gd).
		## Kullanıcı isteği (boyut): "%25 büyüt" - ölçek 1.78947 x 1.25 = 2.2368375 (EntityScale 0.95 ile oyun içi 2.125 px/sanat pikseli).
		## Ayaklar zemin çizgisinde (~32 px) kalsın diye offset.y = -1.8: (41 - 24 - 1.8) x 2.125 = 32.3 px.
		## Gölge yarıçapı da orantılı büyütüldü (x1.25); ground_shadow_y aynı kaldı (ayak çizgisi değişmedi).
		## "run" klibi hareket hızı bonusu %15'i aşınca oynar (talimat) - eski "always_walk" kaldırıldı.
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(17.5, 6.25),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
	},
	9: {
		"name": "Flint",
		"title_name": "Kara Fitil", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Korsan")
		## Kullanıcı isteği (beni oku.txt): Temel yetenek saatli bomba bırakır
		## (2 yük, yükü başına 20sn yenilenme - bkz. player.gd
		## _korsan_bomb_charges/KORSAN_BOMB_RECHARGE_TIME), ULTİ bırakılmış TÜM
		## bombaları patlatır (bkz. _skill_korsan_detonate_all/SKILL_TIMING[18]).
		"skill": 18,
		"skill_name": "Patlat",
		## Kullanıcı isteği (2026-09-22): "Korsanın Q'sunun bekleme süresini kaldır ve mana bedelini de
		## kaldır" - bkz. player.gd SKILL_TIMING[18] (cooldown 0.0) ve _activate_skill()'teki kalkan
		## bedeli muafiyet listesi (char_id != 18 eklendi).
		"skill_desc": "YETENEK: Görüş alanındaki (turuncu kesik çizgili sınır) tüm saatli bombaları patlatır. (Bekleme yok, mana kalkanı harcamaz)",
		"skill_short_desc": "YETENEK: Görüş alanındaki tüm saatli bombaları patlatır.",
		"skill_icon": "res://assets/skills/korsan_patlat_icon.png",
		"skill2": 17,
		"skill2_name": "Saatli Bomba",
		## 2026-09-28: metin koddaki güncel değerlere (10 sn yenilenme, %100 - bkz. player.gd KORSAN_*) çekildi + yeni kural "yerde en
		## fazla 6 bomba" (kullanıcı; "Barut Deposu" evrimi kaldırır).
		"skill2_desc": "TEMEL: Bulunduğu konuma saatli bomba bırakır (3 yük, yük başına 7sn yenilenir, yerde aynı anda en fazla 6 bomba olabilir). Patladığında 32 + saldırı gücünün %100'ü kadar hasar verir.",
		"skill2_short_desc": "TEMEL: Yere saatli bomba bırakır (3 yük); patlayınca 32 + saldırı gücünün %100'ü kadar hasar verir.",
		"skill2_icon": "res://assets/skills/korsan_saatli_bomba_icon.png",
		## Kullanıcı isteği (2026-09-26): "korsanın e yeteneği de 1 levelde açık olsun 5 level yerine" - Büyücü Kız'daki
		## AYNI istisna (bkz. skill_unlock_level). Q (Patlat) bombasız işe yaramadığı için E baştan açık.
		"skill2_unlock_level": 1,
		## Kullanıcı isteği: Korsan'ın yeni 3. yeteneği (Bombardıman, skill3 id
		## 34, R tuşu) - "etrafındaki büyük bir alana 8 saniye boyunca
		## bombardımana alır, her saniye %150 saldırı gücü kadar hasar verir."
		## Standart skill3_state (SKILL3_TIMING[34]) makinesini kullanır, gerçek
		## tikler player.gd _process_korsan_bombardment'ta.
		"skill3": 34,
		"skill3_name": "Bombardıman",
		## 2026-09-28 yetenek evrimleri: alan artık kullanıldığı yerde SABİT ve %30 küçük ("Seyyar Bombardıman" finali tekrar takip ettirir).
		"skill3_desc": "ULTİ: Bulunduğu noktadaki geniş bir alanı 8 saniye boyunca bombardımana tutar (alan yerinde kalır), her saniye saldırı gücünün %110'u kadar hasar verir. (90sn bekleme)",
		"skill3_short_desc": "ULTİ: Bulunduğu yeri 8sn bombardımana tutar, saniyede saldırı gücünün %110'u kadar hasar.",
		## DÜZELTME (kullanıcı bildirimi 2026-09-22: "Korsanın ultisinin skill ikonu yok") - skill3_icon hiç
		## eklenmemişti, HUD'da R slotu boş/placeholder kalıyordu (bkz. hud.gd "def.has(\"skill3_icon\")" kontrolü).
		## Kullanıcı isteği (2026-09-24): Korsan'ın 4 ikonu (Q/E/R/pasif) 48x48 piksel sanat kare ikon olarak yeniden
		## çizildi - bkz. tools/gen_elara_korsan_icons.py (eski halka-rozet üreticisi gen_korsan_bombardment_icon.py silindi).
		"skill3_icon": "res://assets/skills/korsan_bombardiman_icon.png",
		## 2026-10-12: pasif "Altın Avcısı" oldu (player.gd _korsan_gold_on_kill / _refresh_korsan_gold_ap); Papağan kodu duruyor, başka yere eklenecek.
		## (Eski, 2026-09-26: öldürmede %10+ şansla 1 altın -> Papağan, bkz. scripts/korsan_parrot.gd,
		## ikon/sprite tools/gen_korsan_parrot.py).
		"passive": "Altın Avcısı: Her öldürmede 1 altın kazanırsın. Cüzdanındaki her 30 altın için +1 saldırı gücü kazanırsın (güncel altınına göre hesaplanır, altın harcayınca düşer).",
		"passive_short_desc": "Altın Avcısı: Her öldürme 1 altın verir; cüzdanındaki her 30 altın +1 saldırı gücü demektir.",
		"passive_icon": "res://assets/skills/korsan_papagan_icon.png",
		"frames": "res://assets/characters/korsan_frames.tres",
		"portrait": "res://assets/characters/korsan_portrait.png",
		## Kullanıcı isteği (2026-09-22, new characters.zip): yeni 48x48 sprite sayfaları (idle/walk/run/eat/hurt/read/shrug/downed/death + kullanılmayan
		## strike/chop/pickup - tools/import_character_sheets.py). Gömülü gölge YOK: piksel elips ayak gölgesi (ground_shadow.gd).
		## Kullanıcı isteği (boyut): "%25 büyüt" - ölçek 1.78947 x 1.25 = 2.2368375 (EntityScale 0.95 ile oyun içi 2.125 px/sanat pikseli).
		## Ayaklar zemin çizgisinde (~32 px) kalsın diye offset.y = -1.8: (41 - 24 - 1.8) x 2.125 = 32.3 px.
		## Gölge yarıçapı da orantılı büyütüldü (x1.25); ground_shadow_y aynı kaldı (ayak çizgisi değişmedi).
		## "run" klibi hareket hızı bonusu %15'i aşınca oynar (talimat) - eski "always_walk" kaldırıldı.
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(21.25, 6.875),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
		## Yeni karakterlerin atlas'ında (beni oku.txt - sadece Idle/Hurt/
		## Spellcast/Walk) "run" animasyonu YOK - Büyücü Kız'da
		## olduğu gibi always_walk=true olmazsa, hız bir eşiği (bkz. player.gd
		## RUN_ANIM_SPEED_RATIO) aşınca _update_animation() var olmayan
		## "run_*" animasyonunu oynatmaya çalışır, AnimatedSprite2D'nin
		## gösterecek texture'ı kalmaz ve karakter TAMAMEN GÖRÜNMEZ olur
		## (hareket/saldırı/can vs. hepsi normal çalışmaya devam eder, sadece
		## sprite kaybolur) - kullanıcı bildirimi "son 3 karakter oyunun
		## içinde görünmüyor" bunun sonucuydu.
		## (eski "always_walk" kaldırıldı: yeni sayfalarda gerçek "run" klibi var)
	},
	10: {
		"name": "Seraphine",
		"title_name": "Işık Kanadı", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Melek")
		## Kullanıcı isteği (beni oku.txt): "Oakley adlı karakterin bütün
		## yetenekleri ve pasifi Melek'e olduğu gibi geçecek" - bu yüzden
		## skill/skill2 id'leri BİREBİR Oakley'ninkiyle (char 2) aynı bırakıldı,
		## metinler de birebir kopyalandı. DÜZELTME (kullanıcı isteği: "Oakley
		## ve Melek aynı karakter değil, sadece aynı yetenekleri
		## kullanıyorlardı - Melek'e sakın dokunma, Oakley değişecek sadece") -
		## Oakley'nin YENİ kiti (Çiçek/Sarmaşıklar/yeni pasif) BİLEREK BURAYA
		## KOPYALANMADI, Melek eski Can Basma/Kalkan Yenileme kitini AYNEN
		## koruyor. player.gd tarafında Oakley'e özel "GameManager.
		## selected_char_id == 2" kontrolleri SADECE Oakley'i kapsıyor, 10
		## (Melek) artık dahil DEĞİL - bkz. _skill2_timing_for/_skill_kalkan_
		## yenileme/_process_oakley_passive.
		"skill": 1,
		"skill_name": "Can Basma",
		## DÜZELTME (kullanıcı isteği: "Melek'in can verme yeteneğinin (Q)
		## saldırı gücü oranını %30'a düşür") - bkz. player.gd
		## MELEK_Q_TICK_ATTACK_RATIO (Oakley'nin kendi %60'ı DEĞİŞMEDİ).
		"skill_desc": "YETENEK: Anında %15 can yeniler, sonraki 6sn boyunca saniyede %1 can + saldırı gücünün %30'u kadar can yeniler (kendine+müttefiğe). (26sn bekleme)",
		"skill_short_desc": "YETENEK: Kendine ve dostlara anında %15 can verir, ardından 6sn can yeniler.",
		## DÜZELTME (kullanıcı isteği: gerçek sanat eseri ikonlar) - eskiden
		## Oakley ile AYNI geçici "oyku_ulti_can_basma_icon.png" dosyasını
		## paylaşıyordu, artık kendi özel ikonu var.
		"skill_icon": "res://assets/skills/melek_can_basma_icon.png",
		"skill2": 10,
		"skill2_name": "Kalkan Yenileme",
		## DÜZELTME (kullanıcı isteği: "Melekin kalkan yeteneğinin saldırı gücü
		## oranını %40'a düşür") - bkz. player.gd MELEK_E_TICK_ATTACK_RATIO
		## (Oakley'nin kendi %60'ı DEĞİŞMEDİ).
		"skill2_desc": "TEMEL: 6 saniye boyunca saniyede %1 mana kalkanı + saldırı gücünün %40'ı kadar mana kalkanı yeniler (kendine+müttefiğe). (17.25sn bekleme)",
		"skill2_short_desc": "TEMEL: 6sn boyunca kendine ve dostlara mana kalkanı yeniler.",
		## DÜZELTME (kullanıcı isteği: gerçek sanat eseri ikonlar) - eskiden
		## Oakley'nin E/R'siyle AYNI geçici "oyku_kalkan_yenileme_icon.png"
		## dosyasını paylaşıyordu, artık kendi özel ikonu var.
		"skill2_icon": "res://assets/skills/melek_kalkan_yenileme_icon.png",
		## Kullanıcı isteği: Melek'in yeni 3. yeteneği (skill3, R tuşu) -
		## yakındaki tüm yaratıkları korkutup kaçırır (bkz. player.gd _skill_melek_fear, skill id 32).
		"skill3": 32,
		"skill3_name": "Kutsal Korku",
		## 2026-10-11 REWORK (kullanıcı isteği): 2 sn kanatlı havalanma (hareket edemez) + 5 sn itme/korku, bosslara itme + %80
		## yavaşlatma, kendine ve yakındaki dostlara anında %100 saldırı gücü kadar can + kalkan, 120 sn (bkz. player.gd _skill_melek_fear).
		"skill3_desc": "ULTİ: 2 saniyeliğine kanatlanıp havalanır (bu sırada hareket edemez) ve parlayarak etrafındaki tüm yaratıkları geri itip 5 saniye boyunca korkutur (bossları uzağa iter ve 5 saniye %80 yavaşlatır). Kullandığı an kendisine ve etrafındaki dostlara saldırı gücünün %100'ü kadar can ve mana kalkanı yeniler. (120sn bekleme)",
		"skill3_short_desc": "ULTİ: Havalanıp etrafındaki yaratıkları geri iter ve 5sn korkutur; dostlarına can ve mana kalkanı verir.",
		"skill3_icon": "res://assets/skills/melek_kutsal_korku_icon.png",
		## DÜZELTME (kullanıcı isteği: "Melek'in pasifi %0.5 can yerine saldırı
		## gücünün %5'si olarak güncelle. Yani 100 saldırı gücü varsa 5 can
		## yenileyecek yakınındaki herkes.") - bkz. player.gd _passive_melek/
		## MELEK_PASSIVE_ATTACK_POWER_PERCENT.
		## DÜZELTME (kullanıcı isteği: "Melek'in pasifinin can yenilenmesi
		## saldırı gücü oranını %5'ten %2'ye düşür").
		## 2026-10-14 (kullanıcı isteği): güçlendirme geri alındı (%2), sadece can yerine mana kalkanı yeniliyor; ikon/efekt mavi.
		"passive": "Kendisinin ve yakındaki takım arkadaşlarının mana kalkanını saniyede saldırı gücünün %2'si kadar yeniler.",
		## DÜZELTME (kullanıcı isteği: gerçek sanat eseri ikonlar) - eskiden
		## Oakley ile AYNI geçici "oyku_passive_icon.png" dosyasını
		## paylaşıyordu, artık kendi özel ikonu var.
		"passive_icon": "res://assets/skills/melek_passive_icon.png",
		"frames": "res://assets/characters/melek_frames.tres",
		"portrait": "res://assets/characters/melek_portrait.png",
		## Kullanıcı isteği (2026-09-22, new characters.zip): yeni 48x48 sprite sayfaları (idle/walk/run/eat/hurt/read/shrug/downed/death + kullanılmayan
		## strike/chop/pickup - tools/import_character_sheets.py). Gömülü gölge YOK: piksel elips ayak gölgesi (ground_shadow.gd).
		## Kullanıcı isteği (boyut): "%25 büyüt" - ölçek 1.78947 x 1.25 = 2.2368375 (EntityScale 0.95 ile oyun içi 2.125 px/sanat pikseli).
		## Ayaklar zemin çizgisinde (~32 px) kalsın diye offset.y = -1.8: (41 - 24 - 1.8) x 2.125 = 32.3 px.
		## Gölge yarıçapı da orantılı büyütüldü (x1.25); ground_shadow_y aynı kaldı (ayak çizgisi değişmedi).
		## "run" klibi hareket hızı bonusu %15'i aşınca oynar (talimat) - eski "always_walk" kaldırıldı.
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(20.0, 6.875),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
		## Bkz. Korsan'daki "always_walk" notu - Melek'in atlas'ında da "run"
		## animasyonu yok, aynı görünmezlik hatasını önlemek için gerekli.
		## (eski "always_walk" kaldırıldı: yeni sayfalarda gerçek "run" klibi var)
	},
	11: {
		"name": "Morgana",
		"title_name": "Kemik Kraliçesi", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Necromancer")
		## Kullanıcı isteği (beni oku.txt): Pasif yakında ölen her düşmandan
		## ruh biriktirir (bkz. player.gd on_enemy_killed/_necro_gain_soul).
		## DÜZELTME (kullanıcı isteği: "Necromancer in Q skillini iskelet
		## çıkarma skilli ile değiştir E sini yarasa sürüsü çağırma ile
		## değiştir ve R sini golem çıkarma ile değiştir") - Talon/Assasin'in
		## Q/R takaslarıyla AYNI desen: id NUMARALARI (19=İskelet, 35=Yarasa,
		## 20=Golem) her zaman AYNI yeteneği temsil eder, sadece HANGİ tuşa
		## (skill/skill2/skill3) bağlı oldukları characters.gd'de VE
		## player.gd'de (bkz. _physics_process bypass dalları,
		## _activate_skill/_activate_skill3 match blokları/ön kontrolleri,
		## SKILL_TIMING/SKILL2_TIMING/SKILL3_TIMING, _necro_toggle_bats'teki
		## skill2_state, get_skill2_progress/get_skill3_progress'teki
		## char_id==11 özel dalı) üç yönlü rotasyonla değiştirildi: İskelet
		## Çağır artık Q'da (eskiden E, bekleme süresi yok, sadece ruh +
		## NECRO_SKELETON_COOLDOWN 1sn iç bekleme), Yarasa Sürüsü artık E'de
		## (eskiden R, basılıp kapatılabilen TOGGLE, bkz. player.gd
		## _necro_toggle_bats/_process_necro_bats), Golem Çağır artık R'de
		## (eskiden Q, 100 ruh + 10sn bekleme, standart skill3_state
		## makinesini kullanır). Ruh yoksa hiçbiri tetiklenmez. Ruh bedelleri
		## sonradan kullanıcı isteğiyle (İskelet 3->10, Golem 10->100) tekrar
		## güncellendi - bkz. player.gd NECRO_SKELETON_SOUL_COST/NECRO_GOLEM_
		## SOUL_COST. DÜZELTME (kullanıcı isteği: "necromancerın ultisi
		## hayalet yerine golem çağırsın") - Golem eskiden Hortlak (menzilli,
		## kaçan) çağırıyordu, artık necro'nun statlarının/canının %200'üne
		## sahip, kalkanlı, 6sn'de bir çevresini sersemleten bir Golem
		## çağırıyor (bkz. golem_pet.gd). DÜZELTME (kullanıcı bildirimi:
		## "golemi aşırı hızlı hareket ediyor... saldırı hızı azaltmasını %50
		## den %20 ye düşür") - buradaki yüzde golem_pet.gd'deki GOLEM_ATTACK_
		## SLOWDOWN_PERCENT ile AYNI kalmalı, %50 -> %20 olarak güncellendi.
		## GÜNCEL DİZİLİM (2026-09-24): Q = İskelet Çağır (19), E = Golem Çağır (20), R = Lanetli Kafatası (44);
		## Yarasa Sürüsü (35) ve necro_bat.gd/tscn tamamen silindi - yukarıdaki geçmiş notlar eski dizilimleri anlatır.
		"skill": 19,
		## 2026-11-16 KİT YENİLENDİ (kullanıcı onayı): Q = Kemik Savaşçısı, E = Kemik Okçusu, R = Ölüler Ordusu - id'ler (19/20/44) aynı
		## kaldı, davranış yeni. Sayıların TEK kaynağı scripts/necro_army_math.gd; metinler onlarla AYNI kalmalı.
		"skill_name": "Kemik Savaşçısı",
		"skill_desc": "YETENEK: 10 Ruh tüketerek yanında savaşan bir iskelet savaşçı çağırır: canı saldırı gücünün 6 katı + 60, mana kalkanı saldırı gücünün 2 katı, her vuruşu saldırı gücünün %40'ı (saldırı hızı bonusunun yarısı kadar hızlanır). 30sn yaşar, en fazla 5 savaşçı. Her Q evrimi rütbesini yükseltir: Zırhlı (1. evrim, vuruşların %20'sini kalkanla engeller), Yüzbaşı (3. evrim, önündeki yaydaki herkese vurur, %30 engeller). Ruh yetmezse çağrılamaz. (3sn bekleme)",
		"skill_short_desc": "YETENEK: 10 Ruh harcayıp 30sn savaşan bir iskelet savaşçı çağırır (en fazla 5).",
		"skill_icon": "res://assets/skills/necromancer_iskelet_cagir_icon.png",
		## Kullanıcı isteği (2026-09-24): "iskelet Q golem E kafatası da R olmalı yarasayı ... yok et" - Golem Çağır
		## (id 20) R'den E'ye taşındı (standart skill2 makinesi, E kalkan tarifesi), Yarasa Sürüsü (id 35) tamamen silindi.
		"skill2": 20,
		"skill2_name": "Kemik Okçusu",
		"skill2_desc": "YETENEK: 6 Ruh tüketerek uzaktan ok atan bir iskelet okçu çağırır: canı saldırı gücünün 3 katı + 30, mana kalkanı saldırı gücü kadar, her oku saldırı gücünün %30'u, menzil 280 birim (saldırı hızı bonusunun yarısı kadar hızlanır). 30sn yaşar, en fazla 5 okçu. 2. E evriminde Hayalet Okçu olur: oku ilk düşmanı delip arkasındakine de vurur. Ruh yetmezse çağrılamaz. (0.2sn bekleme)",
		"skill2_short_desc": "YETENEK: 6 Ruh harcayıp 30sn uzaktan ok atan bir iskelet okçu çağırır (en fazla 5).",
		"skill2_icon": "res://assets/skills/necromancer_hortlak_cagir_icon.png",
		## Kullanıcı isteği (2026-09-24): Necromancer'ın ULTİ'si artık Lanetli Kafatası (skill3 id 44, R tuşu) - Golem Çağır'ın
		## (id 20) yerine. Standart skill3_state makinesi (10sn aktif + 60sn bekleme, bkz. player.gd SKILL3_TIMING[44] /
		## _skill_necro_skull, mantık scripts/necro_skull.gd). Ruh tüketmez (istekte ruh bedeli yok, bekleme süresi var).
		"skill3": 44,
		"skill3_name": "Ölüler Ordusu",
		"skill3_desc": "ULTİ: Etrafında 12 iskelet asker yerden çıkar (1 Yüzbaşı, 3 Zırhlı, 8 Er) ve 20 saniye savaşıp dağılır. Her askerin canı saldırı gücünün 4 katı + 40, vuruşu saldırı gücünün %25'i. Ruh harcamaz, savaşçı ve okçu sınırına sayılmaz. (60sn bekleme)",
		"skill3_short_desc": "ULTİ: Etrafında yerden 12 iskelet asker çıkar ve 20sn savaşır. Ruh harcamaz.",
		"skill3_icon": "res://assets/skills/necromancer_lanetli_kafatasi_icon.png",
		"passive": "Etrafta ölen her düşman 1 ruh biriktirir (bosslar 5 ruh). Biriken ruh sayısı pasif ikonunun üstünde görünür.",
		"passive_short_desc": "Ölen her düşman 1 ruh verir (bosslar 5); ruhlar iskelet çağırmaya harcanır.",
		"passive_icon": "res://assets/skills/necromancer_passive_icon.png",
		"frames": "res://assets/characters/necromancer_frames.tres",
		"portrait": "res://assets/characters/necromancer_portrait.png",
		## Kullanıcı isteği (2026-09-23, new characters.zip #2): yeni 48x48 sprite sayfaları -
		## bkz. Matthew DEFS'indeki AYNI notun üstündeki gerekçe (ölçüm: OLCU idle_down
		## govde 30x36, ayak satiri 40). Eski "always_walk" KALDIRILDI: yeni sayfalarda
		## gerçek "run" klibi var, artık %15 hız bonusunda run'a geçebilir.
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(20.0, 6.875),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
	},
	12: {
		"name": "Ulric",
		"title_name": "Taşların Sesi", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Shaman")
		## Kullanıcı isteği: yeni karakter Shaman, 3 BAĞIMSIZ totem yeteneği
		## (hepsi 60sn bekleme, aynı anda aktif olabilir) - bu yüzden ilk kez
		## üçüncü bir aktif slot ("skill3", R tuşu, bkz. player.gd SKILL3_TIMING/
		## game_manager.gd _setup_input_actions) kullanılıyor. Totemler cast
		## edildiği DÜNYA konumunda sabit kalan, ağ üzerinden senkronize
		## objeler (bkz. scripts/totem_base.gd - golem_pet.gd'nin "sabit"
		## versiyonu).
		## Kullanıcı isteği (2026-09-29): "E ve R nin etkileri artık birleştiriliyor ve tek yetenek haline geliyor fakat
		## yavaşlatma etkisi kaldırılıyor. E ve R artık yeni Q yeteneği oluyor. Q yeteneği artık E yeteneği olacak. R
		## yeteneğini sonra yazacağım" - Q = Saldırı Totemi (27, eski E'nin ateşi + eski R'nin alan hasarı, yavaşlatma YOK,
		## bkz. totem_attack.gd), E = Kalkan Totemi (26, eski Q, sayılar aynı), R = 2026-09-30'dan beri Elemental Golem (49,
		## aşağıda). Eski Alan Saldırı Totemi (28) ve totem_area.gd/tscn silindi.
		## Bekleme süreleri player.gd SKILL_TIMING[27] (Q, 2026-10-21'den beri 20sn, yük başına) / SKILL2_TIMING[26] (E, 45sn).
		## 2026-10-21: Q'nun alan hasarı KALDIRILDI (bug - kullanıcı: "onun öyle bir gücü yok"); alan hasarı sadece Kalkan Totemi'nde.
		## Kullanıcı isteği (2026-09-30): "Q yeteneğinin alan hasarı özelliğini E yeteneğine eklemeni istiyorum ve Q yeteneği artık
		## 2 stack birikebilsin" - Kalkan Totemi'nde de alan hasarı (kod totem_base.gd "ALAN HASARI", Q'da da duruyor), Q 2 yüklü
		## (player.gd SHAMAN_ATTACK_TOTEM_MAX_CHARGES, _skill_shaman_attack_totem).
		"skill": 27,
		"skill_name": "Saldırı Totemi",
		"skill_desc": "YETENEK: Bulunduğun konuma bir totem diker. Totem 30sn boyunca düzenli olarak en yakın düşmana ateş eder (saldırı gücü ve saldırı hızı senin statlarının %100'ü kadardır). 2 yük birikebilir, her yük ayrı ayrı yenilenir. (yük başına 20sn bekleme)",
		"skill_short_desc": "YETENEK: 30sn en yakın düşmana ateş eden bir saldırı totemi diker (2 yük).",
		"skill_icon": "res://assets/skills/shaman_saldiri_totemi_icon.png",
		"skill2": 26,
		"skill2_name": "Kalkan Totemi",
		"skill2_desc": "TEMEL (mana kalkanı harcamaz): Bulunduğun konuma bir totem diker. Totem 30sn boyunca her saniye etrafındaki müttefiklere (ve sana) kendi mana kalkanının %0.5'i + saldırı gücünün %7'si kadar mana kalkanı yeniler ve etrafına bir alan açar - alanda duran düşmanlar her saniye saldırı gücünün %20'si kadar hasar alır. (45sn bekleme)",
		"skill2_short_desc": "TEMEL: 30sn dostlara mana kalkanı yenileyen, alanındaki düşmanlara hasar veren bir totem diker.",
		"skill2_icon": "res://assets/skills/shaman_kalkan_totemi_icon.png",
		## Kullanıcı isteği (2026-09-30): yeni R - Elemental Golem (id 49). Sayılar/klip adları scripts/shaman_golem_math.gd'de
		## (tek kaynak), mantık player.gd dosya sonundaki "SHAMAN: ELEMENTAL GOLEM" bloğunda. Form boyunca Q ve E aşağıdaki
		## "golem_skill*" hâllerine dönüşür (HUD ikonu/adı/açıklaması/bekleme süresi değişir - bkz. player.gd
		## get_hud_skill_override); form bitince totemler geri gelir. Bekleme süresi (90 sn) kullanıcı vermediği için seçildi.
		"skill3": 49,
		"skill3_name": "Elemental Golem",
		"skill3_desc": "ULTİ: 20sn boyunca dev bir elemental goleme dönüşür. Yakınında yaratık varsa saldırı hızına bağlı olarak düzenli aralıklarla yere alan hasarı veren darbeler indirir (yakın mesafe, her darbe saldırı gücünün %120'si kadar hasar verir, kritik vurabilir). Form boyunca aldığın hasar %40 azalır, yeteneklerin mana kalkanı harcamaz, silahlar gövdeye çekilir ve Q ile E değişir: Q - Sarsıcı Darbe, E - Golem Sıçrayışı. (90sn bekleme)",
		"skill3_short_desc": "ULTİ: 20sn dev bir golem olursun: yakındakilere darbe indirir, %40 az hasar alırsın; Q ve E değişir.",
		"skill3_icon": "res://assets/skills/shaman_elemental_golem_icon.png",
		"golem_skill_name": "Sarsıcı Darbe",
		"golem_skill_desc": "GOLEM FORMU (mana kalkanı harcamaz): Yere sert bir darbe indirerek etraftaki yaratıkları 1 saniye sersemletir ve saldırı gücünün %250'si kadar hasar verir (bosslar sersemlemez). (3sn bekleme)",
		"golem_skill_short_desc": "GOLEM FORMU: Yere vurup etraftakileri 1sn sersemletir, saldırı gücünün %250'si kadar hasar verir.",
		"golem_skill_icon": "res://assets/skills/shaman_sarsici_darbe_icon.png",
		"golem_skill2_name": "Golem Sıçrayışı",
		"golem_skill2_desc": "GOLEM FORMU (mana kalkanı harcamaz): Zıplayıp ileri doğru atlar; düştüğü yerdeki yaratıkları birbirine çeker ve saldırı gücünün %150'si kadar hasar verir. (8sn bekleme)",
		"golem_skill2_short_desc": "GOLEM FORMU: İleri sıçrar; düştüğü yerdeki yaratıkları toplayıp saldırı gücünün %150'si kadar hasar verir.",
		"golem_skill2_icon": "res://assets/skills/shaman_golem_sicrayisi_icon.png",
		"passive": "Totem Auraları: totemlerine yakın müttefiklerin düşmanlara verdiği hasar, düşmana 3sn boyunca her saniye o müttefiğin saldırı gücünün %10'u kadar yakma hasarı bırakır.",
		"passive_short_desc": "Totem Auraları: Totemlerinin yakınındaki dostların vuruşları düşmanı 3sn yakar.",
		"passive_icon": "res://assets/skills/shaman_passive_icon.png",
		"frames": "res://assets/characters/shaman_frames.tres",
		"portrait": "res://assets/characters/shaman_portrait.png",
		## Kullanıcı isteği (2026-09-23, new characters.zip #2): eski LPC generator sayfaları
		## (walk/idle/hurt/spellcast, tools/gen_shaman_assets.py) yerini yeni 48x48 sprite
		## sayfalarına bıraktı - bkz. Matthew DEFS'indeki AYNI notun üstündeki gerekçe
		## (ölçüm: OLCU idle_down govde 24x37, ayak satiri 40). Eski "always_walk" KALDIRILDI:
		## yeni sayfalarda gerçek "run" klibi var, artık %15 hız bonusunda run'a geçebilir.
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(18.0, 6.875),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
	},
	13: {
		"name": "Damian", ## 2026-11-19: "Nox" -> "Damian" (kullanıcı kararı; yalnız görünen ad, id 13 / dosya adları aynı)
		"title_name": "Gece Yavrusu", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Vampir Çocuk")
		## Kullanıcı isteği: yeni karakter Vampir Çocuk - yetenekleri kalkan YERİNE CAN harcar
		## (2026-10-01: Q diğer karakterler gibi KALKAN harcıyordu, 2026-10-06'dan beri Q hiçbir bedel ödemez; E maksimum canın %4'ü,
		## R bedelsiz (madde 858), bkz. player.gd VAMPIR_*). Skill id'leri: Q=40 (Kan Emme, SKILL_TIMING[40]), E=41 (Yarasa
		## Formu, SKILL2_TIMING[41]), R=42 (Kan Yarasaları, SKILL3_TIMING[42], 20 sn aktif
		## + 90 sn bekleme, elle kapatılamaz - madde 857).
		## Görsel: assets/characters/vampir/ (tools/gen_vampir_assets.py + gen_vampir_frames.py).
		"skill": 40,
		"skill_name": "Kan Emme",
		"skill_desc": "YETENEK: Yakınındaki en yakın 4 düşmanın kanını emip kendine çeker, her birine saldırı gücünün %130'u kadar hasar verir. Her kullanımda maksimum canın kalıcı olarak 1 artar. (6sn bekleme)",
		"skill_short_desc": "YETENEK: En yakın 4 düşmanın kanını emer, her birine saldırı gücünün %130'u kadar hasar verir. Her kullanım kalıcı +1 maksimum can verir.",
		"skill_icon": "res://assets/skills/vampir_kan_emme_icon.png",
		"skill2": 41,
		"skill2_name": "Yarasa Formu",
		"skill2_desc": "TEMEL (maksimum canının %4'ünü harcar): 5sn boyunca büyük bir yarasaya dönüşür - %30 hareket hızı kazanır, yaratıkların içinden geçebilir ve temas ettiği her yaratığa saldırı gücünün %80'i kadar hasar verir. Bu esnada silahlarını kullanamaz: silahlar karakterin içine çekilip kaybolur, form bitince geri çıkar. E'ye tekrar basarak süre dolmadan normal forma dönebilirsin (bekleme o an başlar). (22sn bekleme)",
		"skill2_short_desc": "TEMEL (%4 can harcar): 5sn yarasa olur: hızlanır, yaratıkların içinden geçer ve değdiğine hasar verir.",
		"skill2_icon": "res://assets/skills/vampir_yarasa_formu_icon.png",
		"skill3": 42,
		"skill3_name": "Kan Yarasaları",
		"skill3_desc": "ULTİ: 20sn boyunca aktif kalır, elle kapatılamaz. Yakınındaki yaratıklara 3 küçük yarasa gönderir; yarasalar vurup saldırı gücünün %60'ı kadar hasar verir ve sana geri döner (hızları saldırı hızınla artar). Yarasalar her döndüğünde saldırı gücünün %4'ü kadar can yenilenir. (90sn bekleme)",
		"skill3_short_desc": "ULTİ: 20sn boyunca 3 yarasa yaratıklara saldırır, dönüşte seni iyileştirir.",
		"skill3_icon": "res://assets/skills/vampir_kan_yarasalari_icon.png",
		"passive": "Kan Emme: %1 can emme kazanır (verdiği hasarın %1'i kadar can yenilenir) ve her 1 saldırı gücü için 1 maksimum can kazanır.",
		"passive_short_desc": "Kan Emme: %1 can emme kazanır; her 1 saldırı gücü 1 maksimum can verir.",
		"passive_icon": "res://assets/skills/vampir_passive_icon.png",
		"frames": "res://assets/characters/vampir_frames.tres",
		"portrait": "res://assets/characters/vampir_portrait.png",
		## Yeni karakter tasarımı (kullanıcı sprite sayfaları): 48x48 kareler (eski LPC seti 64x64'tü) ve
		## "run" DAHİL tüm klipler var - bu yüzden artık "always_walk" YOK, hız bonusu eşiği aşınca gerçek
		## koşma klibi oynar (bkz. run_speed_ratio). DEFAULT_ANIM_OFFSET (0,-5) 64 px'lik karelere göre
		## ayarlıydı; 48 px'lik karede ayaklar 41. satırda olduğu için karakter aynı zemin çizgisine
		## (ayaklar orijinin ~33 px altında) otursun diye offset.y = 10 (41 - 24 + 10 = 27 texel x 1.212 ~ 33 px).
		## Kullanıcı isteği (2026-09-22): "Vampirin boyutunu %30 büyüt ve altına gölge ekle", sonra "%10 daha", sonra "%15 daha" - ölçek varsayılanın
		## (1.27575) x 1.3 x 1.1 x 1.15 = x1.6445 = 2.09797 (oyun içi 0.95 küçültmesiyle 1.993 px/sanat pikseli). Ayaklar aynı zemin çizgisinde (~33 px)
		## kalsın diye offset.y = 0: (41 - 24 + 0) x 1.993 = 33.9 px (eskiden (41-24+10) x 1.212 = 32.7). Yarasa Formu kareleri de aynı klip
		## setinde olduğu için onlar da büyür. (vampir_fx.gd FX'leri kendi TEXEL'ini korur.)
		## Yarasa Formu kareleri (96x112) eski offset'e göre çizilmişti, bkz. tools/gen_vampir_assets.py BAT_CANVAS.
		"scale": Vector2(2.09797, 2.09797),
		"offset": Vector2(0, 0),
		## Kullanıcı isteği (boyut): "Elara, büyücü kız, vampir çocuk, talon, melek ve korsan ... boyutunu %25 arttır" isteği
		## Vampir için GERİ ALINDI (kullanıcı: "Vampir çocuğa yaptığın büyüklük değişimini geri al, diğerlerine dokunma") -
		## Vampir eski ölçeğinde (2.09797; ayaklar ~33.9 px) ve eski gölge yarıçapında kalıyor.
		## Yeni sprite sayfalarında gömülü gölge YOK (diğer karakterlerin karelerinde var) - kullanıcı isteğiyle ayrı piksel elips gölge
		## (bkz. scripts/ground_shadow.gd): yarıçap (px) ve ayak çizgisine göre y konumu. Hem yerel (player.gd) hem uzak (remote_player.gd)
		## oyuncu bunu ground_shadow.gd apply_to() ile aynı şekilde uygular.
		"ground_shadow": Vector2(19.0, 7.0),
		"ground_shadow_y": 33.4,
		## Kullanıcı isteği (animasyon talimatı): "run animasyonları hareket hızı bonusu %20'yi geçince
		## oynatılmalı (skiller, statlar vb.)" - genel eşik (player.gd RUN_ANIM_SPEED_RATIO) 1.25, bu karakter için 1.2.
		"run_speed_ratio": 1.15,
	},
	## Kullanıcı isteği (2026-09-25): yeni karakter "Suriyeli Hadime" (hadime.zip - 48x48 sayfalar + ayrı gelen read.png).
	## Yetenek id'leri: Q=46 (Lanet Kitabı, aç/kapa kanal - standart skill_state makinesini bypass eder, bkz. player.gd
	## _process_hadime_q), E=47 (Kara Delik, standart skill2), R=48 (Karabasan, standart skill3). Sabitler/formüller TEK yerde:
	## scripts/hadime_math.gd (uzak kopyalar da oradan okur). Pasif (hayalet formu) player.gd _hadime_rise_ghost/_process_downed.
	## Adlar kullanıcı vermediği için seçildi (Lanet Kitabı / Karabasan / Ruh Göçü; E'yi kullanıcı "Kara Delik" olarak
	## değiştirdi) - değiştirmek sadece metin.
	14: {
		"name": "Hadime",
		"skill": 46,
		"skill_name": "Lanet Kitabı",
		"skill_desc": "YETENEK (AÇ/KAPA): Kitabını okuyarak odaklanır; hafifçe havaya süzülür, birimlerin içinden geçebilir ve %30 yavaş hareket eder. Saniyede bir kitaptan yukarı 3 lanet birden fırlar, etraftaki farklı yaratıklara düşer ve her biri saldırı gücünün %110'u kadar hasar verir. Açık kaldığı sürece her saniye temel yetenek mana kalkanı bedelinin yarısı kadar mana kalkanı harcar. Tekrar basınca (ya da mana kalkanı yetmeyince) kapanır ve 8sn bekleme süresine girer.",
		"skill_short_desc": "YETENEK (AÇ/KAPA): Kitabını okurken süzülür ve saniyede 3 lanet fırlatır (her biri saldırı gücünün %110'u). Mana kalkanı harcar.",
		"skill_icon": "res://assets/skills/hadime_lanet_kitabi_icon.png",
		"skill2": 47,
		## Kullanıcı isteği (2026-09-25, ikinci tur): "hadimenin E sini kara delik yeteneğiyle değiştiriyoruz" - eski Kara Büyü
		## tamamen kaldırıldı, id 47 aynı kaldı (bkz. player.gd _skill_hadime_black_hole, scripts/hadime_black_hole.gd).
		"skill2_name": "Lanet Çukuru",
		"skill2_desc": "TEMEL: Bulunduğu yerde zemini çökertip 6 saniye süren lanetli bir çukur açar. Çukur yakınındaki yaratıkları hafifçe içine doğru çeker ve her saniye saldırı gücünün %80'i kadar hasar verir (bosslar çekilmez). Lanet Kitabı basılıyken de kullanılabilir. (18sn bekleme)",
		"skill2_short_desc": "TEMEL: 6sn süren, yaratıkları içine çeken ve saniyede saldırı gücünün %80'i kadar hasar veren bir çukur açar.",
		"skill2_icon": "res://assets/skills/hadime_kara_delik_icon.png",
		"skill3": 48,
		"skill3_name": "Karabasan",
		"skill3_desc": "ULTİ: 12 saniye boyunca korkutucu karanlık Karabasan formuna bürünür. Yakınına yaklaşan tüm yaratıklar 1 saniyeliğine korkar, yakınındaki yaratıklar her saniye saldırı gücünün %80'i kadar hasar alır (bosslar korkmaz). (100sn bekleme)",
		"skill3_short_desc": "ULTİ: 12sn Karabasan formuna girer: yaklaşan yaratıkları korkutur, yakınındakilere saniyede saldırı gücünün %80'i kadar hasar verir.",
		"skill3_icon": "res://assets/skills/hadime_karabasan_icon.png",
		"passive": "Ruh Göçü: Yere düştüğünde 2 saniye sonra ruhu bedeninden ayrılır ve yarı saydam bir hayalet olarak ayağa kalkar; bedeni yerde kalır. Hayaletken yaratıklar onu görmezden gelir, sadece yetenekleriyle %80 daha az hasar vererek savaşabilir; hiçbir şey toplayamaz, kimseyi diriltemez, silah kullanamaz, dükkan ve görevlerle etkileşemez. Arkadaşları bedenini diriltince hayalet bedenine döner (tek oyunculuda 20 saniye sonra kendiliğinden).",
		"passive_short_desc": "Ruh Göçü: Yere düşünce hayalet olarak kalkar; yaratıklar seni görmez, yalnız yeteneklerinle (%80 az hasar) savaşırsın.",
		"passive_icon": "res://assets/skills/hadime_passive_icon.png",
		"frames": "res://assets/characters/hadime_frames.tres",
		"portrait": "res://assets/characters/hadime_portrait.png",
		## tools/import_character_sheets.py (anahtar "hadime") - aynı üretici kanvası (OLCU: gövde 16x33, ayak satırı 40),
		## Şovalye Adam'la birebir aynı gövde ölçüsü: aynı ölçek/offset/gölge. SpriteFrames'te ayrıca ölümün tersi
		## "ghostrise_<yön>" klibi var (hayalet kalkışı - bkz. importer REVERSED_CLIPS).
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(17.5, 6.25),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
	},
	## Cadı (kullanıcı isteği 2026-10-13, masaüstü "cadı" klasörü). Yetenek kodu player.gd Cadı bloğu, sabitler/formüller
	## scripts/cadi_math.gd (TEK kaynak - buradaki sayılar oradaki sabitlerle aynı olmalı), evrimler skill_evolutions.gd DEFS[15].
	15: {
		"name": "Hazel",
		"title_name": "Kazan Anası", ## lakap: seçim ekranında adın altında (madde 623; eski unvan "Cadı")
		"skill": 51,
		"skill_name": "Zehirli Duman",
		"skill_desc": "YETENEK (AÇ/KAPA): Arkasında uçan zehir şişesi dumanını yere döker; bulut 6 saniye yerde kalır. Dumana değen yaratıklar her saniye saldırı gücünün %120'si kadar hasar alır. Açık kaldığı sürece her saniye azami mana kalkanın %0,5'i + 5 mana kalkanı harcar. Tekrar basınca (ya da mana kalkanı yetmeyince) kapanır ve 8sn bekleme süresine girer.",
		"skill_short_desc": "YETENEK (AÇ/KAPA): Arkasına zehirli duman döker; değen yaratıklar saniyede saldırı gücünün %120'si kadar hasar alır. Mana kalkanı harcar.",
		"skill_icon": "res://assets/skills/cadi_zehirli_duman_icon.png",
		"skill2": 52,
		"skill2_name": "Uçan Süpürge",
		"skill2_desc": "TEMEL: Süpürgesine atlar; 8 saniye boyunca %20 hareket hızı kazanır ve her saniye saldırı gücünün %10'u kadar can ve mana kalkanı yeniler. Değdiği takım arkadaşları da süpürgeye biner: aynı bonusları kazanır, silah ve yetenek kullanabilir, ilk 1 saniyeden sonra hareket ederek inebilirler. Süpürgeyi yalnızca Hazel sürer. (20sn bekleme)",
		"skill2_short_desc": "TEMEL: 8sn süpürgeyle uçar: %20 hız, can ve mana kalkanı yenilemesi; değdiği dostlar da biner.",
		"skill2_icon": "res://assets/skills/cadi_supurge_icon.png",
		"skill3": 53,
		"skill3_name": "İksir Çantası",
		"skill3_desc": "ULTİ: 5 yükü vardır (yük başına 8sn bekleme). Her yük rastgele bir iksir fırlatır - sıradaki iksir ikonda görünür. Şişe kırıldığı yerde 6 saniyelik bir alan açar: Delilik (yaratıklar 4sn birbirine saldırır), Don (2sn dondurur, %100 saldırı gücü hasar), Patlama (alan açmaz, %200 hasar), Şifa (üstündeki müttefikler saniyede saldırı gücünün %20'si kadar can yeniler), Korku (2sn korkutur, %100 hasar), Kalkan (üstündeki müttefikler saniyede saldırı gücünün %25'i kadar mana kalkanı yeniler). Saldırı iksirleri en kalabalık yaratık kümesine, şifa canı, kalkan iksiri mana kalkanı en az müttefike atılır.",
		"skill3_short_desc": "ULTİ: 5 yüklü rastgele iksir fırlatır: Delilik, Don, Patlama, Şifa, Korku ya da Kalkan.",
		"skill3_icon": "res://assets/skills/cadi_iksir_icon.png",
		"passive": "Şans Tılsımı: Eksik her %5 canı için 1 şans kazanır.",
		"passive_icon": "res://assets/skills/cadi_passive_icon.png",
		"frames": "res://assets/characters/cadi_frames.tres",
		"portrait": "res://assets/characters/cadi_portrait.png",
		## tools/import_character_sheets.py (anahtar "cadi", klasör "cadı") - aynı üretici kanvası (OLCU: gövde 16x35, ayak
		## satırı 40), Hadime/Şovalye ile aynı gövde genişliği: aynı ölçek/offset/gölge. SpriteFrames'te ayrıca süpürge oturuşu
		## "ride_<yön>" klibi var (tools/add_ride_clips.py - içe aktarma yeniden yapılırsa o betik de koşulmalı).
		"scale": Vector2(2.2368375, 2.2368375),
		"offset": Vector2(0, -1.8),
		"ground_shadow": Vector2(17.5, 6.25),
		"ground_shadow_y": 32.5,
		"run_speed_ratio": 1.15,
	},
}


## Ortak "ana silah": artık her karakter oto saldırısı için kendi silahı
## yerine bunu kullanıyor (Assasin Çocuk'un hançer/yakın dövüş mantığıyla
## birebir aynı) - dükkandaki silah yükseltmeleri (fire_staff/lightning_staff/
## tabanca) tamamen kaldırıldı, silah geliştirme için ileride ayrı bir sistem
## yapılacak. R tuşuyla çalışan karakter yeteneği (skill/ulti) bundan ayrı, aynen
## kalıyor.
const MAIN_WEAPON := {
	"melee": true,
	"melee_range": 110.0,
	"melee_aoe_radius": 60.0,
	"melee_aoe_damage": 0.5,
	"attack_sounds": [
		"res://assets/audio/assasin_swing1.mp3",
		"res://assets/audio/assasin_swing2.mp3",
		"res://assets/audio/assasin_swing3.mp3",
	],
	## 2026-10-19 ("sesi düşük olan silahların sesini arttır"): -12 (varsayılan) -> -9 dB; ölçüm: etkin kısa süreli RMS -26,5 -> -23,5 (3 ses zincir).
	"attack_sound_volume_db": -9.0,
	## 2026-10-17 (madde 231): bıçak artık bu efekti KULLANMIYOR - weapon.gd _start_dagger_stab kendi saplama efektini
	## (scenes/fx_dagger_stab.tscn, dagger_stab_math.gd) çıkarır; değer configure_melee imzası için duruyor.
	"slash_fx": "res://scenes/fx_assasin_slash.tscn",
	"melee_hit_segments": 3,
	## weapon.gd artık efekti/ikonu hedefin (yaratığın) gerçek konumuna
	## yakın bir noktaya koyuyor - bu değer, tam üstüne binip görüşü
	## kapatmasın diye saldırı yönünün TERSİNE (oyuncuya doğru) ne kadar
	## geri çekileceğini belirler. Eski "karakterden dışa kayma" mesafesi
	## (95px) burada anlamsız - küçük bir değer (yaratığın kenarı kadar).
	## DÜZELTME (kullanıcı bildirimi: "yakın dövüş silahlarının animasyonları
	## saldırdığı hedeften çok uzakta görünüyor hedefe daha yakın olmaları
	## gerekiyor") - 18px hâlâ fark edilir bir boşluk bırakıyordu, 8px'e
	## düşürüldü (pençe/topuz/uzunkılıç ile TUTARLI kalması için oradaki
	## configure_melee() çağrılarındaki sabitler de aynı oranda küçültüldü).
	"slash_fx_offset": 8.0,
}


## Karakter başına BAŞLANGIÇ statları (2026-10-13, kullanıcı onaylı liste - madde 123). hp = Can, speed = Hız (BASE_MOVE_SPEED ile aynı ölçek),
## ap = Saldırı Gücü (player.gd damage_bonus tabanı). Karakter başına Saldırı Hızı bonusu (eski "atk", ±%10) 2026-11-14 kaldırıldı: yüzde stat yok, herkes fire_rate_mult 1,0 ile başlar (madde 123 ek).
## Tek kaynak: player.gd _ready (oyun) + MenuKit.make_stats_grid (seçim ekranı) ikisi de buradan okur. Listede olmayan id -> ortak taban.
const BASE_STATS_DEFAULT := {"hp": 100.0, "speed": BASE_MOVE_SPEED, "ap": 10.0}
const BASE_STATS := {
	## 2026-11-19 (kullanıcı, docs/balans/level_basi_stat_ince_ayar.html): Can / SG yeniden ayarlandı (hız aynı); seviye başı artış LEVEL_GAINS'te.
	1: {"hp": 110.0, "speed": 252.0, "ap": 16.0},  ## Talon
	2: {"hp": 95.0, "speed": 252.0, "ap": 8.0},    ## Oakley
	3: {"hp": 90.0, "speed": 265.0, "ap": 14.0},   ## Matthew
	4: {"hp": 80.0, "speed": 245.0, "ap": 17.0}, ## Büyücü Kız
	5: {"hp": 95.0, "speed": 260.0, "ap": 14.0},  ## Assasin Çocuk
	7: {"hp": 130.0, "speed": 238.0, "ap": 8.0},   ## Şovalye Adam
	8: {"hp": 90.0, "speed": 252.0, "ap": 18.0},  ## Elara
	9: {"hp": 110.0, "speed": 252.0, "ap": 17.0},  ## Korsan
	10: {"hp": 95.0, "speed": 252.0, "ap": 15.0},  ## Melek
	11: {"hp": 85.0, "speed": 248.0, "ap": 18.0},  ## Necromancer
	12: {"hp": 100.0, "speed": 245.0, "ap": 12.0}, ## Shaman
	13: {"hp": 95.0, "speed": 258.0, "ap": 13.0},  ## Vampir Çocuk (pasif: 1 SG = 1 maks can)
	14: {"hp": 90.0, "speed": 245.0, "ap": 16.0}, ## Suriyeli Hadime
	15: {"hp": 95.0, "speed": 258.0, "ap": 10.0},  ## Cadı
}


## KARAKTER BAŞINA SEVİYE ARTIŞI (2026-11-19, kullanıcı: "her karakterin kendine özgü level başına stat artış sistemi" + can yenilenmesi dahil;
## docs/balans/level_basi_stat_ince_ayar.html): takım her seviye atladığında (2. seviyeden itibaren, 11+ dilimi YOK - her seviye aynı) oyuncu
## "hp" kadar maks can (+ aynı kadar can), "ap" kadar saldırı gücü ve "regen" kadar can yenilenmesi STATI kazanır (5 sn'de +N; BASE_HEALTH_REGEN_STAT ile
## aynı birim, player.gd heal_regen_card_bonus'a eklenir). Eski ortak standart: 2-10. seviyeler +15 can / +2 SG, 11+ +15 can / +1 SG, yenilenme yok.
## Tek kaynak: player.gd on_team_leveled_up. Listede olmayan id -> LEVEL_GAINS_DEFAULT. Vampir'de her SG ayrıca 1 maks can verir (pasif).
const LEVEL_GAINS_DEFAULT := {"hp": 15.0, "ap": 1.5, "regen": 0.1}
const LEVEL_GAINS := {
	1: {"hp": 15.0, "ap": 1.4, "regen": 0.1},   ## Talon
	2: {"hp": 15.0, "ap": 1.0, "regen": 0.3},   ## Oakley
	3: {"hp": 13.0, "ap": 1.4, "regen": 0.2},   ## Matthew
	4: {"hp": 10.0, "ap": 1.8, "regen": 0.3},   ## Büyücü Kız
	5: {"hp": 12.0, "ap": 2.0, "regen": 0.1},   ## Assasin Çocuk
	7: {"hp": 18.0, "ap": 1.0, "regen": 0.5},   ## Şovalye Adam
	8: {"hp": 10.0, "ap": 2.8, "regen": 0.1},   ## Elara
	9: {"hp": 18.0, "ap": 1.0, "regen": 0.4},   ## Korsan (30 altın = +1 SG pasifi ayrıca)
	10: {"hp": 12.0, "ap": 1.4, "regen": 0.1},  ## Melek
	11: {"hp": 12.0, "ap": 1.3, "regen": 0.3},  ## Necromancer
	12: {"hp": 16.0, "ap": 1.5, "regen": 0.2},  ## Shaman
	13: {"hp": 10.0, "ap": 1.8, "regen": 0.2},  ## Vampir Çocuk (SG başına +1 maks can ayrıca)
	14: {"hp": 12.0, "ap": 2.0, "regen": 0.3},  ## Suriyeli Hadime
	15: {"hp": 14.0, "ap": 1.4, "regen": 0.2},  ## Cadı
}


static func get_level_gains(char_id: int) -> Dictionary:
	return LEVEL_GAINS.get(char_id, LEVEL_GAINS_DEFAULT)


static func get_base_stats(char_id: int) -> Dictionary:
	return BASE_STATS.get(char_id, BASE_STATS_DEFAULT)


## KARAKTER STAT ÇUBUKLARI (kullanıcı isteği 2026-11-16): seçim ekranı vitrin başlığında (lobby_select_desktop "YÜKLEMEN" yerine) karakterin
## [Hasar, Savunma, Çeviklik, Destek] puanı, 1..WeaponCatalog.STAT_BAR_MAX. Yalnız GÖSTERİM (oyuna etkisi yok; silahlardaki STAT_BARS gibi).
## Değerler kullanıcı ayarı (2026-11-16, docs/balans/karakter_stat_cubuklari_ince_ayar.html). Listede olmayan id -> [5, 5, 5, 5].
const STAT_BARS := {
	1: [9, 6, 6, 2],   ## Talon: silah salvosu + hamle, 110 can, yük başına hasar azaltma
	2: [5, 5, 2, 8],   ## Oakley: arı / sarmaşık, Hayat Ağacı iyileştirmesi, çiçek
	3: [7, 4, 9, 2],   ## Matthew: en hızlı (265), şimşek hücumu, yıldırım kalkanı
	4: [9, 3, 3, 2],   ## Lyra: büyücü, 80 can
	5: [9, 3, 9, 1],   ## Felix (eski Kestrel): suikastçı, kritik, iki hamle
	7: [3, 10, 2, 7],  ## Aldric: 150 can, kışkırtma, bariyer / baloncuk
	8: [8, 3, 7, 1],   ## Elara: nişancı, Sıvışma
	9: [10, 2, 2, 3],   ## Flint: bombalar, 110 can
	10: [2, 4, 1, 10], ## Seraphine: can basma, kalkan yenileme
	11: [9, 2, 1, 4],  ## Morgana: kemik savaşçı / okçu ordusu
	12: [6, 6, 3, 7],  ## Ulric: totemler, golem
	13: [7, 5, 6, 2],  ## Damian (eski Nox): can emme, yarasa formu
	14: [9, 3, 2, 4],  ## Hadime: lanetler, hayalet dirilişi
	15: [4, 4, 6, 7],  ## Hazel: zehir, süpürge, iksirler
}


static func stat_bars(char_id: int) -> Array:
	return (STAT_BARS.get(char_id, [5, 5, 5, 5]) as Array).duplicate()


## KARAKTERE ÖZEL BAŞLANGIÇ STATI (2026-11-14, kullanıcı seçimi - docs/balans/karakter_ozel_stat_secimi.html, madde 677): her karakter
## koşuya Ruh Mağazası statlarından BİRİNİN sabit bir miktarıyla başlar. "stat" = meta_upgrades.gd kimliği (ad/ikon/biçim oradan),
## "value" = o geliştirmenin "per" birimiyle (PCT kesir, FLAT/COUNT düz). Ruh Mağazası geliştirmesiyle TOPLANIR.
## Uygulama: oyuncu statları player.gd _apply_signature_stat; discount / free_reroll / evo_reroll / revive GameManager'da (koşu sıfırlaması +
## shop_discount_fraction). Seçim ekranları (MenuKit.make_stats_grid, lobby_select_desktop, soul_shop_screen) 4. hücrede gösterir.
const SIGNATURE_STATS := {
	1: {"stat": "free_reroll", "value": 1.0},     ## Talon: Ücretsiz Karıştırma
	2: {"stat": "pickup", "value": 0.40},         ## Oakley: Toplama Mesafesi +%40
	3: {"stat": "crit_chance", "value": 0.05},    ## Matthew: Kritik Oran +%5
	4: {"stat": "shield_regen", "value": 1.8},    ## Büyücü Kız: Kalkan Yenilenmesi +1,8/sn
	5: {"stat": "crit_damage", "value": 0.12},    ## Assasin Çocuk: Kritik Hasar +%12
	7: {"stat": "shield_amount", "value": 0.12},  ## Şovalye Adam: Kalkan Miktarı +%12
	8: {"stat": "atk_speed", "value": 0.12},      ## Elara: Saldırı Hızı +%12
	9: {"stat": "discount", "value": 0.05},       ## Korsan: Fiyat İndirimi %5
	10: {"stat": "heal_power", "value": 0.08},    ## Melek: İyileştirme ve Kalkan Gücü +%8
	11: {"stat": "shield_pen", "value": 0.06},    ## Necromancer: Kalkan Delme +%6
	12: {"stat": "evo_reroll", "value": 1.0},     ## Shaman: Evrim Karıştırma +1
	13: {"stat": "lifesteal", "value": 0.06},     ## Vampir Çocuk: Can Çalma +%6 (pasifin %1'ine eklenir)
	14: {"stat": "revive", "value": 1.0},         ## Hadime: Dirilme Hakkı +1
	15: {"stat": "luck", "value": 8.0},           ## Cadı: Şans +8
}
## Karaktere özel statın verebileceği en fazla ek dirilme hakkı (host'un kabul sınırı ve kalp HUD'u bunu hesaba katar).
const SIGNATURE_MAX_REVIVES := 1


static func get_signature(char_id: int) -> Dictionary:
	return SIGNATURE_STATS.get(char_id, {})


## Karakterin özel statı `stat` ise miktarı, değilse 0.
static func signature_value(char_id: int, stat: String) -> float:
	var s: Dictionary = SIGNATURE_STATS.get(char_id, {})
	return float(s.get("value", 0.0)) if str(s.get("stat", "")) == stat else 0.0


## Ekrana giden ad/yetenek metinleri seçili dilde (Localization.localized, madde 446). Kayıt/ağ için Türkçe: get_def_raw.
static func get_def(char_id: int) -> Dictionary:
	return Loc.localized("ch:%d" % char_id, DEFS.get(char_id, DEFS[1]))


static func get_def_raw(char_id: int) -> Dictionary:
	return DEFS.get(char_id, DEFS[1])


## Yetenek açıklamaları İKİ katmanlı (madde 756, kullanıcı isteği 2026-11-16): "<key>_short_desc" varsayılan (HUD ipucu, seçim satırı), uzun
## "<key>_desc" / "passive" ayrıntı (Shift basılı / seçim ekranında AYRINTILI). key: "skill", "skill2", "skill3", "passive", "golem_skill"...
## Kısa yoksa uzun döner. DENGE DEĞİŞİNCE kısa metindeki sayıyı da güncelle.
static func long_desc(def: Dictionary, key: String) -> String:
	return str(def.get("passive" if key == "passive" else key + "_desc", ""))


static func short_desc(def: Dictionary, key: String) -> String:
	var s: String = str(def.get(key + "_short_desc", ""))
	return s if s != "" else long_desc(def, key)


## SETLİ KARAKTER (Lyra; karakter seçiminde Q'ya tıklayınca öbür set görünür): E / R metni "BAŞLIK:\n1) ...\n2) ..." biçimindedir (her dilde,
## çeviri de satırları korur - tests/test_lyra_set_preview.gd). Set sayısı; setsiz karakter 0.
static func set_count(def: Dictionary) -> int:
	return int(def.get("skill_set_count", 0))


## "1) ..." / "2) ..." satırlarından set_idx'incisi (0 tabanlı), "N) " öneki atılmış; biçim uymazsa "" (çağıran tam metne düşer).
static func set_part(text: String, set_idx: int) -> String:
	var lines: PackedStringArray = text.split("\n")
	if set_idx < 0 or set_idx + 1 >= lines.size():
		return ""
	var re := RegEx.new()
	re.compile("^\\s*\\d+\\)\\s*")
	return re.sub(lines[set_idx + 1], "").strip_edges()


## Setli yuvanın (skill2 / skill3) set_idx'inci setteki adı ve ikon yolu. Set 1 adı "<yuva>_name", ötekiler "<yuva>_b_name".
static func set_slot_name(def: Dictionary, key: String, set_idx: int) -> String:
	if set_idx > 0 and def.has(key + "_b_name"):
		return str(def[key + "_b_name"])
	return str(def.get(key + "_name", ""))


static func set_slot_icon(def: Dictionary, key: String, set_idx: int) -> String:
	var icons: Array = def.get(key + "_variation_icons", [])
	return str(icons[set_idx]) if set_idx >= 0 and set_idx < icons.size() else str(def.get(key + "_icon", ""))


## Kullanıcı isteği (2026-09-24): "karakterlerin q yeteneği 1. levelde e yeteneği 5. levelde R yetenekleri ise 10.
## levelde açılacak ... (büyücü kızın Q ve E yeteneği 1 levelde açık olmalı R ise 10 levelde açılacak)". Yetenek
## yuvası -> açıldığı TAKIM seviyesi (player.gd `level`, GameManager.team_level ile senkron). Anahtarlar input
## action adlarıyla aynı: "skill" = Q, "skill2" = E, "skill3" = R. Karaktere özel istisna DEFS'te
## "<yuva>_unlock_level" alanıyla (bkz. Büyücü Kız "skill2_unlock_level"). Tek kaynak: player.gd kilidi (girişi
## engeller) ve hud.gd kilit görseli (ikon üstünde seviye numarası) ikisi de buradan okur.
const SKILL_UNLOCK_LEVELS := {"skill": 1, "skill2": 5, "skill3": 10}


static func skill_unlock_level(char_id: int, slot: String) -> int:
	if MetaProgressScript.debug_open: ## debug modu: Q/E/R baştan açık
		return 1
	return int(get_def(char_id).get(slot + "_unlock_level", SKILL_UNLOCK_LEVELS.get(slot, 1)))
