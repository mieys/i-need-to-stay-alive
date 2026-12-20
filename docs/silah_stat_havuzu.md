# Silah stat havuzu (taslak, 2026-12-10)

Eski silah geliştirme ağacının (4 geliştirme + final) yerine geçer. Kombolar: `docs/silah_kombolari.md`.

## Kurallar

- Her silah kartı: kademe ilerler (+%10 hasar, +%5 saldırı hızı, eskisi gibi) VE silahın havuzundan rastgele 3 stat çıkar, oyuncu birini seçer.
- Kartların %20'si Nadir: değerler iki kat, tavanda 2 alım sayılır. 'Yalnız Nadir kartta' yazan statlar sadece Nadir kartta çıkar.
- Tavanına ulaşan stat havuzdan çıkar. 5. kademeden sonraki 'Güçlendirme +N' kartları da aynı havuzdan çeker; havuz bitince yalnız kademe kazancı kalır.
- Silahın temel özelliği değişmez. Davranış değiştiren eski geliştirmeler ve finaller kalkar (aşağıda 'Çıkıyor' satırları); bu fikirler kombo malzemesi olarak serbest kalır.
- Kombo geliştirme kartları ayrı: elindeki bir komboyu 1 seviye yükseltir (Sv1 → Sv3, Sv3 = 2 kat). Kombo statı ile kart statı birlikte en çok kart tavanının 2 katı (ayrıntı: `docs/silah_kombolari.md` genel kurallar).
- Saldırı / atış hızı veren her şey (kademe kazancı, Hızlı Parmak gibi statlar, kombolar) toplam saldırı hızına ayrı çarpan olarak uygulanır, taban hıza eklenmez (ayrıntı: `docs/silah_kombolari.md` genel kurallar).
- SG = saldırı gücü. Etki sütunundaki değer bir Sıradan kartın değeridir.

## Bıçak - Kanayan Kesikler (`dagger`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Derin Kesik | Kanama yığın başına +%1 SG/sn (6 → 7) | 4 | `kb_ap` |
| Uzun Kanama | Kanama süresi +1 sn (4 → 5) | 3 | `kb_dur` |
| Kalın Damar | Yığın sınırı +1 (5 → 6) | 3 | `kb_cap` |
| Kan Patlaması | 3. vuruştaki patlamanın hasarı +%20 | 4 | `kb_burst` |
| Uzun Kol | Saldırı menzili +%8 | 3 | `range` |

Çıkıyor: Kızıl Hasat (final) (yığın aktarma + 2 vuruşta patlatma)

## Ateş Asası - Ateş Nefesi (`fire_staff`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Yoğun Alev | Püskürtme %8 daha sık vurur | 3 | `spray_rate` |
| Kızgın Alev | Alev hasarı +%3 SG (27 → 30) | 3 | `spray_ap` |
| Kalıcı Yanık | Yanma süresi +0,5 sn (3 → 3,5) | 4 | `elem_dur_mult` |
| Kor Ateşi | Yanma hasarı saniyede +%2 SG (Uzun Alev yerine: alev boyu piksel çizimle sabit) | 3 | `elem_ap` |

Çıkıyor: Kavurucu Uç (uçtaki buluta yeni koşullu bonus); Nefes Basıncı (itme davranışı); Ejderha Nefesi (final) (ısınma + lav birikintisi)

## Yıldırım Asası - Zincir Yıldırım (`lightning_staff`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Üçüncü Halka | Atlama sayısı +1 (2 → 3) | 3 | `chain_add` |
| Güçlü Atlayış | Atlayan şimşek hasarı +%10 (ışının %50'si → %60'ı) | 4 | `chain_pct` |
| Geniş Zincir | Atlama menzili +20 birim (165 → 185) | 3 | `chain_range` |
| Uzun Işın | Işın menzili +%8 | 3 | `range` |

Çıkıyor: Çarpılma (yavaşlatma davranışı); Fırtına Zinciri (final) (büyük sıçrama artışı)

## Tabanca - Seri Parmak (`tabanca`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Hızlı Parmak | Yığın başına saldırı hızı +%2 (12 → 14) | 3 | `sp_per` |
| Uzun Seri | Yığın süresi +0,75 sn (3 → 3,75) | 3 | `sp_dur` |
| Çifte Seri | Yığın sınırı +1 (5 → 6) | 3 | `sp_cap` |
| Uzun Namlu | Menzil +%8 | 3 | `range` |

Çıkıyor: Kurşun Yağmuru (ek mermi davranışı); Ölüm Sağanağı (final) (çift mermi)

## Zehir Asası - Sıçrayan Zehir (`tuftuf`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Ağır Zehir | Zehir hasarı +%5 SG/sn (50 → 55) | 3 | `poison_ap` |
| Uzun Etki | Zehir süresi +1 sn (6 → 7) | 3 | `poison_dur` |
| Keskin Damla | Sıçrama hasarı +%15 SG (100 → 115) | 4 | `leap_ap` |
| Uzun Zincir | Bir zincir +1 kez daha sıçrar (4 → 5) | 2 | `leap_hops` |
| Uzak Sıçrayış | Sıçrama menzili +20 birim (160 → 180) | 3 | `leap_range` |

Çıkıyor: Kara Veba (final) (çift damla)

## Tüfek - Delici Mermi (`tufek`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Sivri Uç | Delinen düşman +1 (2 → 3) | 3 | `pierce` |
| Kinetik Enerji | Delinen her düşmanla mermi hasarı +%5 | 3 | `pierce_ramp` |
| Sert Çekirdek | Delinenlere giden hasar +%8 (%70 → %78) | 3 | `pierce_dmg` |
| Hızlı Mermi | Mermi hızı +%10 | 3 | `proj_speed` |

Çıkıyor: Ezici Darbe (yavaşlatma davranışı); Zırh Delen Salvo (final) (kalkan yok sayma)

## Arcane Asası - Yankılanan Büyü (`arcane`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Güçlü Yankı | Yarık patlaması hasarı +%10 (silah hasarının %100'ü → %110'u) | 4 | `echo_dmg` |
| Geniş Yankı | Patlama alanı +6 birim (45 → 51) | 3 | `echo_radius` |
| Hızlı Yarık | Yarık 0,1 sn daha erken patlar (0,8 → 0,7) | 3 | `echo_delay` |
| Sık Yankı | Yarık her 3. yerine her 2. isabette açılır (yalnız Nadir kartta) | 1 | `echo_pity` |

Çıkıyor: Çift Yankı (ikinci patlama davranışı); Çınlayan Boşluk (final) (sersemletme)

## Yay - Üçlü Ok (`yay`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Keskin Yan Oklar | Yan ok hasarı +%8 (ana okun %60'ı → %68'i) | 3 | `fan_dmg` |
| Geniş Yelpaze | Yan ok +1 (2 → 3) | 2 | `fan_extra` |
| Uzun Atış | Menzil +%8 | 3 | `range` |
| Seri Çekiş | Yelpaze her 3. yerine her 2. atışta çıkar (yalnız Nadir kartta) | 1 | `fan_every` |

Çıkıyor: Delici Uçlar (delme davranışı); Ok Yağmuru Salvosu (final) (saldırı hızı patlaması)

## Arbalet - Balista (`crossbow`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Demir Uç | Balista oku hasarı +%20 SG (150 → 170) | 4 | `bal_ap` |
| Geniş Krater | Balista alanı +7 birim (70 → 77) | 3 | `bal_radius` |
| Uzun Kundak | Menzil +%8 | 3 | `range` |
| Sık Kuşatma | Balista her 4. yerine her 3. atışta düşer (yalnız Nadir kartta) | 1 | `bal_every` |

Çıkıyor: Sarsıcı Düşüş (sersemletme); Çifte Kuşatma (final) (ikinci ok)

## Çakram - Seken Çelik (`boomerang`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Çift Sekme | Sekme sayısı +1 (1 → 2) | 2 | `rico_count` |
| Keskin Kenar | Sekme hasarı +%8 (%40 → %48) | 3 | `rico_dmg` |
| Uzun Kol | Sekme menzili +15 birim (100 → 115) | 3 | `rico_range` |
| Geniş Yay | Çakramın uçuş menzili +%8 | 3 | `range` |

Çıkıyor: Çentik (yavaşlatma davranışı); Çelik Değirmen (final) (yerde dönen kopya)

## Buz Asası - Kırağı Patlaması (`buz_asasi`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Geniş Soğuk | Kırağı patlaması alanı +6 birim (52 → 58) | 3 | `blast_radius` |
| Derin Kırağı | Donma +0,4 sn (taban 1 sn → 2,2 sn) | 3 | `blast_freeze_dur` |
| Sert Ayaz | Yavaşlatma +%5 (%30 → %35) | 3 | `blast_slow` |
| Kırılgan Buz | Donmuş düşman herkesten +%7 hasar alır (tavan %21) | 3 | `frozen_vuln` |
| Uzun Asa | Menzil +%8 | 3 | `range` |

Taban: patlama alandakileri %30 yavaşlatır VE 1 sn dondurur (2026-12-19: dondurma geliştirme kalkınca kaybolmuştu, tabana alındı; kilit 3 sn aynı).

## Dinamit - Kıvılcım Yağmuru (`fisek`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Güçlü Kıvılcım | Kıvılcım hasarı +%4 SG (25 → 29) | 3 | `spark_ap` |
| Sık Kıvılcım | Kıvılcım aralığı -0,03 sn (0,4 → 0,37) | 3 | `spark_gap` |
| Uzun Yağmur | Yağmur süresi +0,5 sn (3 → 3,5) | 3 | `spark_dur` |
| Geniş Alan | Yağmur alanı +7 birim (45 → 52) | 3 | `spark_area` |
| Büyük Fitil | Dinamit patlama alanı +%6 | 3 | `blast_area` |

Çıkıyor: Kıvılcım Fırtınası (final) (çift kıvılcım)

## Tırpan - Kanlı Tırpan (`pence`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Derin Biçiş | Kanama hasarı +%3 SG/sn (ana hedefte 30 → 33) | 3 | `kp_ap` |
| Uzun Kanama | Kanama süresi +0,75 sn (3 → 3,75) | 3 | `kp_dur` |
| Kan Emici | Can emme +%0,5 (1 → 1,5) | 2 | `kp_leech` |
| Geniş Biçim | Savuruş alanı +%6 | 3 | `area` |

Çıkıyor: Yırtıcı Darbe (kanayana yeni koşullu bonus); Kan Susuzluğu (final) (öldürünce hız + can)

## Balyoz - Sismik Dalga (`topuz`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Halka Yankısı | Dalga ihtimali +%4 (40 → 44) | 3 | `seis_chance` |
| Genişleyen Halka | Dalga yarıçapı +10 birim (110 → 120) | 3 | `seis_radius` |
| Tok Darbe | Dalga hasarı +%8 SG (50 → 58) | 3 | `seis_ap` |
| Kalabalık Sarsıntı | Dalganın vurduğu düşman +1 (4 → 5) | 3 | `seis_targets` |

Çıkıyor: Çift Nabız (ikinci dalga); Episantr (final) (sersemletme + çarpışma hasarı)

## Uzunkılıç - Wind Sword (`uzunkilic`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Yükselen Akım | Rüzgâr dalgası ihtimali +%6 (50 → 56) | 3 | `wave_chance` |
| Hırçın Rüzgâr | Dalga hasarı +%8 SG (75 → 83) | 3 | `wave_ap` |
| Genişleyen Tayfun | Dalganın boyu ve menzili +%12 | 3 | `wave_size` |
| Sert Rüzgâr | İtme +10 birim (60 → 70) | 3 | `wave_push` |

Çıkıyor: Hava Presi (yavaşlatma davranışı); Fırtına Biçici (final) (duvara çarpınca sersemletme)

## Gökkuşağı Asası - Göz Kamaştıran Işık (`gokkusagi`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Hızlı Kamaşma | Kamaşma için gereken süre -0,3 sn (3 → 2,7) | 3 | `dz_need` |
| Uzun Kamaşma | Kamaşma +0,25 sn, boss zayıflatması +0,5 sn | 3 | `dz_dur` |
| Derin Zayıflatma | Boss/elit hasar düşürme +%3 (%20 → %23) | 3 | `dz_boss_pct` |
| Uzun Işın | Işın menzili +%8 | 3 | `range` |

Çıkıyor: Kör Nokta (kırılganlık davranışı); Işık Saçılması (alan kamaşması); Gökkuşağı Mızrağı (final) (delen ışın)

## Mızrak - Cirit (`mizrak`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Ağır Uç | Cirit hasarı +%10 SG (90 → 100) | 4 | `cirit_ap` |
| Uzun Atış | Cirit menzili +30 birim ve %10 hızlı uçar | 3 | `cirit_range` |
| Uzun Sap | Saplama menzili +%6 | 3 | `range` |
| Hafif Cirit | Cirit her 4. yerine her 3. saplamada atılır (yalnız Nadir kartta) | 1 | `cirit_every` |

Çıkıyor: Yarık Zırh (kırılganlık davranışı); Şişleyen Cirit (final) (sürükleme + sersemletme)

## Kalkan - Siper (`kalkan`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Ağır Darbe | Darbe hasarı +%10 SG (150 → 160) | 4 | `siper_ap` |
| Sağlam Siper | Önden gelen menzilli hasar azaltma +%5 (%30 → %35) | 3 | `siper_guard` |
| Sert İtiş | Geri itme +%15 | 3 | `siper_push` |
| Geniş Kalkan | Darbe alanı +%6 | 3 | `area` |

Çıkıyor: Ağır Kenar (mana kalkanına bağlı koşullu bonus); Sarsıcı Darbe (yavaşlatma davranışı); Yıkılmaz Duvar (final) (çevre darbesi + sersemletme)

## Sihirli Küre - Denge (`yinyang`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Kalın Sayfa | Vuruş başına kalkan +%1 SG (8 → 9) | 3 | `ys_shield` |
| Ağır Yin | Hasara dönen kalkan +%5 SG (40 → 45) | 3 | `yin_ap` |
| Sıcak Yang | Yang eşiği +%3 (30 → 33) ve kalkan çarpanı +0,15 (1,25 → 1,40) | 3 | `yang_th` |
| Uzun Erim | Menzil +%8 | 3 | `range` |

Çıkıyor: Kara Mühür (zayıflatma davranışı); Tai Chi Mührü (final) (yerde mühür alanı)

## Pompalı Tüfek - Dip Atış (`pompali`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Çift Dolum | Saçma +1 (6 → 7) | 3 | `pellets` |
| Ağır Saçma | Saçma başına hasar +%3 SG (42 → 45) | 3 | `pellet_ap` |
| Sıkı Demet | Koni %10 daralır (uzakta daha çok saçma isabet eder) | 3 | `cone_mult` |
| Uzun Namlu | Menzil +%6 | 3 | `range` |

Çıkıyor: Kırıcı Darbe (itme davranışı); Tam Yük (her 4. atış çift yük); Kasırga Yükü (final) (sık tam yük)

## Hafif Makineli Tüfek - Kızışan Namlu (`makineli`)

| Stat | Etki (kart başına) | Tavan | Kod anahtarı (öneri) |
|---|---|---|---|
| Uzatılmış Şarjör | Şarjör +4 mermi (30 → 34) | 4 | `mag_add` |
| Hızlı Doldurma | Doldurma süresi -%8 (~3,4 → ~3,1 sn) | 3 | `reload` |
| Çabuk Isınma | Her atış %8 yerine %9 daha çabuk çıkar | 3 | `ramp` |
| Ilık Namlu | İlk atışlar saniyede ~2 yerine ~2,5 mermi | 3 | `hot_start` |

Çıkıyor: Kızgın Mermiler (en yüksek hızda koşullu bonus); Kurşun Fırtınası (final) (delme + büyük hız artışı)
