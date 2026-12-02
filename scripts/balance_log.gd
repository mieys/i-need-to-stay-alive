extends RefCounted

## BALANS TELEMETRİSİ (kullanıcı isteği 2026-10-11: "neyin dengesiz olduğunu anlayabileceğimiz bir sistem"). Her koşu bitince
## user://balans/kosular.jsonl dosyasına TEK SATIR JSON eklenir (Windows: %APPDATA%\Godot\app_userdata\Temiz Sürüm\balans\).
## Çok oyunculuda istemciler kendi kaydını host'a da yollar (NetworkManager.submit_balance_record) - host kendi dosyasına
## "via":"host" ile ekler. Aynı koşu iki dosyada olabilir: raporda run_id ile tekilleştirilir (tools/balans_rapor.ps1).
## Rapor: tools/balans_rapor.ps1 -> docs/balans/rapor.md. Format ayrıntısı: docs/notlar/madde_71-80.md (madde 75).
##
## BALANCE_REV: denge sabitlerini (hasar, can, bekleme, yaratık gücü...) değiştirdiğinde BİR ARTIR - rapor yalnız en son
## revizyonu baz alır (eski denge verisi yeni dengeyi yanıltmasın). Artırmayı unutursan eski+yeni veri karışır.
##
## HASAR KAYNAĞI: enemy.take_damage() hasarın kaynağını bilmez. Çağıran taraf hemen önce tag()/tag_weapon() ile etiketler, take_damage
## etiketi okuyup SİLER (take_src). Etiketsiz hasar "diger" (yetenekler, evrimler, efsunlar...) olur - rapor bu payı gösterir.
## Etiketlenen yerler: weapon.gd, projectile.gd, boomerang_projectile.gd, firework_projectile.gd (silahlar -> "w:<shop_key>"),
## enemy.gd DOT tiki ("dot"). Yetenek (Q/E/R) kırılımı için player.gd'deki take_damage çağrılarına tag(&"s:q") eklenebilir.

const CharactersScript: GDScript = preload("res://scripts/characters.gd")
const MapProfilesScript: GDScript = preload("res://scripts/map_profiles.gd")
const BALANCE_REV := 226 ## 226: Ruh Ağacı - kalıcı geliştirmeler ağaç + özel etkiler (madde 888, 2026-12-02); 225: Vampir Q +1 kalıcı maks. can temel oldu, "Doymak Bilmez" evrimi +2 hedef, Kan Ziyafeti +1 hedef (7). 224: Çakram hasarı %81 -> %135 saldırı gücü (havada tek mermi, gidiş-dönüş ~1,6 sn; etkin DPS diğer menzillilerin ~%60ı idi, madde 886, 2026-12-02); 223: 223: Minotaur can/kalkan -%50 (22.400/25.200 -> 11.200/12.600, 2026-12-02); 222: level pazarı SİLAH & KALKAN ayrı bölüm - 4 yuva (2 silah + 2 kalkan), EŞYALAR 6 yuva yalnız eşya (madde 877, 2026-12-02); 221: efsanevi eşya sınırı 5 -> 6, mana kalkanı yuvası panelin üstüne (madde 875, 2026-12-02); 220: SON KALKAN (madde 874): can %10 altı mana kalkanı otomatik açılır + 3 sn +%25 soğurma. 219: ADA DENGE PLANI (madde 868): K1-K4 110 sn (kademe saati hızlı), erken hasar yumuşatması x0,85 / 180 sn, Üç Kardeş can/kalkan -%25 (105k/135k), soğurma %75, ek oyuncu +%35, hasar x0,75, öfke +%15, son boss yaşarken dalgalar yarı boy. 218: Yakın Dövüş Ustalığı + Nişancılık level kartları kaldırıldı (madde 866). 217: yetenek hasarı silahı geçen oyuncuda Saldırı Hızı kart ağırlığının yarısı Saldırı Gücü'ne (madde 864). 215: Elara Q/R basışında şarjör dolar + saldırı beklemesi sıfırlanır (madde 859). 214: Vampir R artık can harcamıyor, tamamen bedelsiz (madde 858). 213: Vampir R (Kan Yarasaları) aç/kapa değil: 20 sn aktif + 90 sn bekleme (madde 857). 212: Kelebek lazeri mevcut can %8 (saldırı gücü payı kalktı), tüm silahlar tetikler (madde 856). 211: Kelebek Ruhu lazeri +saldırı gücünün %20'si (madde 855). 210: erken oyun yumuşatması - PvE hasarı koşu başında x0,65, 6. dakikada x1,0 (madde 854). 208: mana kalkanı türü ve geliştirmesi 2 silah parçacığı (madde 844). 207: MANA KALKANI AÇ/KAPA (madde 842): kalkan yalnız TAB ile açıkken korur, oyuna kapalı başlanır; bedel ve yenilenme aynı. 206: silah / mana kalkanı alımı ve geliştirmelerinde altın bedeli kalktı, yalnız silah parçacığı (madde 841). 205: erken menzilli yaratıklar daha seyrek atar (madde 838): lich1/lich2/demon1/röntgen1/iblis1 büyü 2,0 -> 2,6 sn, ikinci atış 1,15 -> 1,5 sn; iskelet2 kemik 5-8 -> 6,5-10,4 sn. 204: DALGA DOĞUŞU (madde 837): sıradan yaratıklar sürekli yerine 30 sn'de bir toplu gelir; kademe başına hak ve sahadaki tavan aynı. 203: SAVAŞ MANA KALKANI buffı yarıya indi (madde 836): taban 170, yenilenme 5 (x1,3), Geliştirme 1 yenilenme +2. 202: SAVAŞ MANA KALKANI güçlendi (madde 836): taban 160 -> 180, yenilenme 4 -> 6 (x1,3), Geliştirme 1 yenilenme +1,5 -> +2,5. ZOMBİ asit gölü süresi 4 -> 2,5 sn (kullanıcı 2026-11-29, madde 815; ayrıca daha saydam). 200: DÖRT KÖŞE ADASI (madde 813, 2026-11-29): yaratıklar denizde doğar, suda hız x0,75 (enemy.gd SEA_SPEED_MULT); ortada ana haritanın evi (açılış + kuşatma). 199: 199: KARAKTER BAŞINA SEVİYE ARTIŞI + BAŞLANGIÇ CAN/SG (kullanıcı 2026-11-19, madde 789): ortak "+15 can / +2 SG (11+ +1 SG), yenilenme yok" kalktı; her karakter kendi tablosuyla (Characters.LEVEL_GAINS: Can 10-18, SG 1-2, Can Yenilenmesi 0,1-0,5 / 5 sn, her seviye aynı) + yeni başlangıç Can/SG (Characters.BASE_STATS, hız aynı; örn. Şovalye 150 -> 130 can, Korsan 12 -> 17 SG, Necro 12 -> 18 SG). 198: MATTHEW R Plazma Yükü 2. tur (kullanıcı 2026-11-19): ulti açıkken %20 toplam hareket hızı; şarj TAVANSIZ ve gidilen yoldan (taban hızla 1 sn lik yol = +%20 SG; eskiden süre, 10 sn = +%300 tavan). MATTHEW E Elektrik Topu: sabit %20 hız kalktı -> her isabet 1 sn +%5 (en çok %25), e4 Aşırı Yük %30 -> çarpma tavanı %40. 197: MATTHEW R (kullanıcı 2026-11-19, madde 787): Yıldırım Kalkanı -> "Plazma Yükü" - KALKAN YOK (hasar emme + %1000 SG kapasite + halka + emilen hasarın %25 patlama payı kalktı); 15 sn hareketle şarj (10 sn = tam), patlama SG x (%400 + %300 x şarj), R ye tekrar basınca ya da süre sonunda patlar; r1 Yoğun Alan (kapasite +%50) -> Yüksek Gerilim (şarj %50 hızlı). 196: SHAMAN Q totem saldırı hızı %150 -> %100 (sabit /1.5 bonusu kalktı). 195: SHAMAN Q Saldırı Totemi hasarı saldırı gücü %150 -> %100 (kullanıcı 2026-11-19). 194: MATTHEW (kullanıcı 2026-11-17, madde 781): Q Şimşek Hücumu artık atıl-vur-dön (aynı 6/10 hedef, %110 AP) ve atılış boyunca DOKUNULMAZ; pasifin güçlenmiş iz vuruşu yerdeki 1 sn'lik damgalar yerine hayalet izine (kopyaların gövde ortaları, hıza göre ~15-60 birim) değer. 193: ŞOVALYE E evrimi e3 "Öfkeli Siper" (E aktifken saldırı gücü +%20, kullanıcı 2026-11-17, madde 776). 192: ASSASIN Q EVRİMİ (kullanıcı seçimi, 2026-11-17, madde 775): "Gölge Nefesi" (kalkan beklemesi sıfırlama) yerine "Kesintisiz Uzmanlık" - görünmez olduğun sürece Bıçak Uzmanlığı açık (+%30 kritik, +%15 hız, birimlerden geçme). 191: ŞOVALYE E aktifken %30 az hasar (taban), "Sağlam Duruş" yerine "Şifalı Emilim" (kullanıcı, 2026-11-17). 190: ASSASIN GÖLGE ADIMI (Q) (kullanıcı, 2026-11-17, madde 774): görünmezlik 6 -> 16 sn, Uzun Gölge +2 -> +6 sn; görünmezken mana kalkanı saniyede maksimumun %1i erir ve hiçbir kaynakla yenilenmez. 189: ADC RUHANİ: %15 kalkan delme -> %15 saldırı gücü (kullanıcı, 2026-11-17). 188: ASSASIN PASİFİ REWORK (kullanıcı, 2026-11-16, madde 770): Bıçak Uzmanlığı garantili kritik -> yetenekten sonraki 3 sn +%30 kritik şansı (silah + yetenek) + %15 hareket hızı + birimlerin içinden geçme. 187: CORVINA Q/E FİNALLERİ R'YE (kullanıcı, 2026-11-16: "Q ve E deki final yaratıkları alıp R ye ekle"): Q finali Kemik Şövalyesi -> Karşı Darbe (engelleme %40, engelleyince AP %60 karşılık, savaşçı başına 1 sn), E finali Kemik Büyücüsü -> Üçlü Atış (her 3. atış 3 ok); R1 12 -> 16 asker + 20 -> 25 sn (eski 18 asker / R2 30 sn), R2 Kemik Büyücüleri (2 büyücü, ateş sütunu AP %35 / 40 birim, 8 sn'de bir düşen askeri bir kez kaldırır), RF Kemik Komutanı (Kemik Şövalyesi; aura büyücülere de). 186: CORVINA R ÖLÜLER ORDUSU (kullanıcı, 2026-11-16: "çok kısa süre yaşayıp hemen ölüyorlar"): süre 10 -> 20 sn (R2 15 -> 30), asker canı 20 + AP x 2,5 -> 40 + AP x 4, tek vuruş tavanı %34 -> %20; askerler artık hayalet değil normal iskelet. 185: ARCANE + ZEHİR ASASI BUFF (kullanıcı, 2026-11-16, madde 749): Arcane atış 1,7 -> 1,4 sn, Yankılanan Büyü şanssız - silah sayacıyla her 3. isabette KESİN yarık, patlama silah hasarının %70 -> %100'ü (Sık Yankı her 2. isabet, final bir isabet daha erken + sersemletme); Zehir Asası atış 1,7 -> 1,3 sn, yük başına zehir saldırı gücünün %7 -> %10'u. 184: CORVINA (Necromancer) KİTİ YENİLENDİ - Q Kemik Savaşçısı / E Kemik Okçusu / R Ölüler Ordusu, statlar saldırı gücünden (scripts/necro_army_math.gd), golem + kafatası kalktı (2026-11-16); 183: ALTIN KUMLAR KUM FIRTINASI(kullanıcı, 2026-11-15, madde 718): çölde Sağanak yuvası (%15, 90-180 sn) kum fırtınası, açık havadaki oyuncu şiddetle orantılı en fazla %20 yavaşlar (kum_firtinasi.gd SLOW); yaratıklar etkilenmez. 182: KELEBEK RUHU (kullanıcı, 2026-11-15): lazer saldırı gücünün %20'si yerine hedefin MEVCUT canının %6'sı (boss/elit %0,6), aynı hedefe en sık 0,2 sn (eskisi gibi; boss/elit 1 sn). 181: YÜK DOLUMLARINA BEKLEME AZALTMA (kullanıcı, 2026-11-15: "dolumu olan skiller bekleme süresinden etkilenmiyor"): Korsan E bomba ve Assasin E hamle yük dolumu artık (1 - bekleme azaltma) ile çarpılır (Şaman Q / Hazel R zaten öyleydi); kart alınca çalışan dolum sayaçları orantılı kısalır (player.gd _rescale_charge_timers). 180: MİNİK CADI EVCİLİ (kullanıcı, 2026-11-15): kalıcı +%8 saldırı gücü kalktı -> ulti bekleme süresi -%15 (PetCatalog.SLIME_ULT_CDR, cooldown_reduction sınırı dışında çarpımsal; player.gd get_pet_ult_cd_mult), kendi büyü beklemesi 90 -> 60 sn. 179: KALKAN BAĞI SOĞURMA %10 -> %5 (kullanıcı, 2026-11-15). 178: KALKAN SİPER DURUŞU TAM BLOK -> %30 HASAR AZALTMA (kullanıcı, 2026-11-15: "hasarı sadece %30 azaltsın, komple bloklamasın"; atış durmaz, KalkanGuard.DAMAGE_REDUCTION), Siper "Sert Darbe" (+%20 darbe hasarı) yerine "Sağlam Siper" (azaltma %30 -> %50, siper_guard 0,2) - madde 705. 177: SAYI YERİNE DAYANIKLILIK (kullanıcı, 2026-11-15: "yaratık sayısını çok arttırmak istemiyorum, onun yerine dayanıklılıklarını arttırsak"): rev 175'in yaratık tavanı eğrisi değişikliği GERİ ALINDI (yine 15 kademeye göre: K10 başı %73); yerine boss olmayan yaratıkların (sıradan + elit) can ve kalkanı kademeyle büyür: K1 x1,0 -> K10 x1,40 doğrusal (K5 x1,18, K8 x1,31; enemy_spawner.gd tier_toughness_mult / TIER_TOUGHNESS_AT_LAST_TIER), hasar / hız / ödül aynı, bosslar aynı. 176: ALTIN GELİRİ KISILDI (kullanıcı, 2026-11-15: "önerdiğin her şeyi yap, oyun kolay olmasın"): pasif altın 2 -> 5 sn'de 1 (GameManager.PASSIVE_GOLD_INTERVAL; oyuncu başı 30 -> 12 altın/dk), görev altın ödülleri x2,5 -> x1,5 (world_event_manager.gd *_REWARD_GOLD: Bayrak 300 -> 180, Topla / Kaçan Hazine 375 -> 225, Konvoy 450 -> 270, Alan / Yuva / Işık 500 -> 300, Ağaç / Ritüel 550 -> 330, Kopya 625 -> 375). 175: YARATIK ALTINI TAKIMCA BÖLÜNÜR + KALABALIK EĞRİSİ (kullanıcı, 2026-11-15: "5 kişi de 4 kişi de kolay ve zevksiz" + "öldüremeyenler altın kasamıyor" + "toplayana azcık daha fazla versin"): çok oyunculuda yerden toplanan sıradan yaratık altını canlı katılımcılara bölünür, toplayanın payı diğerlerinin 1,5 katı (KillGold.PICKER_SHARE_WEIGHT; 5 oyuncu %27 / %18'er; kayıtta takım payı gold_assist "team"); yaratık tavanı eğrisi 15 yerine 10 kademeye göre (son kademenin başında tam tavan: K5 %46 -> %58, K8 %63 -> %83, K10 %73 -> %100; enemy_spawner.gd crowding_scale_at). 174: ZEHİRLİ GONCA (kullanıcı, 2026-11-14: "çok hızlı kaçıyor, doğru düzgün asit atamıyor"): Kök Göçü 14 sn + sınırsız menzil -> ilk 28 sn, 24-30 sn arayla, yalnız bossa 110-300 px'teki Filiz'e; tohum saçma 5,5-7 -> 4-5,2 sn, 3 -> 4 tohum (faz 2: 5 -> 6), oyuncuya giden tohum yürüyüş yönüne nişanlı. 173: POMPALI BUFF (kullanıcı, 2026-11-14): şarjör 5 -> 7 fişek (GunMagMath + GunReloadMath.MAX_SHELLS; dakikadaki atış aynı), saçma başına hasar %38 -> %42 SG (yakında 6 x %42 = %252; sahne card_damage_bonus_ratio). 172: KALKAN SİLAHI KALKAN DOLDURMA KALDIRILDI (kullanıcı, 2026-11-14): Siper özelliği artık mana kalkanı doldurmaz; Kalın Siper + Taşan Siper yerine Sert Darbe (darbe hasarı +%20) ve Sert İtiş (itme +%50) geldi. 171: MAKİNELİ BUFF GERİ ALINDI + KORSAN BOMBA DOLUMU (kullanıcı, 2026-11-14, son oyun analizi sonrası): Hafif Makineli sahne oranı 0,55 -> 0,40 (tek silah takım hasarının ~%23'üydü); Korsan E Saatli Bomba yük dolumu 10 -> 7 sn (KORSAN_BOMB_RECHARGE_TIME). 170: SİLAH PARÇACIĞI ŞANSTAN ETKİLENMEZ (kullanıcı, 2026-11-14): sıradan yaratıkta sabit %0,5 (eskiden şans x1,05/puan: 20 şansta %1), elit 1 / boss 5 aynı (enemy.gd weapon_shard_count şans parametresi kalktı). 169: ÜÇ KARDEŞ (2026-11-14): ana harita K10 = Kılıç / Ok / Büyü Kardeş birlikte (kardeş başına can 140.000 / kalkan 180.000, toplam 420.000 / 540.000; biri ölünce kalanlar öfkelenir: hasar +%25, hız +%15, yetenek sıklığı +%30, kalkan +%35, ölenin imza yeteneği), Wendigo ana haritadan çıktı (kardes_boss.gd). 168: BOSS DAĞITIMI + 2 YENİ BOSS (madde 682, 2026-11-14): Kara Bataklık K5 Zehirli Gonca (Balkabağı yerine), Altın Kumlar K10 Medusa (Uçan Şeytan yerine), Batık Nekropol K5 Balkabağı + K10 Uçan Şeytan, Ayaz Dağı K10 Wendigo; Balkabağı / Uçan Şeytan özel saldırıları yuva hasar çarpanına bağlandı. 167: DENGE TURU (2026-11-14, docs/balans/denge_plani_2026-11-14.md): Tırpan/Balyoz/Gökkuşağı kırpıldı; Zehir/Yin Yang/Yıldırım/Pompalı/Kalkan/Arcane/Dinamit güçlendi; Buz Asası destek silahı (1,0 sn, %30 yavaşlatma); Kirpi/Peri/Minik Cadı/Köpek pet ayarları; Adc bekleme 120 -> 75, Savaş Şevki büyüyen eşik + asist; koşu kaydına "spirit" alanı. 166: KARAKTERE ÖZEL BAŞLANGIÇ STATI (kullanıcı seçimi, 2026-11-14; Characters.SIGNATURE_STATS, madde 677) - her karakter bir Ruh Mağazası statıyla başlar (Talon ücretsiz karıştırma, Oakley toplama +%40, Matthew kritik +%5, Büyücü kalkan yen. +1,8, Assasin kritik hasar +%12, Şovalye kalkan +%12, Elara saldırı hızı +%10, Korsan indirim %5, Melek iyileştirme +%8, Necro kalkan delme +%6, Shaman evrim karıştırma +1, Vampir can çalma +%6, Hadime dirilme +1, Cadı şans +8). 165: KARAKTER BAŞINA SALDIRI HIZI BONUSU KALDIRILDI (kullanıcı, 2026-11-14: "-% stat olmadan") - Characters.BASE_STATS "atk" alanı silindi, herkes fire_rate_mult 1,0 ile başlar (eski: Büyücü Kız -10, Hadime -5, Assasin/Elara +10); seçim ekranlarında Saldırı Hızı satırı yok. 164: PASİF ALTIN geri geldi (kullanıcı, 2026-11-14): oyun saati aktığı sürece 2 sn'de 1 altın, sessiz (GameManager.PASSIVE_GOLD_*). 163: GÖREV ALTIN ÖDÜLLERİ x2,5 (kullanıcı, 2026-11-14; x3 fazla geldi; world_event_manager.gd *_REWARD_GOLD: Bayrak 120 -> 300, Topla / Kaçan Hazine 150 -> 375, Konvoy 180 -> 450, Alan / Yuva / Işık 200 -> 500, Ağaç / Ritüel 220 -> 550, Kopya 250 -> 625). 162: KALKAN silahı (madde 671) - Siper kalkan doldurma 1 -> 6 / düşman, darbe sınırı 3 -> 18 (Kalın Siper 10 / 30, Taşan Siper havuzu 15 -> 40), darbe hasarı %125 -> %150 SG (kullanıcı: "kalkan vermiyor ve çok zayıf"; azami kalkan ~150 iken darbe başına 1-3 görünmezdi). 161: MAKİNELİ mermi hasarı %40 -> %55 SG (kullanıcı: "hâlâ çok zayıf", hızlanma değil oran; madde 653). 160: YARATIK ALTINI +%15 (KillGold.INCOME_MULT) + normal yaratık payları havuzda birikip MIN_COIN=15 değerinde TEK altın olarak düşer (yerde az ama dolgun altın). 159: OAKLEY R Hayat Ağacı: gölge alanı 169x84,5 -> 350x175 (görüş genişliği), 12 -> 20 sn, kök dalgası 2 -> 1 sn / 3 -> 4 hedef / sabitleme 4 -> 6 sn / menzil 260 -> 390 (kullanıcı: "çok zayıf, etki alanı kısa"; madde 655). 158: MAKİNELİ mermi hasarı %26 -> %40 SG (kullanıcı: "çok zayıf, çok az vuruyor"; madde 653). 157: MAKİNELİ (yeni silah, hızlanan 30 mermilik şarjör, Kızışan Namlu; madde 652). 156: Ateş Asası flamethrower alanı (koni -> alevin şekli, menzil 140 -> 160), Kavurucu Uç + Isınan Nefes (madde 639). 155: OYNAYIŞ PROFİLİ öneri ağırlığı (madde 637) - level pazarı + level kartları abanılan stat / silah ailesi / en çok hasar veren silahın geliştirmesini en çok x1,6 çeker, kayıtta "affinity". 154: TOPLAYICI ruhanisi (madde 625) - pasif: XP menzili +%40 (2v2 +%20), 60 sn (2v2 90) görüşteki XP kendine çekilir, çekilende XP bonusu yok. 153: 153: MATTHEW R PATLAMASI (madde 356 ek) - kritik yalnız SG x %400 kısmına biner (çift kritik kalktı), emilen pay %50 -> %25 (`MatthewLightning.BURST_ABSORB_RATIO`, `burst_damage(.., crit_mult)`). 152:HARİTA ANAHTARLARI (madde 605) - K5 / K10 bossu haritanın anahtarını düşürür (1 / 2), 5 karakter + 5 evcil Ruh Kıymığı'na ek anahtar ister (`GameManager.KEYS_PER_BOSS`, `MetaProgress.KEY_COSTS`); kayıtta `keys` alanı. 151: HARİTA İÇERİĞİ Aşama 1 (madde 597) - oyun 10 kademe (eskiden 15 + Final), Kademe 5 + 10'da boss (K10 bossu ölünce zafer), ana harita yaratık tablosu 10 kademeye indi, elit yalnız çift kademede (hesaplanan taban P = kademe + 2), boss can/kalkan/hasar yuva tablosu, sonsuz mod ölçeği 11'den başlar; kayda harita kimliği ("map") + boss dövüş süreleri ("boss_fights"). 150: İblis kademe yetenekleri - iblis2 Kor Yağmuru (hedef noktasına inen kor topu %110 + yanma), iblis3 Alev Küreleri (3 küre x %55 ateş topu), iblis1 aynı (enemy_abilities.gd EMBER/ORBS, madde 597). 149: Kara Bataklık suyunda yürüyen (uçmayan) oyuncunun toplam hareket hızı x0,75 (player.gd WADE_MOVE_MULT, madde 596). 148: ŞANS dengesi - şans kartı 1,5 -> 3 (kademe 1; 3/3,9/4,8/5,7, kart artık yazdığını veriyor), kademe ağırlığına sayılan şans en çok 20 (TierSystem.TIER_LUCK_CAP; yaratık düşme çarpanları sınırsız kaldı), Papağan +10 / Cadı pasifi aynı (madde 595). 147: İyileştirme ve Kalkan Gücü artık Melek Q/E KENDİ payına, Şovalye Q kalkan yenilenmesine ve Oakley çiçeğine de işler (eskiden atlıyordu). 146: Çakram özelliği Çifte Dönüş -> SEKEN ÇELİK (çarptığı düşmandan 100 birim içindeki başka düşmana sekme, sekmede %40; final Çelik Değirmen: dönüş noktasında 2,5 sn kopya, 32 birim, 0,3 sn'de %15 SG; madde 591). 145: Zehir Asası özelliği Bulaşıcı Salgı -> SIÇRAYAN ZEHİR (zehirli düşman ölünce cesetten 110 birim içindeki en yakın düşmana damla: %50 SG + zehir, zincir en çok 3 sıçrama; ölüm bulaşması kalktı; weapon_traits/sicrayan_zehir.gd, madde 592). 143: yaratık yakın dövüş hasarı saldırı klibinin VURUŞ KARESİNDE iner (eskiden saldırı başında; kurulma 0,2-0,4 sn, sürekli temasta vuruş aralığı/DPS aynı, ilk vuruş kaçılabilir), uzun klipler vuruş aralığına sığacak kadar hızlanır (creature_attack_timing.gd, madde 571). 142: Büyücü "Arcane Patlama" (E1) patlama yarıçapı 75 -> 52,5 dünya (x0,7; player.gd EVO_BUYUCU_ARCANE_BLAST_RADIUS, madde 563). 141: Büyücü Arcane Lanet daha yavaş seker ve hasar göz hedefe VARINCA (göz 750 -> 600 dünya/sn, varıştan sonra 0,10 sn; eskiden göz kalkarken vurup 0,14 sn'de bir sekiyordu) - hasar/oran aynı, zamanlama değişti (madde 563). 140: menzilli atış + sürekli ışın (Yıldırım/Gökkuşağı) namlunun BAKTIĞI yönde, ikon hedefe dönene kadar boşa gider / yolundaki yaratığa vurur, dönüş hızı 300 derece/sn (madde 549). 139: Arbalet özelliği Zincir Cıvata -> Balista (her 4. atışta dev balista oku, %150 SG alan; madde 553). 138: Gökkuşağı Asası IŞIK SAÇILMASI - her tikte vurulanın 60 px içindeki en yakın 4 düşmana tik hasarının %50si (weapon.gd _apply_beam_splash) + final Gökkuşağı Mızrağı menzil 185 yerine görüş elipsinin kenarı (~340), delme yarıçapı 20 -> 23 (madde 551). 137: karıştırma + diriltme bedeli de Para/kalıcı indirime tabi (madde 545). 136:ŞOVALYE R KUBBESİ MENZİLLİ ATIŞLARI EMER (madde 542): yaratık mermisi/kemik/ateş topu/İblis ateş topu/boss büyüsü/solucan asidi kubbeye çarpınca artık kalkana hasar işler (eskiden hasarsız siliniyordu; yakın dövüşçü vuruşuyla aynı yol, kalkana %8), Röntgen lazeri kubbenin kenarında bitince kalkana x2 hasar (player.gd ENEMY_LASER_SHIELD_MULT) - yalnız host/tek oyunculu yetkili kopya (PaladinDome.absorb_ranged_hit) (2026-11-09). 135: "Dükkan" ruhani yeteneği silindi (madde 541, 7 ruhani yetenek kaldı). 134: yeni efsanevi eşya Kraliçe Andrea'nın Kitabı (40 SG, %20 bekleme azaltma, Q/E/R hasarı +%30; enemy.gd take_damage) (2026-11-09). 133: Talon dengesi (4 kişilik K13 oyununda hasarın %71'i Talon'dan geldi) - E Silah Salvosu sırasında silah hasarı -%25 geri geldi (TalonFormationMath.SALVO_DAMAGE_PENALTY) + E beklemesi 15 -> 20 sn (player.gd SKILL_TIMING[36]) + pasif yük başına saldırı gücü %6 -> %5 (TALON_PASSIVE_ATK_PER_STACK, en fazla +%25) (2026-11-09). 132: Ruhani Yetenek Adc can emme %1 -> %2 (spiritual_skills.gd ADC_LIFESTEAL) + Talon Q evrimi Kalkan Hamlesi isabet başına eksik kalkanın %3'ü -> %5'i (player.gd TALON_DASH_SHIELD_REFILL_PERCENT) + Talon Q sonrası 3 ani atış hedef yokken boşa gitmez, hedef gelene kadar saklanır (weapon.gd fire_burst) + Talon E'de yakın dövüş vuruşu zincirin ucunda (kısa hat; eskiden menzil boyu ışın) (madde 537) (2026-11-09). 131: evciller - Hayalet örtüsü 5 -> 8 sn, bekleme 90 -> 80 sn; Minik Cadı bekleme 120 -> 90 sn (pet_catalog.gd, madde 513) (2026-11-09). 130: yeni evciller Minik Cadı (+%5 saldırı gücü, ulti büyüsü 8 sn +%15 can/hasar/boy/menzil, 120 sn) + Hayalet (+%5 sıvışma, can %25 altında 5 sn görünmez + dokunulmaz, 90 sn) - pet_catalog.gd, madde 509 (2026-11-09). 129: YARATIK TAVANI 105 -> 120, ek oyuncu başı +30 -> +45, sıradan yaratık ek oyuncu can/kalkan bonusu +0,10 -> +0,05 (enemy_spawner.gd) (2026-11-09). 128: ## 128: YETENEK KULLANINCA KALKAN YENİLENME YAVAŞLAMASI %50 -> %20, süre hasar gecikmesi yerine sabit 5 sn (player.gd ABILITY_SLOW_MULT/DURATION) (2026-11-08). 127: TAKAS + SİLAH TÜRÜ level kartları NERF (madde 498, level_special_cards.gd DEFS): kazanç ~-%30..-%50 (Kan Anlaşması x3 -> x1,5, Demir Kabuk x2 -> x1,5, Çılgın Tetik/Adrenalin %9 -> %7...), bedel ~-%20..-%35. 126: 4 YENİ GÖREV (madde 496): Yuvaları Kapat (200 altın), Ritüeli Boz (220; başarısızlıkta elit + 8 yaratık - ceza eliti garanti elit sandık / elit parçacığı VERMEZ), Kaçan Hazine (150 + vurdukça 8 x 12 yerde altın), Gezici Işık (200; karanlıkta azami canın %3'ü/sn, saniyede bir tik, satıcı güvenli alanında yok) - görev havuzu 6 -> 10 (eski görevler daha seyrek), zindan haritalarında da görevler (Konvoy/Ağaç hariç); görev hedefleri yaratık tavanına sayılmaz, menüdeki (ruh hâli) oyuncu bayrak/ışık/yuva için sayılmaz (2026-11-08). 125: 11 YENİ EŞYA (madde 486, Yeni_Esyalar.zip): 7 epik (Vampir Dişleri, Ürkek Yürek, Kan Damlası Kolyesi, Kaçkının Çizmeleri, Haydut Kesesi, Gladyatör Eldivenleri, Avcı Okluğu) + 4 efsanevi (Kan Kapanı, Haydut Kralının Tacı, Barbar Kralın Miğferi, Gök Kartalın Kanatları), Kemik Kolye pasifi; yeni altın/can/kritik kaynakları (2026-11-08). 124: ANA HARİTADAN üç zindan (kapılar, kaynak/sunak/sandık) + güney bataklık biyomu (Sisli Sazlık) kaldırıldı (madde 463); 123: RUH MAĞAZASI CAN geliştirmesi seviye başı +5 -> +7 (15 seviyede azami +75 -> +105 can; fiyat aynı, madde 457) (2026-11-08). 122: RUH MAĞAZASI SIFIRLAMA ÜCRETİ %70 azaldı: harcananın %15'i (en az 20) -> %4,5'i (en az 6), `meta_upgrades.gd RESET_FEE_*` (2026-11-08). 121: RUH MAĞAZASI CAN YENİLENMESİ + CAN ÇALMA GELİŞTİRMELERİ güçlendi (madde 457): Can Yenilenmesi seviye başı +0,5 -> +1,2 (10 seviyede 5 -> 12 / 5 sn), Can Çalma seviye başı %0,2 -> %1,5 (10 seviyede %2 -> %15); fiyatlar aynı (2026-11-08). 120: SILAHLAR ŞOVALYE KUBBESİNDEN BAĞIMSIZ (madde 455): kubbedeki oyuncuların (Şovalye dahil) silahları kenar halkasına dizilmez, kendi slotundan ateş eder; Talon E "kubbe girdabı" kalktı (kubbede de kendi çemberi, normal salvo +%400) (2026-11-08). 119: POMPALI TÜFEK yeniden ayar (madde 448): saçma %25 -> %34 SG, menzil 240 -> 330, koni 24 -> 14 derece ortaya yoğun, saçma isabet yarıçapı 1,5 -> 4,5 dünya px (yakında 6 saçma %204, orta 4 saçma %136, uzak 2 saçma %68), 5 fişeklik pompa (dakikadaki atış aynı) (2026-11-07). 118: YENİ SİLAH POMPALI TÜFEK (madde 448; menzilli, menzil 240, ateş hızı 1,3 sn, her atış 6 saçma x %25 SG koni şeklinde - dibinde toplam %150, uzakta çoğu ıskalar) + özellik Dip Atış (4 geliştirme + Kasırga Yükü finali) (2026-11-07). 117: YIN YANG KITABI kalkan alicisi artik kitabin kendi menzilinde (attack_range, eskiden sinirsiz). 116: SALDIRI HIZI TAVANI %450 -> %600 (aralık >= 1/7, taşma dönüşümü 0,5 saldırı gücü/% aynı) + ÇILGIN TETİK ve ADRENALİN kartı kazancı %12 -> %9 (kademe 1-4 hız: +%13,6/18,5/23,8/29,5 -> +%9,9/13/17/20,5; kademe 4 eskiden Ninja'nın El Kitabı'nın %30'una eşitti; madde 436) (2026-11-07). 115: SIRADAN YARATIK CAN/KALKAN ek oyuncu başı +%50 -> +%60 (2/3/4/5 oyuncu: x1,6/2,2/2,8/3,4; bosslar +%50 aynı; tavan düşüşünü dengelemek için, madde 435) (2026-11-07). 114: YARATIK TAVANI ek oyuncu başı +50 -> +30 (1/2/3/4/5 oyuncu: 105/135/165/195/225; tek oyuncu aynı; savaş görsel karmaşası, madde 435) (2026-11-07). 113: LEVEL PAZARI AYRI EKRAN (madde 432): kart seçilince kart ekranı kapanır, pazar seviye kuyruğunun SONUNDA bir kez açılır (alınabilecek bir şey yoksa hiç açılmaz); iki bölüm: 6 eşya (silah, mana kalkanı türü, eşya) + HER ZAMAN 3 geliştirme (silah geliştirme, kalkan geliştirmesi; eskiden 6 ortak yuvadan pay alıyordu), tek karıştırma, KAYDET (karıştırma ve sonraki seviyede kalır) + YASAKLA (koşu başına 3), çok oyunculuda pazar süresi en az 25 sn; fiyatlar aynı (2026-11-06). 112: seyyar satıcı geri açıldı, ziyaret arası 60 -> 120 sn + ilk ziyaret 30-90 -> 60-180 sn (spawn %50 yavaş, madde 431). 111: Assasin R (Gölge Hücumu) bekleme 10 -> 18 sn, en fazla 20 -> 15 çarpış, hasar %300 -> %450 SG (madde 430). 110: KUZEY DERİN ORMANI KALDIRILDI (madde 407): Kadim Kara Orman (kuzeybatı dahil) haritadan çıktı -> madde 395'in kuzey kuralı (ek doğuş hattı + tavan x1,4 + 1-2 kademe ileriden yaratık) KAPALI, kuzeyde doğuş her yerdeki gibi (2026-11-06). 109: 5 YENİ TAKAS KARTI (madde 401): Adrenalin (+%12 saldırı hızı / -20 can), Sabit Nişan (+%9 kritik oran / -%6 hız), Cellat (+%18 kritik hasar / -%8 mana kalkanı), Hayalet Pelerin (+%7 sıvışma / -15 can), Hafif Kuşanım (+%10 hız / -%10 mana kalkanı); özel kart havuzu 8 -> 13 (kazanç kademeyle x1,3, bedel x1,15) (2026-11-06). 108: DÜZ LEVEL KARTLARI BEDELSİZ (madde 398): 15 düz stat kartı (Hız, Can, Saldırı Gücü, Saldırı Hızı...) madde 379'daki bedellerini kaybetti (kazanç aynı, net güç eski haline ~%25-35 yükseldi); bedel yalnız büyük avantajlı kartlarda kaldı = 6 takas (Cam Top...) + 2 silah türü (2026-11-06). 107: CADI DUMANI saniyede 3 TIK (madde 397): ayni saniyelik hasar (SG x1,2), her tik %40 - isabet/kritik sayilari 3 katina cikar, can calma sansi tik suresiyle olceklenir (saniyelik beklenti ayni); 106: DERİN ORMAN KUZEY TEHLİKELİ (madde 395): Kadim Kara Orman'daki (kuzeybatı dahil) oyuncu için ek doğuş hattı (aynı aralık, tek oyuncuda x2 doğuş, bu hat tavanın x1,4'üne kadar) + orada doğan sıradan yaratıklar 1 kademe (%30 2 kademe) ilerisinin listesi ve statıyla (en çok Kademe 15; elit değişmez) (2026-11-06). 105: SEYYAR SATICI + DEMİRCİ GEÇİCİ OYUNDAN KALDIRILDI (madde 389): satıcı hiç gelmez, demirci binası/dükkanı/NPC'si yok (scripts/shops_flag.gd), silah/eşya alımı yalnız level pazarından (2026-10-28). 104: YARATIK ALTINI YİNE YERDE (madde 384): ölen yaratığın altını (miktar hesabı aynı, gelir değişmez) karaktere otomatik gitmez, rastgele yere düşer ve toplama mesafesiyle XP gibi toplanır (toplayana +N yazısı + ses); toplayan alır, asist/takım payı bölüşümü pasif (KillGold.GROUND_DROPS); 1. seviye slime (sıçrama) ve 1. seviye iskelet (kemik atışı) yeteneksiz (2026-10-24). 103: İKİ YENİ LEVEL KARTI (madde 380): Kalkan Yenilenmesi (kademe 1-4: +0,8/1,2/1,6/2,0 mana kalkanı/sn, bedel -%1,5 hız) + İyileştirme Gücü (+%2/3/4/5 sağlanan can/kalkan, bedel -%2 saldırı hızı); havuz 13 -> 15 düz kart (2026-10-24). 102: LEVEL KARTLARINDA ÖDÜL/CEZA (madde 379): 13 düz stat kartı kazancı aynı + başka statta bedel (Can -%1,5 hız, Saldırı Gücü -%2 saldırı hızı, Saldırı Hızı -6 can, Hız -%2 kalkan...), silah türü kartları da bedelli (Yakın Dövüş -%5 hız, Nişancılık -12 can); bedel statı zeminde olan oyuncuya o kart çıkmaz (2026-10-24). 101: ZİNDANLAR (madde 373): üç zindan (Kemik Mahzeni / Et Kuyusu / Boynuzlu Kapı) + kademe +1..+2 sakinler, avcı, tuzaklar (oyuncuya azami canın %14'ü), kişisel zindan kaynakları (toplama 1-2) + SUNAK alımları (Ruh Akışı / Kemik Zırhı / Kan İksiri / Kızıl Tentür / Kristal Parçacık / Işık Hızı kartları, her alımda +2 bedel) + zindan sandıkları (kalp odası elit) (2026-10-23). 100: TAKAS KARTLARI: Kan Anlaşması %2/2,5/3/4 -> %6/12/18/24, Demir Kabuk 40/52/64/76 -> 40/70/100/140 (kazanç düz kartın kademe tablosunun x3 / x2'si; madde 369, 2026-10-23). 99: LEVEL KARTLARI: her turda 1 ÖZEL kart (6 takas: Cam Top/Demir Kabuk/Rüzgâr Ayakları/Çılgın Tetik/Kan Anlaşması/Dev Kalkan + 2 silah türü: Yakın Dövüş Ustalığı/Nişancılık %15) + YARATIKLAR: iskelet kemik atar, zombi atılır, slime sıçrar, Kademe 1 rosterine iskelet eklendi (madde 367/368, 2026-10-23). 98: SHAMAN Q (Saldırı Totemi): bekleme 45 -> 20 sn (yük başına) + totemin etrafındaki alan hasarı (saniyede %20 SG) KALDIRILDI - bug, alan hasarı yalnız Kalkan Totemi'nde (2026-10-21) ## 97: MATTHEW R YILDIRIM KALKANI PATLAMASI (madde 356): sabit 60 hasar -> saldırı gücünün %400'ü + kalkanın emdiği hasarın %50'si (emilen en çok kapasite kadar), artık süre dolunca da patlar (eskiden yalnız hasarla kırılınca) (2026-10-21) ## 96: OAKLEY YETENEK EVRİMLERİ (madde 348; kartlar önceden yoktu): Q Arı Sürüsü (bekleme -%25, sokma aralığı 1 -> 0,7 sn, halka x1,3 + 3 sn, zehirle ölende %10 çiçek (en çok 3), final Salgın Zehir 150 px), E Sarmaşıklar (bekleme -%25, hasar %60 -> %90, 3 -> 5 sarmaşık, sabitleme 4 -> 6 sn + boss yavaşlatma %30 -> %50, final Kök Hapishanesi +%25 hasar), R Hayat Ağacı (12 -> 16 sn + alan x1,25, meyve x1,4 + 6 çiçek, final Kadim Diriliş: gölgede yere düşen dost %50 canla kalkar) (2026-10-21) ## 95: SİLAH ÜSTÜ GÜÇ SINIRLARI (madde 346; analiz: 49 dk koşuda Matthew 44.681 altın / 67 eşya, Elara %498 saldırı hızı): AYNI PARÇADAN en fazla 6 kopya (satıcı + sandık; fiyat tavanı x2 yetmedi); CANAVARLAŞTIRMA ÖZÜTÜ %2 mevcut can hasarının 40 tavanı bosslarla birlikte ELİTLERE de; ZAMANBÜKENİN ELDİVENİ ve Elara AKIŞTA KAL bekleme azaltması vuruş başına değil en çok 0,25 sn'de bir (saniyede 4); SALDIRI HIZI TAVANI %600 -> %450 (aşan kısım 0,5 saldırı gücü/% aynı); kalkan delme: isabet başına toplam tavan zaten %40 (weapon.gd SHIELD_PEN_CAP), stat panelleri artık ham %96 yerine etkin değeri gösterir (2026-10-20) ## 94: SİLAH DENGE TURU (madde 345; kayıtlar + model: Topuz/Pençe kalabalıkta ~7-8 saldırı gücü/sn, Tüftüf/Yin Yang/Yay ~0,6-0,8): TOPUZ alan payı %50 -> %35; PENÇE alandaki diğer yaratıkların kanaması %30 -> %20/sn (ana hedef %30); ARBALET sersemlik kilidi kırıcı (aynı yaratık sersemlik bitince sersemlik süresi kadar yeniden sersemletilemez, final en çok %50 sersem); TÜFTÜF oran %100 -> %160 + menzil 150 -> 180; YAY oran %64 -> %85; BIÇAK %123 -> %154; KALKAN ve YIN YANG %100 -> %125 (2026-10-20) ## 93: YİN YANG KİTABI yavaşlatması GERİ ALINDI (kullanıcı: "çok güçsüz oldu") - aralık 2,29 -> 1,71 sn (fire_rate 1,6 -> 1,2), saldırı hızı bonusları tam işler; hedef yokken de aynı aralıkla yalnız ak küre kalkan taşır (YinYangBook.idle_shot) (2026-10-20, madde 334); 92: KALKAN yavaşlatması GERİ ALINDI - aralık tekrar 1,59 sn (fire_rate 1,6 -> 1,1111), saldırı hızı bonusları kalkana yine TAM işler; hasar %100 KALDI (kullanıcı onayı; saniyede hasar ilk sürümün x1,25'i), Ağır Kenar %130, Yıkılmaz Duvar %150 (2026-10-20, madde 342); 91: KALKAN yavaşladı - aralık 1,59 -> 2,29 sn (fire_rate 1,1111 -> 1,6), saldırı hızı bonusları kalkana YARI oranda işler (demirci kademesi tam; weapon.gd KALKAN_HASTE_EFFECT 0,5), hasar %80 -> %100 (saniyede ~%13 az), Siper Ağır Kenar %100 -> %130, Yıkılmaz Duvar %150 (2026-10-20, madde 340); 90: YENİ SİLAH YİN YANG KİTABI (menzilli tek hedef %100 saldırı gücü, aralık 1,6 / 0,7 = 2,3 sn + saldırı hızı bonusları yarı oranda (Kalkan kuralı), menzil 170; isabet başına %10 saldırı gücü mana kalkanı MENZİLSİZ en boş oyuncuya) + özellik Denge (Yin/Yang, Kara Mühür, Tai Chi Mührü) (2026-10-20, madde 334); 89: YENİ SİLAH KALKAN (yakın dövüş, menzil 110, geniş darbe: önündeki herkese %80 saldırı gücü + 45 px itme, bosslar itilmez) + özellik Siper (darbe başına vurulan düşman başına 1 sabit mana kalkanı, en fazla 3; elit/boss 2 sayılır; yalnız sahibine; 4 geliştirme + Yıkılmaz Duvar finali) (2026-10-20, madde 338); 88: AEGİS'İN SONSUZ MUHAFIZI kalkan yenilenmesi saniyede azami kalkanın %0,5'i -> %1'i (`ITEM_AEGIS_PER_SEC` 0.005 -> 0.01, 2026-10-20); 87: CADI Q DUMANI her yönde DİKEY bulut (24x22; yan yürüyüşte eskiden yatay 32x17, alan aynı) + hızlanınca 26 birimde bir bulut (boşluk kalmaz; en sık 0,1 sn) (2026-10-20); 86: GÖKKUŞAĞI ASASI ışını ~2 kat geniş (yarı genişlik 3 -> 6, final 3,8 -> 8; final delen ışının isabet yarıçapı 14 -> 20 px, hattaki daha fazla yaratığı vurur; temelde tek hedef, sayı aynı) (2026-10-20); 85: CADI R yeni iksir KALKAN İKSİRİ (6. iksir, rastgele havuz 5 -> 6; üstündeki müttefiklere saniyede saldırı gücünün %25'i kadar mana kalkanı) (2026-10-20); 84: GÜVENLİ ALANDA PASİFLER + EVCİL HAYVANLAR da durur (Melek/Oakley/Matthew/Talon pasifi, öldürme pasifleri, Kirpi/Kelebek/Peri/Papağan/köpek, totem, Necro kafatası; demirci dahil) (2026-10-20); 83: KORUMA ÜCRETİ KALDIRILDI + GÜVENLİ ALANDA ZAMAN DONAR (satıcı koruma bölgesi / demirci: can-kalkan yenilenmez, Q/E/R/ruhani/eşya beklemesi ilerlemez) + ÖLÜYKEN yetenek beklemeleri dolar; 82: EV ONARIMI yarıya - kimse içeride değilken dışarıda savaşılırken sn'de 0,5 -> 0,25 (sıfırdan tam 20 dk, yıkıktan açılış 8 dk); BABAANNE ÇORBASI artık yalnız girişte değil, içerideki canı %90 altı + beklemesi dolmuş oyuncuya 2 sn'de bir bakılarak getirilir (vazgeçme 9 -> 16 sn, 15 sn sonra yeniden dener; miktar/bekleme aynı) (2026-10-19). 80: PENÇE + GÖKKUŞAĞI ASASI buff: Pençe doğrudan hasar %145 -> %189 SG, Kanlı Pençe kanaması %20 -> %30 SG/sn; Gökkuşağı Asası saniyede %150 -> %220 SG, menzil 168 -> 185 (2026-10-19). 79: Agaci Koru agaci daha seri atar - kristal mermisi 0,8 -> 0,45 sn, sihirli atis 3 -> 1,8 sn (sarj 0,45 -> 0,35), vurus basi hasar ayni (2026-10-19). 78: KORUMA ÜCRETİ (madde 314): seyyar satıcıda ve demircide 10 sn'den uzun kalan oyuncudan her 5 sn'de bir mevcut altının %2'si (en az 1) kesilir, ödeyemeyen (altın 0) dükkandan atılır ve altını olana dek giremez; yeni altın gideri (2026-10-19). 77: EV KUŞATMASI + AÇILIŞ (madde 313): oyun evde 9 sn huzur + 30 sn geri sayımla başlar (yaratık doğuşu ve oyun saati geri sayım bitince); ev canı 300, evde 10 sn'den uzun kalınınca sn'de 1 azalır (5 dk), kimse içeride değilken dışarıda savaşılırken sn'de 0,5 onarılır, 0'da yıkılır (herkes dışarı atılır, %40 onarılınca açılır); babaanne dışarıda savaşamaz, can 100, yaratıklar ona saldırır, ölürse kalıcı (çorba biter). 76: BABAANNE ÇORBASI (madde 310): cozy evdeki babaanne içeri giren oyuncuya, canı %90'ın altındaysa yanına gidip bir kâse çorba verir = azami canın %30'u (heal kaynağı "babaanne", güçlendirmesiz), oyuncu başına 4 dk'da bir; yeni can kaynağı (2026-10-19). 75: TAKIM PAYI (madde 308): her yaratık öldürmesinin altınının %20'si ölen yaratığın 700 px yakınındaki canlı (düşmemiş) oyunculara EŞİT bölünür (Assist.team_share, öldürenin eşit payı onda kalır, kalan %80 hasar/asist kuralıyla; 1 altına yetmeyen kesir birikir, başkalarına en çok toplamın yarısı); altın yazısı "TAKIM +N", balans kaydı gold_assist["team"]. 74: ALTIN ASİST + PARÇA FİYATI + SİSMİK DALGA (2026-10-19 maç analizi: takım hasarının %67'si / altının %71'i tek oyuncuda): asist altın eşiği 4 -> 2, öldüren alt sınırı %50 -> %40, 1 altına yetmeyen asist payı birikir (Assist.carry); aynı 1. kademe parçanın her sahip olunan kopyası fiyatı +%10 (en çok x2, Items.repeat_mult); Sismik Dalga yalnız merkeze en yakın 8 düşmana tam hasar, sonrakiler %35. 73: YENİ SİLAH MIZRAK (yakın dövüş, menzil 150, hattaki herkese %120 saldırı gücü - hedefin 80 px gerisine kadar) + özellik Cirit (her 4. saplamada 280 px fırlatma, yolundakilere %90; 4 geliştirme + Şişleyen Cirit finali) (2026-10-19, madde 305). ## 72: Kanlı Pençe can emmesi %3 -> %1 (Kan Emici %5 -> %2), final %1 -> %0,5 azami can, saniyelik sınırlar YOK (eski "saniyede bir kez" de kalktı; kurban başına tek ödül) + kanama tikleri genel can çalma zarı atmaz; Pençe hızlı vuruşta ana pozlar en az ~2 kare (görsel, denge dışı) (2026-10-19, madde 304). ## 71: yeni silah GÖKKUŞAĞI ASASI (saniyede %150 SG tek hedef ışın, 0,5 sn tik; özellik Göz Kamaştıran Işık: 3 sn tutunca 1,5 sn sersemletme, boss/elit 3 sn %20 az hasar; final delen ışın) (2026-10-19, madde 306). ## 70: demirci silah geliştirmesi final (kademe 5) sonrası SINIRSIZ güçlendirme: her biri +%10 taban hasar + kademe V saldırı hızının +%5'i, özel geliştirme yok; 150 + 50 x alınan altın + 3 parçacık (2026-10-19, madde 297). ## 69: Tabanca + Tüfek ŞARJÖRLÜ (6 / 5 mermi): şarjör içi atış aralığı x0,8, doldurma (N - (N-1)*0,8) x atış aralığı - dakikadaki atış sayısı aynı, ritim patlamalı; ek atışlar mermi yemez (2026-10-19, madde 296). ## 68: Kanlı Pençe can emme %6 -> %3 sadece ana hedef, Kan Emici +%2 aynı, final %3 -> %1 azami can (sn'de 1) + hız %30 -> %20; kanama ve taban hasar aynı (2026-10-19, madde 293). ## 67: Minotaur can/kalkan -%30 + savurmada 1 sn sersemlik, Banshee boy x0,7 hasar +%40 (atılış 336, çığlık 364), ek oyuncu başına yaratık +50, ulti dışı yetenek itmeleri bossu itmez (2026-10-19, madde 293). ## 66: Melek Q/E kendine giden pay: bir dosta gerçekten can/kalkan gidiyorsa %50, kimseye gitmiyorsa (yalnız kendine basıyorsa) %100 (eskiden hep %50) (2026-10-19). 65: Balkabağı Kafa minyonları (balkabak + yarasa) can ve kalkan x2 (kabak %70 -> %140, yarasa %30 -> %60) + HASAR x2 (balkabağı patlaması 40 -> 80, yarasa ısırığı çarpanı 2 -> 4; hız/ödül/kanama aynı) (2026-10-19). 63: Ruhların Maskesi orb pasifi: orb başına %1 geri döndü (0,5 -> 1) ama her orbun bonusu KENDİ 4 sn'sinde söner, yeni orb eskisini YENİLEMEZ (eskiden her orb tüm yığının süresini baştan başlatıyordu: ortalama bonus ~3,9 x orb/sn %, şimdi ~2 x orb/sn %) (2026-10-18). 62: Ruhların Maskesi (orb başına hız) EPİKTEN EFSANEVİYE: orb başına hız %1 -> %0,5, +%20 EXP (eskiden %10) ve +%5 hareket hızı, tarif = eski + Rüzgar Eldiveni + 2. Tecrübe Kitabı (1790); Ninja El Kitabı / Son Şans / Bilgenin Pusulası tarifleri açık parçalara çevrildi (fiyatlar aynı) (2026-10-18). 61: SONSUZ MOD baskısı + XP kaçağı (madde 269): sonsuzda kat başına bileşik yaratık can +%8 / hasar +%5, yaratık tavanı kat başına +3 (en çok +60), 3 katta bir yeni 6 bossluk dalga (dalga başına boss can/kalkan +%50, hasar +%25); seviye 60'tan sonra XP gereksinimi dikleşti (artış seviye başına +3 daha), toplam XP bonusu en çok +%100 (2026-10-18). 60: Oakley R Koruyucu Büyü -> HAYAT AĞACI (12 sn ağaç: gölgesindekilere sn'de %15 SG + %1 azami can, %8 SG mana kalkanı; 2 sn'de bir en yakın 3 yaratığa kök %40 SG + 4 sn sabitleme; açılışta itme; solunca 3 çiçek; bekleme 60) (2026-10-18). 59: Gece görüş yarıçapı artık daralmıyor (AtmosphereMath.NIGHT_VISION_MULT 0,75 -> 1,0; sis, mermi menzili, Korsan/Kirpi/Matthew menzilleri aynı yarıçapı okur) (2026-10-18). 58: Agaci Koru agaci can/kalkan geri eski (70/22, yedek 3000/800; rev 51 dususu iptal) + yeni SIHIRLI ATIS: 3 sn de bir kristalden sarjli kure, 56 px alan hasari (ort. yaratik cani x0,6) + agactan disa itis 90 px (boss 150 -> C++ x0,4 = 60 px), menzildeki boss oncelikli (2026-10-18). 57: Tüftüf Bulaşıcı Salgı patlaması (bulaşma yarıçapı + halka) %50 küçüldü (100 -> 50), zehir hasarı %6 -> %7. 56: Pençe güçlendirme - Kanlı Pençe kanaması saldırı gücünün %7'si -> %20'si/sn (tek yük, birikmez), can emme %4 -> %6 ve artık ilk vuruşta da (eskiden sadece zaten kanayan hedefte; alan payında %33), alan hasarı 60 -> 80 px; pençe hasarı artık atış anında değil temasta (0,145 / 0,235 sn, Kanca Çekiş) (2026-10-17). 55: Topuz silah özelliği Sismik Dalga'nın merkezi karakterden vuruş noktasına (ana hedef) taşındı; topuz hasarı artık atış anında değil başın yere indiği anda (0,27 sn) (2026-10-17). 54: demirci kademesi (efsun kademesi 1-5) silaha stat verir: kademe basina +%10 hasar, -%5 atis araligi (weapon.gd TIER_*). 53: 7 efsanevi esyaya (Sifa Feneri, Tanrinin Eli, Bilgenin Pusulasi, Ruzgar Yuruyen Cizmeleri, Kan Madalyonu, Ahenk Cevheri, Kiyamet Bicagi) alt parca tarifi verildi (artik sahip olunan parcalar tuketilip fiyattan dusulur); fiyat = bilesen toplami: Sifa 2300 -> 2320, Cizmeler 2400 -> 2410, Kiyamet 2600 -> 2520 (2026-10-17). 52: Yaratik tavani -%30 (150 -> 105, ek oyuncu basi +30 -> +21) ve TUM silahlarin saldiri hizi -%30 (GameManager.WEAPON_ATTACK_SPEED_MULT 0.7, weapon.gd _effective_fire_wait) (2026-10-17). 51: Agaci Koru gorevi suresi 50 -> 170 sn, agac can/kalkan ~%25 dusuk (HP_PER_ENEMY_HIT 70 -> 52, SHIELD_PER_ENEMY_HIT 22 -> 16, yedek 3000/800 -> 2250/600) (2026-10-17). 50: Sovalye R kalkan hasar azaltimi %95 -> %92 (PALADIN_ULTI_SHIELD_COST_MULT 0.05 -> 0.08). 49: Balkabagi boss ates topu 20 -> 30 (+%50). 48: Talon E (Silah Salvosu) -%40 hasar cezası kaldırıldı, Ayna Formu kopya başına saldırı gücü cezası %8 -> %4 (2026-10-17); 47: fareler (rat1-3) oyundan kalktı, yerlerine slime1 (Kademe 1-4, 6) + elit slime2; slime gecikmesi kapalı (2026-10-17); 46: Assasin R (Gölge Hücumu) bekleme 90 -> 10 sn, hedefler sadece KENDİ görüş alanında (eski 600 birim yarıçap), ulti başına en fazla 20 çarpış (eskiden 10 sn sınırsız, ~45) (2026-10-16); 45 (+ kayda gold_kill/gold_assist/sup_sent eklendi, rev aynı: sadece yeni alanlar): asist sadece öldürmeden önceki 8 sn içindeki hasar/destekle (eskiden %10+ hasar süresizdi), Şovalye E/R koruması da bitişten sonra 8 sn sayılır (2026-10-15); 44: ASİST sistemi - çok oyunculuda yaratık altını hasar/destek verenlerle paylaşılır (öldüren en az %50; toplam <4 altın bölünmez) (2026-10-15); 43: yaratık altını yere düşmez, öldürene anında verilir ve her ölümde garanti (en az 1; kademeye göre şans x ortalama, boss paylaşımlı, minyon şansa bağlı) (2026-10-15); 42: maden kazma altını 5 kat (bakır 1 -> 5, gri 2 -> 10 / vuruş) (2026-10-15); 41: Talon E Şovalye kubbesinde = kubbe girdabı: halkadaki HERKESİN silahı döner ve dışa ateş eder, +%200 (evrimle +%250) saldırı hızı, -%40 hasar; Koşan Salvo/Keskin Çember yarı (2026-10-15); 40: Şovalye R koruma alanı daire (yarıçap 126) -> 2:1 elips yatay 126, dikey 63 (alan yarıya indi; yaratıklar aşağıdan/yukarıdan çok daha yakına gelir) - izometrik kubbe (2026-10-14); 39: seviye başına can artışı 20/10 -> her seviye +15 (11+ dahil) (2026-10-14); 38: Melek pasifi can yerine mana kalkanı yeniliyor (oran aynı, saldırı gücünün %2'si/sn) (2026-10-14); 37: Kopyanı Öldür kopyası - can/kalkan x30, hız %80 ve kalkan yedeği SİLİNDİ (oyuncunun statları aynen); verdiği/aldığı hasar %50 azalmayla başlar, oyunda geçen her 20 sn'de %1 artar, en çok %95 (2026-10-14); 36: kalp yenilenmesi artık her kalp eksildiğinde işler (2+ kalp 8 dk, 1 kalp 6,5 dk, 0 kalp 5 dk; eskiden sadece 0 kalpte 5 dk) (2026-10-14); 35: kalkan orbu - yaratıklardan yemekle aynı oranda (%0,25, şansla artar) düşen yeni toplanabilir, azami kalkanın %15'i (%70) / %30'u (%30) (2026-10-14); 34: her epik eşyadan en fazla 1 (parçalar serbest), Matthew pasifi Yıldırım Hızı tavanı %30 -> %15 hareket hızı + toplam hareket hızının her %1'i = %0,5 saldırı hızı (eskiden birikimin kendisi = aynı oranda saldırı hızı) (2026-10-14); 33: level atlama Can kartı 15/24/30/38 -> 20/35/50/70 (2026-10-14); 32: kalkan türlerinin kendi yenilenme değeri x1,3 (eşya/yetenek kaynaklı yenilenme hariç) (2026-10-14); 31: sağ alt tehlikeli bölge - bekçi kampları 3 -> 7 (29 -> 106 bekçi), arkadaşlarını çağırmazlar (sadece görenler kovalar), %35-70 oranında 1-2 kademe ilerisinden yaratık (2026-10-14); 30: maden kazma - köşelerdeki madenlerde durunca otomatik kazma, vuruş başına altın (bakır 1, gri 2; yeni altın kaynağı), madenler 1,5 vuruş/karo dayanır (en az 8) ve 120 sn sonra yeniden doğar (2026-10-14); 29: her silahtan en fazla 1 (aynı silah ikinci kez alınamaz), silah hasarı x1,5 -> x1,0 (yakın dövüş ek x1,4 kaldı), Yay Üçlü Ok yan ok hasarı %80 -> %60 (+%20 -> +%15 geliştirme) (2026-10-14); 28: Cadı iksir alanı süresi 4 -> 6 sn, mermi menzili = görüş elipsi (oyuncu + yaratık mermileri), yaratık yakın dövüş menzili 26 -> 12 px + isabet toleransı 40 -> 20 px (2026-10-14); 27: Ruh Mağazası kalıcı geliştirmeleri (20 kalıcı stat; oyuncular artık her koşuya Ruh Kıymığıyla alınmış bonuslarla başlayabilir) (2026-10-13); 26: Elara pasifi saldırı hızı sınırı %50 -> %30 (30. seviyede dolar) (2026-10-13); 25: karakter başına başlangıç statları (Can/Hız/Saldırı Gücü/Saldırı Hızı, Characters.BASE_STATS; eskiden herkes 100/252/10/+0) (2026-10-13); 24: Cadı Q dumanı topuğun hemen arkasına iner (eskiden ~41 birim geride) + yukarı/aşağı yürürken dar-derin bulut 24x22 (yatay 32x17, alan aynı), 0,3 sn'de bir (2026-10-13); 21: eşya kaynaklı bekleme azaltma da %60 üst sınırında (eskiden sadece kartlar) (2026-10-13); 20: yaratık kalkan soğurması normal %30 -> %60 (Kademe 7'de tam), elit %80 (2026-10-13); 19: eşya/ruhani/evcil saldırı hızı havuzu hıza EKLENİR (aralık = 1/(1+toplam)); eskiden 1'den çıkarılıp yüzük yığınında katlanıyordu (2026-10-13); 18: evcil hayvan Kirpi (sana saldıran yaratık azami kalkanının %5'i kadar hasar alır; kalkan varken alınan hasar %5 az) (2026-10-13); 17: evcil hayvan Peri (can eksikken 6 sn'de bir saldırı gücünün %10'u kadar can) (2026-10-12); 16: evcil hayvan Kelebek Ruhu (+%10 saldırı hızı, ilk silah isabetine saldırı gücünün %20'si lazer) (2026-10-12); 15: Savaş Kalkanı savaşta (son 3 sn hasar) yenilenme x0,5 + geliştirme başına yenilenme +2 -> +1,5 (2026-10-12); 14: evcil hayvanlar (köpek: sahibin statlarıyla saldırır; papağan: altın toplar + 10 şans) (2026-10-12); 13: Korsan pasifi Altın Avcısı (öldürme başına 1 altın, 30 altın = +1 saldırı gücü; Papağan kalktı) (2026-10-12); 12: silah parçacığı düşme şansı %1 -> %0,5, eşya satış iadesi %70 -> %50 (2026-10-12); 11: Matthew rework - köpek yok, şimşek kiti (pasif Yıldırım Hızı, E Elektrik Topu, R köpeksiz) (2026-10-12); 10: Ejderha Nefesi menzil x1,5 / açı x1,25 (eskiden x2 / x1,5) (2026-10-12); 9: silah sınırı 3 + silah hasarı x1,5 (yakın dövüş x2,1) deneme (2026-10-12); 8: Şovalye pasifi Dirençli Duruş (%40 altı %20 az hasar; Dikenli Zırh kalktı) (2026-10-12); 7: Elara pasifi gerçek +%50 hız + taşma dışı, Tüfek delme hasarı %70 (2026-10-12); 6: yaratık hasarı x0,8 iptal + Balkabağı güçlendirme (2026-10-11)
const SCHEMA := 1
const DIR_PATH := "user://balans"
const FILE_NAME := "kosular.jsonl"
const ENV_PATH := "LILSLAYERS_BALANCE_PATH" ## testler/bot koşuları için dosya yolu (tam yol) - yoksa varsayılan
const MAX_FILE_BYTES := 4 * 1024 * 1024 ## aşılırsa eski dosya kosular_eski.jsonl'e taşınır (4 MB ~ binlerce koşu)
const MAX_RECORD_CHARS := 20000 ## host'a gelen kayıt sınırı (RPC güvenliği)
const MAX_KEYS := 80

static var _src: String = ""
static var _dealt: Dictionary = {} ## kaynak -> [hasar, isabet, kritik]
static var _taken: Dictionary = {} ## yaratık ailesi -> alınan hasar
static var _dealt_tier: Dictionary = {} ## kademe(int) -> verilen hasar
static var _taken_tier: Dictionary = {} ## kademe(int) -> alınan hasar
static var _tier_time: Dictionary = {} ## kademe(int) -> o kademeye ilk girilen koşu saniyesi
static var _killer: String = "" ## bize en son vuran kaynak ailesi (ölüm sebebi tahmini)
## 2026-10-12 (madde 105): ölüm zamanı, silah/eşya edinme zamanı. Edinme, her ~5 sn'de bir sahip olunanları bir önceki örnekle karşılaştırarak
## bulunur (silah/eşya ekleyen 6 yere kanca koymamak için); çözünürlük SAMPLE_INTERVAL.
const SAMPLE_INTERVAL := 5.0
const MAX_DOWNS := 12
static var _downs: Array = [] ## [[koşu sn, kademe], ...] yere düşüş + kalıcı ölüm sırasıyla
static var _death_t: float = -1.0 ## kalıcı ölümün koşu saniyesi (-1 = ölmedi)
static var _death_tier: int = 0
static var _got_weapons: Array = [] ## [[anahtar, koşu sn], ...] edinme sırasıyla
static var _got_items: Array = []
static var _seen_weapons: Dictionary = {} ## anahtar -> görülen adet
static var _seen_items: Dictionary = {}
static var _next_sample: float = 0.0
## 2026-10-15 (madde 168): altın ve ASİST kaydı. Alıcı makinede (KillGold.show_at) sayılır: öldürme altını [adet, altın], asist altını
## türüne göre (1 hasar / 2 destek / 3 ikisi) [adet, altın]; verdiğimiz destek bildirimi (NetworkManager.report_support) sayısı.
static var _gold_kill: Array = [0, 0]
static var _gold_assist: Dictionary = {} ## tür(int) -> [adet, altın]
static var _sup_sent: int = 0
static var _gain: Dictionary = {} ## kaynak -> [can, kalkan] (yetenek/pasifin KENDİNE ve arkadaşlara bastığı; oyun sonu + Shift ipucu için)
static var _prevented: Dictionary = {} ## kaynak -> engellenen hasar (evcil Kirpi'nin %5'i; evcil yuvası ipucu, damage_stats.gd pet_totals)
static var _util: Dictionary = {} ## kaynak -> {ölçü: miktar} (ör. "ally" = Şovalye E'nin dostlardan üstlendiği hasar; damage_stats.gd UTIL_LABELS)
static var _cc_until: Dictionary = {} ## "yaratık id|kaynak|tür" -> msec: aynı kontrolün tazelenmesi tekrar sayılmasın (on_cc)
static var _windows: Dictionary = {} ## açık etki penceresi: kaynak -> sadece silah isabetleri mi (set_window; on_hit "during"/"during_w" ekler)
static var _pet_drops: int = 0 ## Papağan'ın ağaçtan düşürdüğü eşya sayısı (korsan_parrot.gd _drop_loot)
## 2026-10-18 (madde 269): sonsuz kat kırılımı. kat -> [koşu sn, öldürme, takım seviyesi, verilen hasar, alınan hasar, saldırı gücü, azami can, saldırı hızı %, eşya sayısı]
## (katın BAŞLANGICINDAKİ toplamlar; kat başına oranı ardışık satırların farkı verir - bkz. layers alanı, main.gd _on_endless_layer_reached).
const MAX_LAYER_ROWS := 80
static var _layers: Dictionary = {}
## 2026-11-06 (madde 422): yaratık YETENEK hasarı (diken, lazer, ateş topu, asit...) temas hasarından ayrı anahtarla sayılır ("agac:thorns"):
## "ağaç en çok hasar veren aile" bulgusunun diken mi temas mı olduğu eskiden ayırt edilemiyordu. player.gd take_special_damage, take_damage
## çağrısını set_taken_kind(kind) ile sarar; on_taken okur. _killer (ölüm sebebi) yine yalın aile adı kalır.
static var _taken_kind: String = ""
## Koşunun başladığı duvar saati (Time.get_ticks_msec; reset() kurar). Kayıttaki "wall" - "time" farkı = açılış + seviye/sandık/duraklama
## ekranlarında geçen süre (get_tree().paused oyun saatini durdurur).
static var _wall_start_msec: int = 0
## Boss dövüşleri (madde 597, PLAN bölüm 5b kalibrasyon kaydı): boss kimliği -> [[doğuş sn (run_elapsed), ölüm sn ya da -1, takım boyu], ...].
## Her peer kendi gördüğü bosslar için tutar (host ve istemci aynı olayları görür). Yaşayan son kayıt ölünce kapanır; koşu bitince açık kalanlar -1 kalır.
static var _boss_fights: Dictionary = {}


## Oyun sonu ekranı için koşu sonu kopyası (end_run_reset kurar, reset siler).
static var _final_dealt: Dictionary = {}
static var _final_gain: Dictionary = {}
static var _final_prevented: Dictionary = {}
static var _final_util: Dictionary = {}


static func reset() -> void:
	_src = ""
	_final_dealt = {}
	_final_gain = {}
	_final_prevented = {}
	_final_util = {}
	_dealt.clear()
	_taken.clear()
	_dealt_tier.clear()
	_taken_tier.clear()
	_tier_time.clear()
	_killer = ""
	_downs.clear()
	_death_t = -1.0
	_death_tier = 0
	_got_weapons.clear()
	_got_items.clear()
	_seen_weapons.clear()
	_seen_items.clear()
	_next_sample = 0.0
	_gold_kill = [0, 0]
	_gold_assist.clear()
	_sup_sent = 0
	_gain.clear()
	_prevented.clear()
	_util.clear()
	_cc_until.clear()
	_windows.clear()
	_pet_drops = 0
	_layers.clear()
	_boss_fights.clear()
	_taken_kind = ""
	_wall_start_msec = Time.get_ticks_msec()


## ---- Etiketleme ----

## player.gd take_special_damage: hasarı alan yeteneğin türü ("thorns", "laser", "fireball", "acid"...); iş bitince "" ile temizlenir.
static func set_taken_kind(kind: String) -> void:
	_taken_kind = kind



static func tag(source: StringName) -> void:
	_src = String(source)


## Silahın shop_key'i (weapon.gd set_meta) -> "w:<key>". Geçersiz/anahtarsız silah etiketlemez ("diger" kalır).
static func tag_weapon(weapon: Variant) -> void: ## Variant: silahı satılmış/silinmiş merminin çağrısı tipli parametrede hata verirdi
	if weapon == null or (weapon is Object and not is_instance_valid(weapon)):
		_src = ""
		return
	if weapon != null and is_instance_valid(weapon) and weapon is Node and (weapon as Node).has_meta("shop_key"):
		_src = "w:" + str((weapon as Node).get_meta("shop_key"))
	else:
		_src = ""


## enemy.take_damage'ın EN BAŞINDA: etiketi okur ve siler (erken dönüşlerde sonraki isabete sızmasın).
static func take_src() -> String:
	var s: String = _src
	_src = ""
	return s


## ---- Toplama (dealer-side: enemy.take_damage / _take_dot_damage; player.take_damage) ----

static func on_hit(source: String, amount: float, is_crit: bool) -> void:
	if amount <= 0.0:
		return
	var key: String = source if source != "" else "diger"
	var row: Array = _dealt.get(key, [0.0, 0, 0])
	row[0] += amount
	row[1] += 1
	if is_crit:
		row[2] += 1
	_dealt[key] = row
	if not _windows.is_empty():
		for w in _windows:
			if bool(_windows[w]):
				if key.begins_with("w:"):
					on_util(w, "during_w", amount)
			else:
				on_util(w, "during", amount)
	var t: int = GameManager.run_max_tier
	_dealt_tier[t] = float(_dealt_tier.get(t, 0.0)) + amount
	_maybe_sample()


static func on_taken(amount: float, source: Node) -> void:
	if amount <= 0.0:
		return
	var fam: String = _family_of(source)
	var key: String = fam if _taken_kind == "" else "%s:%s" % [fam, _taken_kind]
	_taken[key] = float(_taken.get(key, 0.0)) + amount
	_killer = fam
	var t: int = GameManager.run_max_tier
	_taken_tier[t] = float(_taken_tier.get(t, 0.0)) + amount
	_maybe_sample()


## player.gd heal()/heal_shield()/_apply_*_to_ally: kaynağı BELİRTİLEN (yetenek/pasif) iyileştirme ve kalkan basmayı toplar.
## Kaynaksız (yemek, yenilenme, eşya...) çağrılar kaydedilmez - ekran yalnız yeteneklerin payını gösterir.
static func on_gain(source: String, heal_amount: float, shield_amount: float) -> void:
	if source == "" or (heal_amount <= 0.0 and shield_amount <= 0.0):
		return
	var row: Array = _gain.get(source, [0.0, 0.0])
	row[0] += maxf(heal_amount, 0.0)
	row[1] += maxf(shield_amount, 0.0)
	_gain[source] = row


## Bir kaynağın oyuncuya gelmeden engellediği hasar (şimdilik evcil Kirpi: mana kalkanı varken %5 az hasar).
static func on_prevented(source: String, amount: float) -> void:
	if source == "" or amount <= 0.0:
		return
	_prevented[source] = float(_prevented.get(source, 0.0)) + amount


## Yeteneğin hasar/can/kalkan dışı faydası (Shift ipucu "BU OYUNDA"): ölçü adları damage_stats.gd UTIL_LABELS'ta.
static func on_util(source: String, metric: String, amount: float = 1.0) -> void:
	if source == "" or amount <= 0.0:
		return
	var row: Dictionary = _util.get(source, {})
	row[metric] = float(row.get(metric, 0.0)) + amount
	_util[source] = row


## Yeteneğin bir yaratığa uyguladığı kontrol (kind: root/slow/fear/freeze/stun/mad) - ÇAĞIRAN (yerel oyuncunun) tarafta, apply_*'dan hemen
## önce. Aynı yaratığa aynı kaynaktan süre bitmeden gelen tazeleme sayılmaz; bossa işlemeyen türler (yavaşlatma dışı) bossta sayılmaz.
static func on_cc(source: String, kind: String, enemy: Object, duration: float) -> void:
	if source == "" or enemy == null or not is_instance_valid(enemy) or enemy.get("is_dead") == true:
		return
	if kind != "slow" and enemy.get("is_boss") == true:
		return
	var now: int = Time.get_ticks_msec()
	var key: String = "%d|%s|%s" % [enemy.get_instance_id(), source, kind]
	if now < int(_cc_until.get(key, 0)):
		return
	if _cc_until.size() > 4096:
		_cc_until.clear()
	_cc_until[key] = now + int(maxf(duration, 0.5) * 1000.0)
	on_util(source, kind, 1.0)


## Güçlendirme yeteneği açıkken verilen hasar (Elara E/R, Talon E/R, Assasin pasifi): yerel player.gd her fizik karesinde bayrağı yazar.
## weapons_only: sadece silah isabetleri ("w:") sayılır.
static func set_window(source: String, on: bool, weapons_only: bool) -> void:
	if on:
		_windows[source] = weapons_only
	elif _windows.has(source):
		_windows.erase(source)


static func util_snapshot() -> Dictionary:
	if _util.is_empty() and not _final_util.is_empty():
		return _final_util.duplicate(true)
	return _util.duplicate(true)


static func on_pet_drop() -> void:
	_pet_drops += 1


## Salt okunur kopyalar (arayüz: damage_stats.gd).
static func dealt_snapshot() -> Dictionary:
	if _dealt.is_empty() and not _final_dealt.is_empty():
		return _final_dealt.duplicate(true)
	return _dealt.duplicate(true)


static func gain_snapshot() -> Dictionary:
	if _gain.is_empty() and not _final_gain.is_empty():
		return _final_gain.duplicate(true)
	return _gain.duplicate(true)


static func prevented_snapshot() -> Dictionary:
	if _prevented.is_empty() and not _final_prevented.is_empty():
		return _final_prevented.duplicate()
	return _prevented.duplicate()


## Koşu sonu: sayaçlar sıfırlanmadan ÖNCE oyun sonu ekranı için bir kopya saklar (kullanıcı: "bazen maç sonunda silah/yetenek statları eksik").
## Eskiden main.gd _write_balance_record kaydı yazıp reset() ediyor, ekran ondan SONRA okuyunca silah/yetenek bölümü boş kalıyordu.
## Kopya bir sonraki reset() (yeni koşu) ile silinir; yukarıdaki *_snapshot'lar canlı sayaç boşken kopyayı döndürür.
static func end_run_reset() -> void:
	var d: Dictionary = _dealt.duplicate(true)
	var g: Dictionary = _gain.duplicate(true)
	var p: Dictionary = _prevented.duplicate()
	var u: Dictionary = _util.duplicate(true)
	reset()
	_final_dealt = d
	_final_gain = g
	_final_prevented = p
	_final_util = u


static func pet_drops() -> int:
	return _pet_drops


## KillGold.show_at çağırır (altını kazanan makinede). assist_kind 0 = kendi öldürmemiz, 1/2/3 = asist türü, 4 = takım payı (assist.gd KIND_TEAM).
static func on_kill_gold(amount: int, assist_kind: int) -> void:
	if amount <= 0:
		return
	if assist_kind <= 0:
		_gold_kill[0] += 1
		_gold_kill[1] += amount
	else:
		var row: Array = _gold_assist.get(assist_kind, [0, 0])
		row[0] += 1
		row[1] += amount
		_gold_assist[assist_kind] = row


## NetworkManager.report_support (throttle'dan sonra): arkadaşa destek verdiğimiz sayı.
static func note_support_sent() -> void:
	_sup_sent += 1


## player.gd _go_down (permanent=false) / _finalize_death (permanent=true) çağırır.
static func note_down(permanent: bool) -> void:
	var now: float = GameManager.run_elapsed()
	if _downs.size() < MAX_DOWNS:
		_downs.append([_r1(now), GameManager.run_max_tier])
	if permanent and _death_t < 0.0:
		_death_t = now
		_death_tier = GameManager.run_max_tier


static func _maybe_sample() -> void:
	var now: float = GameManager.run_elapsed()
	if now < _next_sample:
		return
	_next_sample = now + SAMPLE_INTERVAL
	sample_loadout()


## Sahip olunan silah/eşya adetlerini bir önceki örnekle karşılaştırır; artanlar şimdiki koşu saniyesiyle "edinildi" listesine eklenir.
static func sample_loadout() -> void:
	var now: float = _r1(GameManager.run_elapsed())
	_diff_owned(GameManager.owned_weapons, _seen_weapons, _got_weapons, now)
	_diff_owned(GameManager.owned_items, _seen_items, _got_items, now)


static func _diff_owned(owned: Array, seen: Dictionary, got: Array, now: float) -> void:
	var counts: Dictionary = {}
	for e in owned:
		if e is Dictionary:
			var k: String = str((e as Dictionary).get("key", ""))
			counts[k] = int(counts.get(k, 0)) + 1
	for k in counts:
		for _i in range(int(counts[k]) - int(seen.get(k, 0))):
			if got.size() < MAX_KEYS * 2:
				got.append([k, now])
	seen.clear()
	seen.merge(counts)


## Bir boss doğdu (enemy_spawner.gd _setup_boss_enemy, her peer): kimlik + o anki takım boyu.
static func note_boss_spawn(id: String, team: int) -> void:
	if id == "" or _boss_fights.size() >= MAX_KEYS:
		return
	var rows: Array = _boss_fights.get(id, [])
	if rows.size() >= 12:
		return
	rows.append([_r1(GameManager.run_elapsed()), -1.0, maxi(1, team)])
	_boss_fights[id] = rows


## Bir boss öldü (enemy.gd die()): aynı kimlikli, henüz kapanmamış EN ESKİ kaydı kapatır.
static func note_boss_death(id: String) -> void:
	var rows: Array = _boss_fights.get(id, [])
	for r in rows:
		if float((r as Array)[1]) < 0.0:
			(r as Array)[1] = _r1(GameManager.run_elapsed())
			return


static func note_tier(tier: int) -> void:
	if not _tier_time.has(tier):
		_tier_time[tier] = GameManager.run_elapsed()


## Sonsuz modda yeni kata girildi (her peer, main.gd): katın başlangıç anlık görüntüsü. Aynı kat bir kez; sonsuz değilse (kat <= 0) yok sayılır.
static func note_layer(layer: int, player: Node) -> void:
	if layer <= 0 or _layers.has(layer) or _layers.size() >= MAX_LAYER_ROWS:
		return
	var dealt: float = 0.0
	var taken: float = 0.0
	var ap: float = 0.0
	var hp: float = 0.0
	var atk: float = 0.0
	if player != null and is_instance_valid(player):
		dealt = _pf(player, "match_damage_dealt")
		taken = _pf(player, "match_damage_taken")
		ap = _pf(player, "damage_bonus")
		hp = _pf(player, "max_health")
		if player.has_method("get_attack_speed_bonus_percent"):
			atk = float(player.call("get_attack_speed_bonus_percent"))
	_layers[layer] = [_r1(GameManager.run_elapsed()), GameManager.run_kills, GameManager.team_level, _r1(dealt), _r1(taken), _r1(ap), _r1(hp),
			_r1(atk), GameManager.owned_items.size()]


## Oyuncunun nesne alanını güvenle okur (yoksa 0): testlerde sahte/eksik oyuncu ve eski sürümlerle uyumlu.
static func _pf(obj: Object, prop: String) -> float:
	if obj == null or not (prop in obj):
		return 0.0
	var v: Variant = obj.get(prop)
	return float(v) if (v is float or v is int) else 0.0


static func _r3(x: float) -> float:
	return snappedf(x, 0.001)


## Koşu sonu istatistik özeti: güç eğrisini (saldırı gücü, hız, kritik, can, yenilenme...) kayda koyar. Eskiden bunlar yoktu ve eşya sayımından tahmin ediliyordu.
static func player_stats(player: Node) -> Dictionary:
	if player == null or not is_instance_valid(player):
		return {}
	var atk: float = 0.0
	var atk_over: float = 0.0
	if player.has_method("get_attack_speed_bonus_percent"):
		atk = float(player.call("get_attack_speed_bonus_percent"))
	if player.has_method("get_attack_speed_overflow_percent"):
		atk_over = float(player.call("get_attack_speed_overflow_percent"))
	var exp_raw: float = _pf(player, "exp_gain_percent")
	return {
		"ap": _r1(_pf(player, "damage_bonus")),
		"atk": _r1(atk), ## toplam saldırı hızı % (üst sınır 600)
		"atk_over": _r1(atk_over), ## sınırı aşan % (0,5 saldırı gücüne döner)
		"crit_c": _r3(_pf(player, "crit_chance_bonus")),
		"crit_d": _r3(_pf(player, "crit_damage_bonus")),
		"hp": _r1(_pf(player, "max_health")),
		"regen": _r1(_pf(player, "heal_regen_card_bonus") + _pf(player, "item_health_regen")),
		"shield": _r1(_pf(player, "item_shield_max")),
		"shield_pct": _r3(_pf(player, "shield_max_percent")),
		"dodge": _r3(_pf(player, "dodge_chance")),
		"pen": _r3(_pf(player, "shield_pen_percent")),
		"exp": _r3(exp_raw),
		"exp_eff": _r3(GameManager.effective_exp_gain(exp_raw)),
		"luck": _r1(_pf(player, "luck")),
		"cdr": _r3(_pf(player, "cooldown_reduction_percent")),
		"ls": _r3(_pf(player, "lifesteal_percent")),
		"heal_pow": _r3(_pf(player, "heal_shield_power")),
		"spd": _r3(_pf(player, "speed_card_percent")),
		"range": _r3(_pf(player, "weapon_range_bonus")),
	}


## Seviye kartı seçimleri: kart kimliği -> [1., 2., 3., 4. kademeden kaç tane]. (player.upgrade_log: [id, kademe])
static func cards_record(player: Node) -> Dictionary:
	var out: Dictionary = {}
	if player == null or not is_instance_valid(player) or not ("upgrade_log" in player):
		return out
	for e in (player.get("upgrade_log") as Array):
		if not (e is Array) or (e as Array).size() < 2:
			continue
		var id: String = str(e[0])
		if not out.has(id) and out.size() >= MAX_KEYS:
			continue
		var row: Array = out.get(id, [0, 0, 0, 0])
		var t: int = clampi(int(e[1]), 1, 4)
		row[t - 1] = int(row[t - 1]) + 1
		out[id] = row
	return out


static func _layers_record() -> Dictionary:
	var out: Dictionary = {}
	for l in _layers:
		out[str(l)] = (_layers[l] as Array).duplicate()
	return out


static func _family_of(source: Node) -> String:
	if source == null or not is_instance_valid(source):
		return "?"
	if source.has_method("creature_family"):
		var f: String = str(source.call("creature_family"))
		if f != "":
			return ("elit_" if source.get("is_elite") == true else "") + f
	var scr: Script = source.get_script()
	if scr != null:
		return str(scr.resource_path.get_file().get_basename())
	return source.name


## ---- Kayıt ----

static func _enabled() -> bool:
	return disabled_reason() == ""


## Kaydın KAPALI olma nedeni (boş = açık). main.gd / network_manager.gd bunu net_log'a yazar (2026-10-17, madde 223).
static func disabled_reason() -> String:
	if MapProfilesScript.is_test_map():
		return "test haritası (madde 731)"
	if GameManager.debug_mode_unlocked:
		return "debug modu açık (GameManager.debug_mode_unlocked)"
	## "Debug Modu" düğmesi (GameManager.content_unlock_mode) kaydı KAPATMAZ (madde 633): dışa aktarılan sürümde çok oyunculu odaya yalnız oradan
	## girilebiliyor, kapatınca internet oyunlarından hiç balans verisi gelmiyordu. Kayıt "unlock" işaretli yazılır (açık kilitler dengeyi saptırabilir).
	## Headless koşular (testler) gerçek dosyayı kirletmesin; yalnız yol AÇIKÇA verildiyse (bot/analiz koşusu) yazılır.
	if DisplayServer.get_name() == "headless" and OS.get_environment(ENV_PATH) == "":
		return "headless ve %s verilmedi" % ENV_PATH
	return ""


static func _file_path() -> String:
	var env: String = OS.get_environment(ENV_PATH)
	return env if env != "" else DIR_PATH.path_join(FILE_NAME)


static func _top(d: Dictionary, n: int) -> Dictionary:
	if d.size() <= n:
		return d
	var keys: Array = d.keys()
	keys.sort_custom(func(a, b): return _scalar(d[a]) > _scalar(d[b]))
	var out: Dictionary = {}
	for i in n:
		out[keys[i]] = d[keys[i]]
	return out


static func _scalar(v: Variant) -> float:
	return float((v as Array)[0]) if v is Array else float(v)


static func _r1(x: float) -> float:
	return snappedf(x, 0.1)


## Koşunun tam kaydı. summary = main.gd _run_summary(); kind = "end" | "victory".
static func build_record(player: Node, summary: Dictionary, kind: String) -> Dictionary:
	var by_src: Dictionary = {}
	for k in _top(_dealt, MAX_KEYS):
		var row: Array = _dealt[k]
		by_src[k] = [_r1(row[0]), row[1], row[2]]
	var taken: Dictionary = {}
	for k in _top(_taken, MAX_KEYS):
		taken[k] = _r1(_taken[k])
	var dealt_tier: Dictionary = {}
	for t in _dealt_tier:
		dealt_tier[str(t)] = _r1(_dealt_tier[t])
	var taken_tier: Dictionary = {}
	for t in _taken_tier:
		taken_tier[str(t)] = _r1(_taken_tier[t])
	var tier_time: Dictionary = {}
	for t in _tier_time:
		tier_time[str(t)] = _r1(_tier_time[t])
	var weapons: Array = []
	for e in GameManager.owned_weapons:
		if not (e is Dictionary):
			continue
		var w: Dictionary = {"k": str(e.get("key", "")), "l": int(e.get("level", 1))}
		var ench: Variant = e.get("enchant", {})
		if ench is Dictionary and not (ench as Dictionary).is_empty():
			w["tr"] = str((ench as Dictionary).get("id", ""))
			w["up"] = ((ench as Dictionary).get("ups", []) as Array).size()
			if EnchantDefs.plus_count(ench as Dictionary) > 0:
				w["pl"] = EnchantDefs.plus_count(ench as Dictionary) ## final sonrası güçlendirme (madde 297)
		weapons.append(w)
	var items: Array = []
	for e in GameManager.owned_items:
		if e is Dictionary:
			items.append(str((e as Dictionary).get("key", "")))
	sample_loadout() ## son örnek: koşu bitmeden alınanlar da kayda girsin
	var shield_key: String = ShieldEnchantDefs.owned_type()
	var shield_ups: Array = []
	for u in GameManager.shield_enchant_ups:
		shield_ups.append(int(u))
	var evo: Array = []
	var dealt_total: float = 0.0
	var taken_total: float = 0.0
	var max_hp: float = 0.0
	if player != null and is_instance_valid(player):
		if player.has_method("get_skill_evolution_ids"):
			for id in player.get_skill_evolution_ids():
				evo.append(str(id))
		dealt_total = float(player.get("match_damage_dealt"))
		taken_total = float(player.get("match_damage_taken"))
		max_hp = float(player.get("max_health"))
	var peers: int = 1
	if NetworkManager.is_multiplayer_active and multiplayer_peer_count() > 0:
		peers = multiplayer_peer_count()
	return {
		"schema": SCHEMA,
		"rev": BALANCE_REV,
		"unlock": GameManager.content_unlock_mode, ## ana menü "Debug Modu" ile açılan kilit açık mod (madde 633)
		"run_id": "%d-%d" % [Time.get_unix_time_from_system(), randi() % 1000000],
		"when": Time.get_datetime_string_from_system(true),
		"player": NetworkManager.local_player_name if NetworkManager.local_player_name != "" else "solo",
		"kind": kind,
		"char": int(summary.get("char_id", 0)),
		"char_name": str(CharactersScript.get_def_raw(int(summary.get("char_id", 0))).get("name", "?")), ## kayıt Türkçe kalır (madde 446)
		"solo": bool(summary.get("solo", true)),
		"team": peers,
		"time": _r1(float(summary.get("time", 0.0))),
		"wall": _wall_seconds(), ## duvar saati (sn); wall - time = açılış + bekleme ekranları (madde 422)
		"end_reason": _end_reason(summary), ## "lost" | "victory" | "surrender" (madde 540) | "host_closed" | "left" (madde 422)
		"map": MapProfilesScript.current_id(), ## harita kimliği (madde 597): rapor harita başına ulaşma oranlarını ayırır
		"boss_fights": _boss_fights.duplicate(true), ## boss kimliği -> [[doğuş sn, ölüm sn ya da -1, takım boyu]]
		"keys": GameManager.run_keys.duplicate(), ## bu koşuda KAZANILAN harita anahtarları: harita kimliği -> adet (madde 605)
		"tier": int(summary.get("tier", 1)),
		"layer": int(summary.get("layer", 0)),
		"kills": int(summary.get("kills", 0)),
		"level": int(summary.get("level", 1)),
		"victory": bool(summary.get("victory", false)),
		"dead": GameManager.is_game_over,
		"killer": _killer,
		"max_hp": _r1(max_hp),
		"dealt": _r1(dealt_total),
		"taken": _r1(taken_total),
		"weapons": weapons,
		"items": items,
		"evo": evo,
		"by_src": by_src,
		"taken_by": taken,
		"dealt_tier": dealt_tier,
		"taken_tier": taken_tier,
		"tier_time": tier_time,
		"shield": shield_key,
		"shield_ups": shield_ups,
		"pet": str(GameManager.selected_pet),
		"spirit": str(GameManager.selected_spiritual), ## 2026-11-14: ruhani büyü seçimi (tools/balans_rapor.ps1 "Ruhani büyü" tablosu)
		"downs": _downs.duplicate(),
		"death_t": _r1(_death_t) if _death_t >= 0.0 else -1.0,
		"death_tier": _death_tier,
		"got_weapons": _got_weapons.duplicate(),
		"got_items": _got_items.duplicate(),
		"gold_kill": _gold_kill.duplicate(),
		"gold_assist": _assist_record(),
		"sup_sent": _sup_sent,
		"stats": player_stats(player), ## bitiş statları (madde 269)
		"cards": cards_record(player), ## seviye kartı seçimleri kart -> [k1,k2,k3,k4]
		"layers": _layers_record(), ## sonsuz kat başlangıç anlık görüntüleri (bkz. note_layer)
		## madde 637: bitişteki oynayış profili (öneri ağırlığının gördüğü). load(): build_affinity -> damage_stats -> balance_log preload döngüsü olmasın.
		"affinity": _affinity_record(player),
	}


static func _affinity_record(player: Node) -> Dictionary:
	var s: Script = load("res://scripts/build_affinity.gd")
	return s.summary(s.profile(player)) if s != null else {}


## Koşunun duvar saati süresi (sn, 1 ondalık); reset() hiç çağrılmadıysa (kurulmadıysa) -1.
static func _wall_seconds() -> float:
	if _wall_start_msec <= 0:
		return -1.0
	return _r1(float(Time.get_ticks_msec() - _wall_start_msec) / 1000.0)


## Koşunun neden bittiği: "victory" (zafer) | "lost" (herkes elendi) | "host_closed" (host odayı kapattı/ana menüye döndü) | "left" (tek oyunculu
## çıkış ya da istemcinin çıkışı/host odayı kapatması - istemcide ikisi ayırt edilemez). Eskiden yalnız dead=false görülüyordu.
static func _end_reason(summary: Dictionary) -> String:
	if bool(summary.get("victory", false)):
		return "victory"
	if GameManager.run_surrendered: ## teslim oylaması geçti (madde 540)
		return "surrender"
	if GameManager.is_game_over:
		return "lost"
	if NetworkManager.is_multiplayer_active and NetworkManager.is_host:
		return "host_closed"
	return "left"


## {"dmg": [adet, altın], "sup": [...], "both": [...], "team": [...]} - bkz. on_kill_gold.
static func _assist_record() -> Dictionary:
	var names: Dictionary = {1: "dmg", 2: "sup", 3: "both", 4: "team"}
	var out: Dictionary = {}
	for k in _gold_assist:
		out[names.get(int(k), "dmg")] = (_gold_assist[k] as Array).duplicate()
	return out


static func multiplayer_peer_count() -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.get_multiplayer() == null or not tree.get_multiplayer().has_multiplayer_peer():
		return 1
	return tree.get_multiplayer().get_peers().size() + 1


## Koşuyu yerel dosyaya yazar ve kaydı döndürür (boş = yazılmadı). Çağıran istemciyse kaydı host'a da yollar (main.gd).
static func write_run(player: Node, summary: Dictionary, kind: String) -> Dictionary:
	if not _enabled():
		return {}
	var rec: Dictionary = build_record(player, summary, kind)
	append_line(JSON.stringify(rec))
	return rec


## Tek satırı dosyaya ekler (yerel kayıt ve host'un aldığı kayıtlar). Boyut aşılırsa eskisi taşınır.
static func append_line(line: String) -> void:
	var path: String = _file_path()
	var dir: String = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	if FileAccess.file_exists(path):
		var f0 := FileAccess.open(path, FileAccess.READ)
		var size: int = f0.get_length() if f0 else 0
		if f0:
			f0.close()
		if size > MAX_FILE_BYTES:
			DirAccess.rename_absolute(path, path.get_basename() + "_eski.jsonl")
	var f: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(line)
	f.close()


## Son ingest_remote çağrısının reddedilme nedeni ("" = kabul edildi). NetworkManager.submit_balance_record net_log'a yazar: host'un dosyası
## değişmediğinde kaydın gelmediğini mi, gelip reddedildiğini mi (debug / boyut / şema) ayırt etmek için.
static var last_ingest_reason: String = ""


## Host'un aldığı istemci kaydı: doğrula, "via":"host" ekle, ekle. Geçersiz/aşırı büyük kayıt atılır (neden last_ingest_reason'da).
static func ingest_remote(json_text: String, sender_peer: int) -> bool:
	last_ingest_reason = disabled_reason()
	if last_ingest_reason != "":
		last_ingest_reason = "host kaydı kapalı: " + last_ingest_reason
		return false
	if json_text.length() > MAX_RECORD_CHARS:
		last_ingest_reason = "kayıt çok büyük (%d > %d karakter)" % [json_text.length(), MAX_RECORD_CHARS]
		return false
	var parsed: Variant = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		last_ingest_reason = "JSON değil"
		return false
	var rec: Dictionary = parsed
	if int(rec.get("schema", 0)) != SCHEMA or str(rec.get("run_id", "")) == "":
		last_ingest_reason = "şema/run_id geçersiz (şema %d, beklenen %d)" % [int(rec.get("schema", 0)), SCHEMA]
		return false
	rec["via"] = "host"
	rec["peer"] = sender_peer
	append_line(JSON.stringify(rec))
	return true
