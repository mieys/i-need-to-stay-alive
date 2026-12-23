# Ses arama listesi

Bu sesler kodla üretilmişti, 2026-12-08'de oyundan silindi. Oyun şu an bu anlarda sessiz kalıyor, hata vermiyor.

**Nasıl teslim edilir:** Bulduğun dosyaları (mp3, ogg, wav fark etmez) bir klasöre koy ve hangisinin hangi satıra ait olduğunu söyle. Kesme, ses seviyesi, döngü ve adlandırmayı ben yaparım. Dosya doğru ad ve klasörle yerine konunca oyun onu kendiliğinden çalar, kod değişmez.

**Kaynaklar (önce CC0'a bak):**

| Site | Lisans | Not |
|---|---|---|
| kenney.nl → Audio | CC0 | Arayüz, darbe, büyü sesleri. Atıf gerekmez. |
| freesound.org | Filtre: "Creative Commons 0" | En geniş arşiv. CC-BY olanlar jenerikte isim ister. |
| pixabay.com/sound-effects | Pixabay lisansı, ticari kullanım serbest | "AI generated" etiketli olanları alma. |
| opengameart.org | Dosyaya göre değişir | Her dosyanın lisansına tek tek bak. |
| Sonniss "GDC Game Audio Bundle" | Telifsiz, ticari serbest | Yıllık ücretsiz büyük paket, profesyonel kayıt. |
| Projedeki "Sound FX Starter Pack Vol. 1" | Telifsiz | 77 ses kaldı, önce burada dene. |

Her indirdiğin dosyanın kaynak sayfasını ve lisansını not et.

## 1. Yaratık ölüm sesleri (30 dosya, öncelik: yüksek)

**EKLENDİ (madde 1094, 2026-12-09):** kullanıcının `Masaüstü/ses` kayıtları; tablo artık eski. Lich iskeletle ortak, goblin kendi sesi, pelte1/2/3 ayrı. Tek varyantlı kalanlar: bitki, demon, golem, hayalet, ork, rontgen.

Klasör `assets/audio/creature_death/`. Her tür için **2 farklı varyant** (`_1`, `_2`). Kısa olmalı (0,2-0,5 sn), yüzlerce yaratık öldüğü için yorucu olmamalı.

| Dosya | Yaratık (aynı sesi kullananlar) | İngilizce arama |
|---|---|---|
| `agac_1/2` | Ağaç yaratık, Wendigo | wood creak break, tree monster death, branch snap |
| `bitki_1/2` | Bitki yaratıklar | plant squish, leaves rustle death, vine snap |
| `demon_1/2` | Şeytan | demon death growl short, monster roar death |
| `golem_1/2` | Golem | rock crumble, stone break, golem death |
| `hayalet_1/2` | Hayalet, Banshee | ghost wail short, spirit vanish, ethereal whoosh |
| `iblis_1/2` | İblis | imp death squeal, small demon death |
| `iskelet_1/2` | İskelet | bones collapse, skeleton break, bone rattle |
| `lich_1/2` | Lich | lich death, dark magic dissipate, undead wizard death |
| `mantar_1/2` | Mantar yaratık | mushroom pop, squishy pop, spore burst |
| `ork_1/2` | Ork, Gnoll, Kertenkele (Minotaur kendi sesine sahip: `minotaur_1`) | orc death grunt, monster grunt death |
| `rat_1/2` | Fare, Yarasa, Goblin | rat squeak death, small creature squeak |
| `rontgen_1/2` | Röntgen (iskelet türü) | skeleton zap, bone shatter electric |
| `slime_1/2` | Slime, Kabak, Pelte | slime splat, goo squish, slime death |
| `vampire_1/2` | Vampir | vampire hiss death, bat screech short |
| `zombie_1/2` | Zombi, Balkabağı | zombie death groan short, undead groan |

Tek bir "monster death sounds" paketi (ör. Kenney ya da OpenGameArt "monster sound pack") bunların çoğunu tek seferde karşılar.

## 2. Olay sesleri (12 dosya, öncelik: yüksek)

Klasör `assets/audio/events/`. Bildirim ve arayüz anları.

| Dosya | Ne zaman çalar | Süre | İngilizce arama |
|---|---|---|---|
| `mission_success` | Görev başarılı | ~2 sn | quest complete jingle, success fanfare |
| `mission_fail` | Görev başarısız | ~2 sn | quest failed, fail jingle low |
| `boss` | Boss geldi | ~4 sn | boss appear, war drum, taiko hit dramatic |
| `merchant_arrive` | Gezgin tüccar geldi | ~2 sn | shop bell, door bell jingle |
| `merchant_leave` | Tüccar gitti | ~2 sn | bell fade out, departing bell |
| `shop_open` | Dükkân açılır | ~1 sn | shop bell short, coin pouch open |
| `gold_gift` | Takım arkadaşı altın yolladı | ~1,5 sn | coins jingle gift, gold reward |
| `chat` | Sohbet mesajı geldi | ~0,5 sn | ui notification soft, message pop |
| `ally_down` | Takım arkadaşı düştü | ~2 sn | ally down alert, sad sting |
| `self_down` | Sen düştün | ~2,5 sn | player down, heartbeat sting, defeat sting |
| `revive` | Canlanma | ~3 sn | revive chime, holy resurrect, heal sparkle |
| `game_over` | Oyun bitti | ~3 sn | game over jingle, defeat music short |

## 3. Yer altı boss'u (9 dosya)

Klasör `assets/audio/underground/`. Kumdan çıkan dev solucan. `growl_3` zaten senin dosyandan, duruyor. Masaüstündeki "yeraltı canavarı sesi random.mp3" büyük ihtimalle `growl_1/2` için yeter.

| Dosya | Ne | Süre | İngilizce arama |
|---|---|---|---|
| `rumble_1/2/3` | Yerin altında gezinme gürlemesi | 3 sn | earth rumble, underground tremor, sand rumble |
| `growl_1/2` | Hırıltı | ~2 sn | monster growl deep, sandworm growl |
| `emerge` | Topraktan fırlama | ~0,8 sn | dirt burst, sand eruption |
| `burst` | Patlama/vuruş | ~0,5 sn | ground burst impact |
| `spit` | Tükürük/asit atışı | ~0,4 sn | creature spit, acid spit |
| `hiss` | Tıslama | ~0,5 sn | monster hiss, snake hiss |

## 4. Shaman totemleri (8 dosya)

Klasör `assets/audio/shaman/`. Taş totem, rün, doğa büyüsü.

| Dosya | Ne | İngilizce arama |
|---|---|---|
| `shaman_plant_shield` | Kalkan totemi dikilir | stone place magic, totem summon |
| `shaman_plant_attack` | Saldırı totemi dikilir | fire totem summon, rune ignite |
| `shaman_plant_area` | Alan totemi dikilir | earth magic hum, nature spell cast |
| `shaman_expire` | Totem kaybolur | magic fade out, stone crumble soft |
| `shaman_shield_pulse` | Kalkan dalgası | magic pulse, shield shimmer |
| `shaman_bolt_shot` | Ateş topu atılır | fireball cast short |
| `shaman_bolt_hit` | Ateş topu çarpar | fireball impact small |
| `shaman_area_pulse` | Alan nabzı | earth pulse, magic thump |

## 5. Ruhani yetenekler (8 dosya)

Klasör `assets/audio/spiritual/`. F tuşuyla kullanılan yetenekler.

| Dosya | Yetenek | İngilizce arama |
|---|---|---|
| `spirit_can` | Can (iyileşme) | heal spell, holy healing |
| `spirit_adc` | Saldırı hızı | power up, buff attack speed |
| `spirit_tank` | Tank (yansıtma) | armor up, shield buff metal |
| `spirit_tank_reflect` | Hasar yansıdı | shield reflect clang short |
| `spirit_taktik` | Hız | speed boost whoosh |
| `spirit_hucum` | Hücum Çağrısı (takıma hız) | war horn short, rally cry, battle buff |
| `spirit_kalkan_bagi` | Kalkan bağı | shield link, magic bond |
| `spirit_teleport` | Işınlanma + Toplayıcı | teleport whoosh, blink |

## 6. Hava ve ortam (2 dosya)

Döngüde kesintisiz çalmalı; 10 sn üstü kayıt al, döngüyü ben kurarım.

| Dosya | Ne | İngilizce arama |
|---|---|---|
| `weather_wind_loop` | Normal rüzgâr | wind ambience loop, gentle wind |
| `storm/charge` | Yıldırım düşmeden önceki yüklenme (~1,3 sn) | electric charge up, lightning buildup |

## 7. Tekil sesler (7 dosya)

| Dosya | Ne | Süre | İngilizce arama |
|---|---|---|---|
| `fire_staff_spray_loop` | Ateş Nefesi (Ateş Asası) püskürtme, döngü | 5 sn | flamethrower loop, fire breath loop |
| `matthew_fox_impact` | Matthew şimşek izi + E top isabeti (Q'nun sesi eklendi) | 0,1 sn | electric zap hit short |
| `matthew_haste` | Matthew E hızlanma | 0,5 sn | speed up electric whoosh |
| `oakley/oakley_q` | Oakley arı sürüsü (Q) | 10 sn | kullanıcının kendi sesi, eklendi 2026-12-17 |
| `gun/shell_tink` | Boş kovan yere düşer | 0,25 sn | bullet shell drop, casing tink |
| `skills/buyucu_arcane_bounce` | Lyra Arcane Lanet her sekme | 0,25 sn | magic zing short, arcane ping |
| `skills/vampir_bats` | Vampir R yarasa sürüsü | ~1 sn | bat swarm flap, bats screech |

## Gerekmeyenler

`xp_pickup.wav` ve `weather_rain_loop.wav` oyunda kullanılmıyordu; yerine bir şey bulmana gerek yok.
