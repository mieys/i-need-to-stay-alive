# Silah kombinasyonları (taslak, 2026-12-10)

21 silah = 210 çift. Etiket yok: her çiftin kendine özgü küçük etkisi var. Sıra fark etmez. Tablolar silah silah gider; her çift yalnız bir kez yazılır (numaralar 1-210).

## Genel kurallar
Her çift üç türden biridir (kullanıcı kararı 2026-12-10: bufflar iki silah birlikte taşındıkça kalıcı, gerçek etkileşimler vuruşla):
- **Kalıcı (140):** iki silah birlikte taşındığı sürece hep açık. Bir silah diğerinin özelliğini alır (oklar yakar, mermiler zehirler) ya da küçük bir stat kazanır. Bekleme yok ("—"); "%X ihtimalle" yazanlar her isabette zar atar.
- **Etkileşim (46):** aynı düşmana iki silahın vuruşu 3 sn içinde değer, sıra fark etmez (ör. donmuş düşmanı ateş eritir). Alana vuran silahlar alandaki herkese iz bırakır. "Düşman başına" bekleme her düşman için ayrı sayar.
- **Aralıklı (24):** sürekli açık kalamayacak kadar güçlü olanlar; "her X sn" kendiliğinden ya da "en sık X sn'de bir" tetiklenir.
- **Stat kombolarında iki taraf (kullanıcı kararı 2026-12-10):** düz stat artışı veren kombo iki silaha da küçük bir stat verir (çoğu silahın kendi özelliğinin sayısı: saçma +1, cirit menzili, kırağı alanı...). Özellik aktaran kombolar (oklar yakar gibi) tek taraflı kalabilir.
- **Saldırı hızı bonusları toplam hızdan hesaplanır (kullanıcı kararı 2026-12-10):** kombolardaki saldırı / atış / ateş hızı, ok çekme ve püskürtme sıklığı bonusları silahın o anki TOPLAM saldırı hızına ayrı bir çarpan olarak uygulanır (taban hıza eklenmez). Örnek: toplam hız saniyede 2 atışsa +%10 → 2,2 atış (tabana eklenseydi daha az olurdu). Kodda `weapon.gd _effective_fire_wait()` içindeki `enchant_haste_value` gibi en sonda `wait /= 1.0 + bonus`; Elara'nın `elara_focus_total` yolu aynı mantık. Üst sınır `ATTACK_SPEED_CAP_PERCENT` (%600) yine geçerli. Doldurma süresi bu kurala girmez.
- **Kombo seviyesi (Sv1-Sv3):** tablodaki değerler Seviye 1. Kombo geliştirme kartı elindeki bir komboyu 1 seviye yükseltir, en çok Sv3. Her seviye hasar, yüzde, süre ve birim değerlerini taban değerin yarısı kadar artırır (Sv3 = 2 kat; "52 → 58" gibi yazılanlarda artış kısmı büyür: Sv3'te 52 → 64). İhtimal, adet (mermi, saçma, düşman sayısı) ve bekleme değişmez; yalnız adet ya da ihtimal veren kombolarda Sv3 +1 adet ya da ihtimal 1,5 kat. Ölçü: Sv1 ≈ bir Sıradan stat kartı, Sv3 ≈ iki kart.
- **Ortak tavan:** aynı stat hem stat kartından hem kombolardan geliyorsa toplam artış o statın kart tavanının iki katını geçmez (ör. menzil kartı +%8 × 3 = %24 → kombolarla birlikte en çok +%48).
- **Kalabalık sınırı:** düşman başına beklemesi olan Etkileşim kombolarının alan hasarı (patlama, kor, rün, sıçrama) bütün düşmanlar için toplamda saniyede en çok 4 kez tetiklenir; kalabalıkta katlanmaz.
- **Denge geçişi (2026-12-10):** kullanıcı güçlendirmeleri kombo geliştirmesi düşünülmeden verilmişti; aşırı güçlüler Sv1 ölçüsüne indirildi (iki silahtan hasar artışı +%12, her kaynaktan +%10, saldırı hızı +%5-6, stat artışları bir kart kadar). Kullanıcının istediği bazı değerlere artık Sv3'te ulaşılır (ör. Elektrik Fırtınası 0,6 sn → Sv3 1,2 sn).
- **Yarı güçte yanma / zehir:** Ateş Asası yanmasının (saniyede %7 güç, 3 sn) / Zehir Asası zehrinin yarı gücü. Asıl silahla vurulan düşmanda güçlü olan geçerli, yığılmaz.
- Kalıcı mermi özellikleri görünmeli: ortak "kaplama" FX'leri (ateşli, zehirli, elektrikli, buzlu, büyülü iz); MP'de diğer oyuncuya da gider.
- Kontrol etkileri (çivileme, sersemletme, kamaştırma, itme, çekme) bosslara işlemez; infaz elitlere de işlemez.
- Kalıcılar küçük tutulur (stat +%5-10); sayılar ilk tahmin, denge testinde değişir.
- Yerde kalan alan yok (stil kararı).

## Buz Asası eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 1 | Bıçak | Soğuk Çelik | Etkileşim | Düşman 2 sn "kırılgan" olur: Bıçak ve Buz'dan +%12 hasar alır | düşman başına 3 sn | kırılganlık |
| 2 | Ateş Asası | Erime | Etkileşim | Buz kırılır: düşmana %60 güç, yakındaki 2 düşmana %30 güç. Düşmandaki yavaşlama/donma biter | düşman başına 3 sn | kırılma patlaması |
| 3 | Yıldırım Asası | Buz İletkeni | Etkileşim | Elektrik düşmandan yakındaki (80 birim) 2 düşmana sıçrar, her birine %25 güç | 1 sn | zincir |
| 4 | Tabanca | Soğuk Namlu | Kalıcı | Tabanca şarjörü 6 → 7 mermi; Buz Asası kırağı alanı 52 → 58 birim | — | şarjör artışı + karşı stat |
| 5 | Zehir Asası | Donmuş Zehir | Etkileşim | Düşmandaki zehir çevresindeki (60 birim) en çok 3 düşmana bulaşır (yarı süre) | düşman başına 4 sn | durum yayma |
| 6 | Tüfek | Buz Merceği | Kalıcı | Tüfek mermisi isabet ettiği düşmanın arkasındaki hatta buz kırığı saçar: 2 düşmana %25 güç | — | hat kırığı |
| 7 | Arcane Asası | Rezonans | Kalıcı | Buz Asası ve Arcane saldırı hızı +%5 | — | saldırı hızı |
| 8 | Yay | Kristal Ok | Kalıcı | Oklar buzdan: isabette düşmanı 1 sn %15 yavaşlatır ve 2 küçük kıymık saçar (her biri %10 güç) | — | kıymık + yavaşlatma |
| 9 | Arbalet | Buz Cıvatası | Kalıcı | Cıvatalar isabette küçük buz patlaması yapar: 40 birim içindekiler 1 sn %25 yavaşlar | — | alan yavaşlatma |
| 10 | Çakram | Buzlu Sekme | Kalıcı | Çakram dönmeden önce 1 düşmana daha seker (%40 hasarla); Buz Asası yavaşlatma süresi +0,5 sn | — | ek sekme + karşı stat |
| 11 | Dinamit | Termal Şok | Kalıcı | Dinamit patlama yarıçapı +%8; Buz Asası kırağı alanı +%10 | — | yarıçap artışı + karşı stat |
| 12 | Tırpan | Kırağı Tırpanı | Kalıcı | Tırpan'ın çevreye verdiği hasar payı %35 → %42; Buz Asası yavaşlatması %30 → %35 | — | alan payı artışı + karşı stat |
| 13 | Balyoz | Sarsıntı | Etkileşim | Düşmanın çevresindeki (80 birim) düşmanlar 0,4 sn sersemler | düşman başına 4 sn | sersemletme |
| 14 | Uzunkılıç | Buz Kesiği | Etkileşim | Düşmanın çevresinde (100 birim) canı %8'in altındaki düşmanlar paramparça olur | 3 sn | infaz |
| 15 | Gökkuşağı Asası | Prizma | Kalıcı | Gökkuşağı ışını 3 yerine 4 düşmana saçılır; Buz Asası saldırı hızı +%5 | — | ek saçılma + karşı stat |
| 16 | Mızrak | Buz Ucu | Kalıcı | Mızrak menzili 150 → 160; Buz Asası menzili +%8 | — | menzil artışı + karşı stat |
| 17 | Kalkan | Buz Pisti | Etkileşim | Düşman 30 birim daha kayar; çarptığı düşmanlara %20 güç ve 15 birim itme | 2 sn | kaydırma |
| 18 | Sihirli Küre | Serin Kalp | Kalıcı | Kürenin mana kalkanı %15 → %16 güç; Buz Asası yavaşlatma süresi +0,5 sn | — | kalkan artışı + karşı stat |
| 19 | Pompalı Tüfek | Kırağı Saçması | Kalıcı | Pompalı 6 yerine 7 saçma atar; Buz Asası kırağı alanı 52 → 58 birim | — | ek saçma + karşı stat |
| 20 | Hafif Makineli Tüfek | Soğutucu | Kalıcı | Makineli doldurma süresi %8 kısa; Buz Asası saldırı hızı +%5 | — | doldurma kısaltma + karşı stat |

## Bıçak eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 21 | Ateş Asası | Dağlama | Etkileşim | Düşmandaki yanmanın kalan hasarı tek seferde çıkar (yanma biter) | düşman başına 3 sn | yanma patlatma |
| 22 | Yıldırım Asası | Statik Yük | Etkileşim | Düşman 3 sn "yüklü": bu sürede ölürse yakındaki 2 düşmana %40 güç elektrik boşalır | düşman başına 3 sn | ölümde zincir |
| 23 | Tabanca | Silahşor Dansı | Kalıcı | Bıçak ve Tabanca saldırı hızı +%5 | — | saldırı hızı |
| 24 | Zehir Asası | Zehirli Kenar | Kalıcı | Bıçak darbeleri zehirler (yarı güçte zehir) | — | zehirleme |
| 25 | Tüfek | Zayıf Nokta | Etkileşim | Düşman 3 sn boyunca Tüfek'ten ve Bıçak'tan +%12 hasar alır | düşman başına 3 sn | kırılganlık + karşı stat |
| 26 | Arcane Asası | Rün Kesiği | Kalıcı | Bıçak'ın alan hasarı yarıçapı +%8; Arcane yarık alanı 45 → 51 birim | — | yarıçap artışı + karşı stat |
| 27 | Yay | Avcı İkilisi | Etkileşim | Düşman 3 sn içinde ölürse en yakın düşmana kendiliğinden 1 ok fırlar (%50 güç) | 1 sn | ölümde ek mermi |
| 28 | Arbalet | Cıvata Patlatma | Etkileşim | Cıvata saplı düşmana Bıçak vurunca cıvata patlar: düşman ve 40 birim içindekiler %40 güç | düşman başına 3 sn | patlama |
| 29 | Çakram | Geri Dönen Bıçak | Kalıcı | Çakram her döndüğünde Bıçak'ın sonraki darbesi +%20 hasar; Bıçak'ın 3. vuruş patlatmasından sonra Çakram'ın sonraki sekmesi +%20 hasar | — | sonraki vuruş güçlendirme + karşı stat |
| 30 | Dinamit | Kıvılcım Kesiği | Kalıcı | Bıçak darbeleri %15 ihtimalle küçük patlama yapar (40 birim, %25 güç) | — | patlama |
| 31 | Tırpan | Çift Kesik | Kalıcı | Bıçak ve Tırpan'ın alan yarıçapı +%8 | — | yarıçap artışı |
| 32 | Balyoz | Kırık Zırh | Etkileşim | Düşman 3 sn boyunca her kaynaktan %10 fazla hasar alır | düşman başına 4 sn | kırılganlık (genel) |
| 33 | Uzunkılıç | Kılıç Ustası | Kalıcı | Uzunkılıç'ın çevre payı %70 → %80; Bıçak kanama yığın sınırı 5 → 6 | — | alan payı artışı + karşı stat |
| 34 | Gökkuşağı Asası | Göz Kamaştırma | Etkileşim | Düşman ve yakınındaki 2 düşman 1 sn hasar veremez | düşman başına 4 sn | kamaştırma |
| 35 | Mızrak | Uzun ve Kısa | Kalıcı | Bıçak menzili +10; Mızrak cirit menzili 280 → 310 birim | — | menzil artışı + karşı stat |
| 36 | Kalkan | Kalkan Arkası | Kalıcı | Bıçak kritik şansı +%5; Kalkan darbe hasarı +%10 | — | kritik + karşı stat |
| 37 | Sihirli Küre | Denge Kesiği | Kalıcı | Her Bıçak isabeti en boş oyuncuya %1 güç kadar kalkan verir (saniyede en çok 1) | — | kalkan akışı |
| 38 | Pompalı Tüfek | Dipçik | Etkileşim | Düşman ve yanındaki 2 düşman 25 birim geri itilir | düşman başına 3 sn | itme |
| 39 | Hafif Makineli Tüfek | Kurşun Yağmuru | Kalıcı | Makineli 60 birim içindeki düşmanlara +%10 hasar; Bıçak saldırı hızı +%5 | — | mesafeye bağlı hasar + karşı stat |

## Ateş Asası eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 40 | Yıldırım Asası | Aşırı Yük | Etkileşim | Düşmanda patlama (60 birim, %30 güç), çevredekiler 20 birim itilir | düşman başına 3 sn | patlama + itme |
| 41 | Tabanca | Akkor Mermi | Kalıcı | Tabanca mermileri düşmanı tutuşturur (yarı güçte yanma) | — | tutuşturma |
| 42 | Zehir Asası | Zehir Tutuşması | Etkileşim | Zehrin kalan hasarı tek seferde patlar, yakındaki 2 düşmana yarısı sıçrar (zehir biter) | düşman başına 3 sn | zehir patlatma |
| 43 | Tüfek | Fosfor | Kalıcı | Tüfek mermisi vurduğu düşmanı ve arkasındaki hattı tutuşturur (yarı güçte yanma) | — | hat tutuşturma |
| 44 | Arcane Asası | Alev Rünü | Aralıklı | Arcane'in bir atışı ateş topu olur: 50 birim alan, %40 güç, tutuşturur | her 4 sn | mermi dönüşümü |
| 45 | Yay | Alevli Ok | Kalıcı | Oklar düşmanı tutuşturur (yarı güçte yanma); uzaktan yakabilirsin | — | tutuşturma |
| 46 | Arbalet | Kundak Cıvatası | Etkileşim | Yanan düşmana cıvata isabet edince yanma 1 sn uzar, yanma hasarı +%20; balista oku yanan düşmana %15 fazla vurur | düşman başına 4 sn | yanma uzatma + karşı stat |
| 47 | Çakram | Ateş Çemberi | Kalıcı | Çakram gidiş-dönüş yolunda değdiği herkesi tutuşturur (yarı güçte yanma) | — | yol tutuşturma |
| 48 | Dinamit | Kısa Fitil | Kalıcı | Dinamit patladıktan sonra çevresinde 2 küçük patlama daha olur (40 birim, %15 güç) | — | patlama bölünmesi |
| 49 | Tırpan | Kor Tırpan | Kalıcı | Tırpan'ın çevre alanındakiler tutuşur (yarı güçte yanma) | — | alan tutuşturma |
| 50 | Balyoz | Kor Saçma | Etkileşim | Yanan düşmandan 3 kor parçası çevreye saçılır (her biri %15 güç) | düşman başına 3 sn | kor çemberi |
| 51 | Uzunkılıç | Ateş Kesiği | Kalıcı | Her savuruştan kısa bir alev dalgası 40 birim ileri gider (%15 güç) | — | dalga |
| 52 | Gökkuşağı Asası | Gün Batımı | Kalıcı | Gökkuşağı ışınının tuttuğu düşman tutuşur (yarı güçte yanma); Ateş Asası gözü kamaşmış düşmana %15 fazla vurur | — | tutuşturma + koşullu hasar |
| 53 | Mızrak | Alevli Mızrak | Kalıcı | Mızrak hattındakiler tutuşur (yarı güçte yanma) | — | hat tutuşturma |
| 54 | Kalkan | Sıcak Kalkan | Kalıcı | Oyuncuya değen düşmanlar tutuşur | — | dokunma etkisi |
| 55 | Sihirli Küre | Kor Kalbi | Kalıcı | Yanan düşman öldüğünde en boş oyuncuya %2 güç kadar kalkan (saniyede en çok 1) | — | ölümde kalkan |
| 56 | Pompalı Tüfek | Ejder Nefesi | Kalıcı | Pompalı saçmaları düşmanı tutuşturur (yarı güçte yanma) | — | tutuşturma |
| 57 | Hafif Makineli Tüfek | Isınmış Namlu | Kalıcı | Makineli ateş hızı tırmanışı %20 hızlı; Ateş Asası püskürtmesi %8 daha sık vurur | — | tırmanış hızlanması + karşı stat |

## Yıldırım Asası eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 58 | Tabanca | Şok Mermisi | Kalıcı | Tabanca mermileri %15 ihtimalle düşmanı 0,3 sn sersemletir | — | sersemletme |
| 59 | Zehir Asası | Asit Pil | Etkileşim | Zehirli düşmana elektrik değince zehir hasarı 3 sn boyunca +%20; Yıldırım zinciri o düşmandan atlarken %15 fazla vurur | düşman başına 3 sn | zehir güçlendirme + karşı stat |
| 60 | Tüfek | Ray Tüfeği | Aralıklı | Tüfek'in bir mermisi menzil sonuna kadar hattaki herkesi deler (arkadakilere %50) | her 5 sn | tam delme |
| 61 | Arcane Asası | Fırtına Rünü | Kalıcı | Arcane mermileri isabette 1 düşmana zincirlenir (%25 güç) | — | zincir |
| 62 | Yay | Yıldırım Oku | Kalıcı | Oklar %20 ihtimalle yakındaki 2 düşmana yıldırım düşürür (%25 güç) | — | yıldırım çağırma |
| 63 | Arbalet | Mıknatıs Cıvata | Etkileşim | Düşmanın çevresindeki (80 birim) düşmanlar 20 birim ona çekilir | düşman başına 4 sn | çekme |
| 64 | Çakram | Elektrik Halkası | Kalıcı | Çakram yolunda değdiği düşmanlara %10 güç şok | — | yol etkisi |
| 65 | Dinamit | Elektrik Fırtınası | Kalıcı | Dinamit patlamasındaki düşmanlar 0,6 sn sersemler | — | alan sersemletme |
| 66 | Tırpan | Statik Tırpan | Kalıcı | Tırpan: darbesi ana hedeften 1 düşmana şimşek atlatır (%20 güç). Yıldırım: kanayan düşmana atlayan zincir %20 fazla vurur | — | özellik tetikleme + koşullu hasar |
| 67 | Balyoz | Gök Gürültüsü | Etkileşim | Düşmanın çevresindeki (90 birim) herkese %25 güç ve 0,2 sn sersemletme | düşman başına 4 sn | patlama + sersemletme |
| 68 | Uzunkılıç | İletken Çelik | Kalıcı | Savuruşun vurduğu her düşmandan %20 ihtimalle 1 düşmana kıvılcım sıçrar (%15 güç) | — | zincir |
| 69 | Gökkuşağı Asası | Plazma Düğümü | Etkileşim | Düşman 2 sn boyunca iki ışından +%12 hasar alır | düşman başına 3 sn | kırılganlık |
| 70 | Mızrak | Şimşek Mızrağı | Kalıcı | Mızrak hattındakiler %20 ihtimalle 0,3 sn sersemler | — | hat sersemletme |
| 71 | Kalkan | Şok Darbesi | Kalıcı | Kalkan'ın itmesi 45 → 55 birim; Yıldırım zincirinin atlama hasarı ışının %50'si → %55'i | — | itme artışı + karşı stat |
| 72 | Sihirli Küre | Kutup Yükü | Kalıcı | Yıldırım ışını hasarının %2'si en boş oyuncuya kalkan olur | — | hasardan kalkan |
| 73 | Pompalı Tüfek | Şok Saçması | Kalıcı | Her saçma isabeti %10 ihtimalle yakındaki 1 düşmana kıvılcım atar (%10 güç) | — | zincir (saçma) |
| 74 | Hafif Makineli Tüfek | Dinamo | Kalıcı | Her 15 makineli mermisinde bir yakındaki düşmana yıldırım düşer (%30 güç) | — | periyodik yıldırım |

## Tabanca eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 75 | Zehir Asası | Zehir Kovanı | Kalıcı | Tabanca mermileri zehirler (yarı güçte zehir) | — | zehirleme |
| 76 | Tüfek | Mermi Kemeri | Kalıcı | Tabanca ve Tüfek şarjörü +1 mermi | — | şarjör artışı |
| 77 | Arcane Asası | Rün Mermisi | Etkileşim | Düşman 3 sn içinde ölürse Tabanca'ya 2 mermi döner ve Arcane'in sonraki yarığı 1 isabet erken açılır | 2 sn | ölümde mermi + karşı stat |
| 78 | Yay | Kovboy ve Avcı | Kalıcı | Tabanca doldururken Yay saldırı hızı +%12; Yay'ın yelpazesi çıkınca Tabanca 1,5 sn %10 hızlı ateş eder | — | doldururken bonus + karşı stat |
| 79 | Arbalet | Çift Tetik | Aralıklı | Arbalet bir atışta 2 cıvata atar (ikincisi %50) | her 4 sn | ek mermi |
| 80 | Çakram | Sekmeli Kurşun | Kalıcı | Tabanca mermileri %15 ihtimalle isabetten sonra 1 düşmana seker (%50); Çakram sekme hasarı %40 → %48 | — | sekme + karşı stat |
| 81 | Dinamit | Barut Kokusu | Aralıklı | Dinamit patlayınca Tabanca şarjörü anında dolar | en sık 6 sn'de bir | anında doldurma |
| 82 | Tırpan | Yakın Atış | Kalıcı | Tabanca 60 birim içindeki düşmanlara +%10 hasar; Tırpan savuruş alanı +%6 | — | mesafeye bağlı hasar + karşı stat |
| 83 | Balyoz | Ezik Zırh | Etkileşim | Düşman 3 sn boyunca Tabanca'dan +%15, Balyoz'dan +%8 hasar alır | düşman başına 3 sn | kırılganlık + karşı stat |
| 84 | Uzunkılıç | Kılıç ve Kurşun | Kalıcı | Tabanca mermileri 1 düşman deler (%50 hasarla); Uzunkılıç rüzgâr dalgası ihtimali %50 → %55 | — | delme + karşı stat |
| 85 | Gökkuşağı Asası | Renkli Kurşun | Kalıcı | Tabanca mermisi isabette yakındaki 1 düşmana ışık saçar (%20 güç) | — | saçılma |
| 86 | Mızrak | Süngü Hücumu | Kalıcı | Tabanca Seri Parmak yığınları 0,75 sn daha uzun sürer; Mızrak cirit menzili 280 → 310 birim | — | seri parmak süresi + cirit menzili |
| 87 | Kalkan | Siper | Kalıcı | Tabanca doldururken oyuncu %10 az hasar alır | — | hasar azaltma |
| 88 | Sihirli Küre | Şanslı Kurşun | Kalıcı | Tabanca kritik şansı +%5; Küre vuruş başına kalkan %15 → %16 güç | — | kritik + kalkan artışı |
| 89 | Pompalı Tüfek | Dolu Fişeklik | Kalıcı | Pompalı şarjörü 7 → 8 fişek; Tabanca Seri Parmak yığın sınırı 5 → 6 | — | şarjör artışı + karşı stat |
| 90 | Hafif Makineli Tüfek | Kurşun Seli | Kalıcı | Makineli şarjörü 30 → 34 mermi; Tabanca şarjörü 6 → 7 mermi | — | şarjör artışı + karşı stat |

## Zehir Asası eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 91 | Tüfek | Zehir İğnesi | Kalıcı | Tüfek mermisi vurduğu düşmanı ve arkasındaki 1 düşmanı zehirler (yarı güçte zehir) | — | hat zehirleme |
| 92 | Arcane Asası | Simya | Kalıcı | Zehir Asası zehri 1 sn daha uzun sürer; Arcane yarık patlaması hasarı +%10 | — | zehir uzatma + karşı stat |
| 93 | Yay | Avcı Zehri | Etkileşim | Zehirli düşmana ok isabet edince 2 sn %20 yavaşlar | düşman başına 3 sn | yavaşlatma |
| 94 | Arbalet | Zehir Çivisi | Etkileşim | Düşman 0,5 sn çivilenir; çivili iken zehir iki kat işler | düşman başına 4 sn | çivileme |
| 95 | Çakram | Zehir Dönüşü | Kalıcı | Çakram dönüş yolunda değdiklerini zehirler (yarı güçte zehir) | — | yol zehirleme |
| 96 | Dinamit | Zehir Bombası | Etkileşim | Sonraki dinamit patlamasındaki zehirli düşmanlar zehrin kalan hasarını anında alır | 5 sn | alan zehir patlatma |
| 97 | Tırpan | Zehirli Tırpan | Kalıcı | Tırpan'ın çevre alanındakiler zehirlenir (yarı güçte zehir) | — | alan zehirleme |
| 98 | Balyoz | Zehir Sızıntısı | Etkileşim | Düşman 3 sn içinde ölürse zehri yakındaki 2 düşmana geçer | 1 sn | ölümde yayma |
| 99 | Uzunkılıç | Zayıflatma | Etkileşim | Zehirli düşmanlar Uzunkılıç'tan +%10 hasar alır; rüzgâr dalgasının değdiği düşmanların zehri %10 fazla işler | — | kırılganlık + karşı stat |
| 100 | Gökkuşağı Asası | Renk Zehri | Kalıcı | Gökkuşağı saçılması zehirler (yarı güçte zehir) | — | saçılmaya zehir |
| 101 | Mızrak | Zehirli Uç | Kalıcı | Mızrak hattındakiler zehirlenir (yarı güçte zehir) | — | hat zehirleme |
| 102 | Kalkan | Zehirli Diken | Kalıcı | Kalkan darbesi vurduğu herkesi zehirler (yarı güçte zehir) | — | zehirleme |
| 103 | Sihirli Küre | Zehir ve Şifa | Kalıcı | Zehirli düşman öldüğünde oyuncu %1 can kazanır (saniyede en çok 1) | — | can kazanma |
| 104 | Pompalı Tüfek | Zehir Saçması | Kalıcı | Pompalı saçmaları zehirler (yarı güçte zehir) | — | zehirleme |
| 105 | Hafif Makineli Tüfek | Kronik | Etkileşim | Makineli isabeti zehirli düşmanın zehrini 0,2 sn uzatır (zehir başına en çok 2 sn); Makineli zehirli düşmana %10 fazla vurur | — | zehir uzatma + karşı stat |

## Tüfek eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 106 | Arcane Asası | Güdümlü Atış | Kalıcı | Tüfek mermisi isabetten sonra en yakın düşmana yön değiştirir (%40) | — | sekme |
| 107 | Yay | Uzak Göz | Kalıcı | Tüfek ve Yay menzili +%8 | — | menzil artışı |
| 108 | Arbalet | Delici Cıvata | Kalıcı | Cıvatalar 1 düşman deler (%50 hasarla) | — | delme |
| 109 | Çakram | Geri Sayım | Aralıklı | Çakram döndüğünde Tüfek'e 2 mermi döner | en sık 3 sn'de bir | mermi iadesi |
| 110 | Dinamit | Topçu | Aralıklı | Tüfek'in bir mermisi isabette patlar (60 birim, %60 güç) | her 5 sn | patlayan mermi |
| 111 | Tırpan | Av ve Avcı | Etkileşim | Düşman 3 sn içinde ölürse Tüfek doldurma süresi 0,5 sn kısalır ve Tırpan'ın sonraki darbesi %20 geniş olur | 2 sn | ölümde doldurma + karşı stat |
| 112 | Balyoz | Ağır Darbe | Etkileşim | Düşman 40 birim geri fırlar, çarptığı düşmanlara %25 güç | düşman başına 4 sn | fırlatma |
| 113 | Uzunkılıç | Düello | Kalıcı | Savuruş 3 ya da daha çok düşmana değerse Tüfek'in sonraki mermisi +%20; Tüfek mermisi 3 düşman delerse Uzunkılıç'ın sonraki savuruşu +%20 | — | sonraki vuruş güçlendirme + karşı stat |
| 114 | Gökkuşağı Asası | Prizmatik Mercek | Aralıklı | Tüfek mermisi isabette 3 ışına bölünür (her biri %25 güç) | her 4 sn | bölünme |
| 115 | Mızrak | Uzun Hat | Kalıcı | Tüfek mermileri 1 düşman deler (%60 hasarla); Mızrak cirit hasarı %90 → %100 güç | — | delme + karşı stat |
| 116 | Kalkan | Siper Atışı | Kalıcı | Oyuncu yürümezken Tüfek +%10 hasar ve Kalkan'ın önden gelen menzilli hasar azaltması %30 → %35 | — | duruşa bağlı hasar + karşı stat |
| 117 | Sihirli Küre | Sakin Nefes | Kalıcı | Tüfek doldurma süresi %10 kısa; Küre vuruş başına kalkan %15 → %16 güç | — | doldurma kısaltma + karşı stat |
| 118 | Pompalı Tüfek | Av Tüfeği | Kalıcı | Pompalı saçmaları %15 daha az dağılır; Tüfek'in delinenlere verdiği hasar %70 → %78 | — | dağılma azaltma + karşı stat |
| 119 | Hafif Makineli Tüfek | Bastırma Ateşi | Kalıcı | Makineli mermileri düşmanı 1,5 sn %12 yavaşlatır | — | yavaşlatma |

## Arcane Asası eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 120 | Yay | Büyülü Yay | Kalıcı | Yay'ın ok çekme süresi %10 kısa; Arcane yarığı 0,1 sn erken patlar (0,8 → 0,7 sn) | — | çekme kısaltma + karşı stat |
| 121 | Arbalet | Rün Cıvatası | Etkileşim | Düşman 1,5 sn sonra rün patlamasıyla patlar (60 birim, %35 güç) | düşman başına 3 sn | gecikmeli patlama |
| 122 | Çakram | Büyülü Dönüş | Aralıklı | Çakram iki kez gidip döner | her 5 sn | tekrar atış |
| 123 | Dinamit | Takımyıldızı | Aralıklı | Dinamit atışında ikinci bir hedefe ek dinamit (%50) | her 3. atış | ek mermi |
| 124 | Tırpan | Ruh Tırpanı | Kalıcı | Tırpan'ın alan yarıçapı +%8; Arcane yarık alanı 45 → 51 birim | — | yarıçap artışı + karşı stat |
| 125 | Balyoz | Çekim Rünü | Etkileşim | Düşmanın çevresindeki (100 birim) düşmanlar 25 birim ona çekilir | düşman başına 4 sn | çekme |
| 126 | Uzunkılıç | Uçan Kılıç | Aralıklı | Savuruştan bir hayalet kılıç en yakın düşmana uçar (%50 güç) | her 3 sn | ek mermi |
| 127 | Gökkuşağı Asası | Spektrum | Kalıcı | Gökkuşağı ışını ilk düşmanda durmaz, 1 düşman daha geçer (%50 hasarla) | — | ışın delme |
| 128 | Mızrak | Hayalet Mızrak | Kalıcı | Mızrak hattının sonunda hayalet mızrak bir kez daha vurur (%40) | — | tekrar vuruş |
| 129 | Kalkan | Büyü Kalkanı | Aralıklı | Oyuncuya %12 güç kadar kalkan | her 8 sn | kalkan |
| 130 | Sihirli Küre | Büyülü Sayfalar | Kalıcı | Kürenin atışı 1 düşmana daha seker (%50 hasarla) | — | sekme |
| 131 | Pompalı Tüfek | Büyülü Saçma | Kalıcı | Saçmalar %15 ihtimalle 1 düşmana seker (%50) | — | sekme |
| 132 | Hafif Makineli Tüfek | Büyü Mermisi | Kalıcı | Her 8. makineli mermisi güdümlü büyü mermisi olur (%50 güç) | — | mermi dönüşümü |

## Yay eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 133 | Arbalet | Okçu Birliği | Kalıcı | Yay ve Arbalet atış hızı +%6 | — | saldırı hızı |
| 134 | Çakram | Avcının Dönüşü | Aralıklı | Çakram döndüğünde 1 ok çekme süresi olmadan fırlar | en sık 2 sn'de bir | ek mermi |
| 135 | Dinamit | Işık Oku | Kalıcı | Oklar %15 ihtimalle küçük patlama yapar (40 birim, %25 güç) | — | patlayan mermi |
| 136 | Tırpan | Av Tuzağı | Etkileşim | Düşman 2 sn %25 yavaşlar | düşman başına 3 sn | yavaşlatma |
| 137 | Balyoz | Kemik Ok | Etkileşim | Düşman 3 sn boyunca oklardan ve Balyoz'dan +%12 hasar alır | düşman başına 3 sn | kırılganlık + karşı stat |
| 138 | Uzunkılıç | Şövalye ve Okçu | Kalıcı | Savuruşun vurduğu her düşman sonraki oka +%4 hasar ekler (en çok %20); her ok isabeti sonraki savuruşa +%4 hasar ekler (en çok %20) | — | güç biriktirme + karşı stat |
| 139 | Gökkuşağı Asası | Gökkuşağı Oku | Kalıcı | Yay: gözü kamaşmış düşmana oklar %12 fazla vurur. Gökkuşağı: yelpaze oklarının vurduğu düşmanların kamaşma sayacı 0,5 sn ilerler | — | koşullu hasar + kamaşma sayacı |
| 140 | Mızrak | Cirit | Kalıcı | Oklar %20 ihtimalle 1 düşman deler; Mızrak cirit menzili 280 → 310 birim | — | delme + karşı stat |
| 141 | Kalkan | Kalkan Duvarı | Kalıcı | Yay menzili +%8; Kalkan'ın önden gelen menzilli hasar azaltması %30 → %35 | — | menzil + hasar azaltma |
| 142 | Sihirli Küre | Denge Oku | Kalıcı | Yay yan ok hasarı %60 → %68; Küre'nin hasara dönen kalkanı %40 → %45 güç | — | yan ok hasarı + yin hasarı |
| 143 | Pompalı Tüfek | Saçma Ok | Aralıklı | Bir ok 3'e bölünerek fırlar (her biri %50) | her 4 sn | çoklu mermi |
| 144 | Hafif Makineli Tüfek | Ok Yağmuru | Aralıklı | Makineli'nin vurduğu düşmanın çevresine 3 ok yağar (her biri %15 güç) | her 4 sn | yağmur |

## Arbalet eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 145 | Çakram | Ağır Dönüş | Kalıcı | Arbalet: Çakram'ın sektiği her düşman balista sayacını 1 ilerletir (atış başına en çok 1). Çakram: balista okunun düştüğü alandaki düşmanlara sekme %15 fazla vurur | — | sayaç ilerletme + koşullu hasar |
| 146 | Dinamit | Kundaklı Cıvata | Kalıcı | Cıvatalar isabette 2 kıvılcım saçar (her biri %15 güç) | — | kıymık yelpazesi |
| 147 | Tırpan | Yarık | Kalıcı | Tırpan: balista okunun düştüğü alandakiler 3 sn kanar (yarı güçte Tırpan kanaması). Arbalet: kanayan düşmana balista oku %15 fazla vurur | — | kanama + koşullu hasar |
| 148 | Balyoz | Çekiç ve Çivi | Etkileşim | Düşman 0,6 sn çivilenir ve %30 güç alır | düşman başına 4 sn | çivileme |
| 149 | Uzunkılıç | Şövalye Arbaleti | Kalıcı | Arbalet balista hasarı %150 → %165 güç; Uzunkılıç rüzgâr dalgası ihtimali %50 → %55 | — | balista hasarı + dalga ihtimali |
| 150 | Gökkuşağı Asası | Işık Çivisi | Kalıcı | Cıvatalar isabette yanlara 2 ışık huzmesi çıkarır (her biri %15 güç) | — | yan huzme |
| 151 | Mızrak | Zıpkın | Etkileşim | Düşman 30 birim itilir, çarptığı düşmanlara %20 güç | düşman başına 3 sn | itme |
| 152 | Kalkan | Kale | Kalıcı | Arbalet balista alanı 70 → 78 birim; Kalkan darbe hasarı +%10 | — | balista alanı + darbe hasarı |
| 153 | Sihirli Küre | Denge Cıvatası | Kalıcı | Her cıvata isabeti en boş oyuncuya %2 güç kadar kalkan verir | — | kalkan |
| 154 | Pompalı Tüfek | Çifte Yük | Kalıcı | Arbalet: Pompalı'nın 100 birim içindeki her isabetli atışı balista sayacını 1 ilerletir. Pompalı: balista okunun düştüğü alandaki düşmanlara saçmalar %15 fazla vurur | — | sayaç ilerletme + koşullu hasar |
| 155 | Hafif Makineli Tüfek | Ağır Destek | Kalıcı | Makineli doldururken Arbalet atış hızı +%15; balista oku düşünce Makineli 1,5 sn %10 hızlı ateş eder | — | doldururken bonus + karşı stat |

## Çakram eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 156 | Dinamit | Dönen Fitil | Aralıklı | Çakram döndüğü noktada patlar (50 birim, %35 güç) | her 4 sn | patlama |
| 157 | Tırpan | Döner Bıçak | Kalıcı | Çakram: sektiği düşmanları kanatır (yarı güçte Tırpan kanaması). Tırpan: Çakram döndüğünde sonraki Tırpan darbesi %15 geniş olur | — | kanama + alan artışı |
| 158 | Balyoz | Sarsan Dönüş | Kalıcı | Balyoz'un alan yarıçapı +%8; Çakram sekme menzili 100 → 115 birim | — | yarıçap artışı + karşı stat |
| 159 | Uzunkılıç | Kılıç Fırlatma | Aralıklı | Savuruş bir kez daha vurur (%40) | her 4 sn | tekrar vuruş |
| 160 | Gökkuşağı Asası | Işık Çemberi | Aralıklı | Çakram dönüşte ikiye bölünür (ikincisi %40, en yakın düşmana) | her 4 sn | bölünme |
| 161 | Mızrak | Dönen Mızrak | Kalıcı | Çakram %35 ihtimalle 1 düşman deler; Mızrak cirit hasarı %90 → %100 güç | — | delme + karşı stat |
| 162 | Kalkan | Kalkan Fırlatma | Kalıcı | Çakram çarptığı düşmanı 15 birim iter | — | itme |
| 163 | Sihirli Küre | Dönen Denge | Kalıcı | Çakram her döndüğünde oyuncuya %1 güç kadar kalkan | — | kalkan |
| 164 | Pompalı Tüfek | Saçma Dönüş | Aralıklı | Çakram döndüğünde Pompalı'ya 1 fişek | en sık 3 sn'de bir | mermi iadesi |
| 165 | Hafif Makineli Tüfek | Hızlı Dönüş | Kalıcı | Çakram atış hızı +%5; Makineli şarjörü 30 → 34 mermi | — | atış hızı + şarjör |

## Dinamit eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 166 | Tırpan | Patlayan Kesik | Kalıcı | Tırpan'ın ikinci darbesi %20 ihtimalle küçük patlama yapar (40 birim, %20 güç) | — | patlama |
| 167 | Balyoz | Sarsıntı Dalgası | Etkileşim | Düşmanın çevresindeki düşmanlar 40 birim dışa itilir | düşman başına 4 sn | dışa itme |
| 168 | Uzunkılıç | Ateşleme | Kalıcı | Dinamit kıvılcım yağmuru 0,5 sn uzun sürer; Uzunkılıç rüzgâr dalgası hasarı %75 → %83 güç | — | yağmur süresi + dalga hasarı |
| 169 | Gökkuşağı Asası | Renk Yağmuru | Kalıcı | Dinamit kıvılcım alanı 45 → 52 birim; Gökkuşağı kamaşması 0,25 sn uzun sürer | — | kıvılcım alanı + kamaşma süresi |
| 170 | Mızrak | Roket Mızrak | Aralıklı | Mızrak hattının sonunda patlama (50 birim, %35 güç) | her 3 sn | hat sonu patlama |
| 171 | Kalkan | Geri Tepme | Aralıklı | Kalkan darbesi önündeki koni boyunca patlar (%25 güç) | her 4 sn | koni patlama |
| 172 | Sihirli Küre | Kutlama | Kalıcı | Dinamit patlamasında vurulan her düşman için en boş oyuncuya %1 güç kadar kalkan (en çok %5) | — | sayıya göre kalkan |
| 173 | Pompalı Tüfek | Patlayan Saçma | Kalıcı | Saçmalar %10 ihtimalle küçük patlar (20 birim, %10 güç) | — | patlayan mermi |
| 174 | Hafif Makineli Tüfek | Cephane Sandığı | Kalıcı | Her dinamit atışında Makineli şarjörüne 3 mermi eklenir; Makineli en yüksek hızdayken kıvılcım yağmuru %10 daha sık patlar | — | mermi iadesi + karşı bonus |

## Tırpan eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 175 | Balyoz | Vahşi Kombo | Kalıcı | Tırpan: sismik dalganın sarstığı düşmanlar kanar (yarı güçte Tırpan kanaması). Balyoz: kanayan düşmana vurunca dalga ihtimali %40 → %46 | — | kanama + dalga ihtimali |
| 176 | Uzunkılıç | Çapraz Kesik | Etkileşim | Düşman ve çevresindeki 3 düşmana %25 güç ek kesik | düşman başına 3 sn | alan ek hasar |
| 177 | Gökkuşağı Asası | Hilal | Aralıklı | Tırpan darbesinden hilal biçimli ışık dalgası 80 birim ileri gider (%30 güç) | her 3 sn | dalga |
| 178 | Mızrak | Uzun Sap | Kalıcı | Tırpan menzili +15; Mızrak saplama menzili +%6 | — | menzil artışı + karşı stat |
| 179 | Kalkan | Diken Kalkan | Kalıcı | Oyuncuya değen düşmanlar %10 güç kesik alır | — | dokunma hasarı |
| 180 | Sihirli Küre | Ruh Hasadı | Kalıcı | Tırpan hasarının %0,5'i can olur | — | can çalma |
| 181 | Pompalı Tüfek | Yakın Mesafe | Kalıcı | Pompalı 80 birim içindeki düşmanlara +%10 hasar; Tırpan can emmesi %1 → %1,5 | — | mesafeye bağlı hasar + karşı stat |
| 182 | Hafif Makineli Tüfek | Kesik ve Kurşun | Etkileşim | Düşman 3 sn boyunca Makineli'den ve Tırpan'dan +%12 hasar alır | düşman başına 3 sn | kırılganlık + karşı stat |

## Balyoz eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 183 | Uzunkılıç | Ezici Savuruş | Kalıcı | Uzunkılıç savuruşu vurduklarını 10 birim iter; Balyoz dalgasının itmesi 20 → 30 birim | — | itme + karşı stat |
| 184 | Gökkuşağı Asası | Kırık Işık | Kalıcı | Balyoz sismik dalga ihtimali %40 → %44; Gökkuşağı'nın boss/elit zayıflatması %20 → %23 | — | dalga ihtimali + zayıflatma |
| 185 | Mızrak | Kazık | Etkileşim | Düşman 0,5 sn yere çakılır | düşman başına 4 sn | çivileme |
| 186 | Kalkan | Örs | Etkileşim | Kalkan'ın ittiği düşmanlar 2 sn boyunca Balyoz'dan, Balyoz dalgasının sarstıkları 2 sn boyunca Kalkan'dan +%12 hasar alır | 3 sn | kırılganlık + karşı stat |
| 187 | Sihirli Küre | Kutsal Çekiç | Aralıklı | Oyuncu ve en boş oyuncu %2 can kazanır | her 8 sn | can kazanma |
| 188 | Pompalı Tüfek | Kırıcı Saçma | Kalıcı | Pompalı saçmaları düşmanları 8 birim iter; Balyoz dalgası 4 yerine 5 düşmana vurur | — | itme + karşı stat |
| 189 | Hafif Makineli Tüfek | Sarsılmış Hedefler | Etkileşim | Balyoz'un vurduğu düşmanlar 2 sn boyunca Makineli'den +%12 hasar alır; Makineli'nin vurduğu düşmanlara Balyoz dalgası 2 sn %12 fazla vurur | — | kırılganlık (alan) + karşı stat |

## Uzunkılıç eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 190 | Gökkuşağı Asası | Işık Kılıcı | Kalıcı | Uzunkılıç rüzgâr dalgasının boyu ve menzili +%12; Gökkuşağı ışın menzili +%8 | — | dalga boyu + ışın menzili |
| 191 | Mızrak | Şövalye Hücumu | Kalıcı | Uzunkılıç: cirit atıldıktan sonraki savuruş kesin rüzgâr dalgası çıkarır. Mızrak: rüzgâr dalgasının savurduğu düşmanlara cirit %15 fazla vurur | — | özellik tetikleme + koşullu hasar |
| 192 | Kalkan | Klasik İkili | Kalıcı | Uzunkılıç rüzgâr dalgasının itmesi 60 → 70 birim; Kalkan'ın önden gelen menzilli hasar azaltması %30 → %35 | — | dalga itmesi + hasar azaltma |
| 193 | Sihirli Küre | Paladin | Kalıcı | Savuruşun vurduğu her düşman için %0,3 güç kadar kalkan (savuruş başına en çok %2) | — | sayıya göre kalkan |
| 194 | Pompalı Tüfek | Süvari | Kalıcı | Pompalı 6 yerine 7 saçma atar; Uzunkılıç rüzgâr dalgası hasarı %75 → %83 güç | — | saçma + dalga hasarı |
| 195 | Hafif Makineli Tüfek | Koruma Ateşi | Kalıcı | Makineli ateş ederken Uzunkılıç saldırı hızı +%5; rüzgâr dalgası çıkınca Makineli şarjörüne 2 mermi eklenir | — | saldırı hızı + karşı stat |

## Gökkuşağı Asası eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 196 | Mızrak | Işık Mızrağı | Aralıklı | Mızrak hattındakiler 1 sn kamaşır (hasar veremez) | her 5 sn | kamaştırma |
| 197 | Kalkan | Ayna Kalkan | Kalıcı | Oyuncuya gelen düşman mermilerinin %10'u geri yansır; Gökkuşağı kamaşması için gereken süre 3 → 2,7 sn | — | yansıtma + karşı stat |
| 198 | Sihirli Küre | Aydınlanma | Kalıcı | Kürenin kalkanı ikinci bir oyuncuya da %30 etkiyle gider (tek başınaysan +%10) | — | kalkan |
| 199 | Pompalı Tüfek | Renk Saçması | Kalıcı | Pompalı: gözü kamaşmış düşmana saçmaların hepsi isabet eder (uzaklık kaybı yok). Gökkuşağı: Pompalı'nın 100 birim içindeki her isabeti kamaşma sayacını 0,5 sn ilerletir | — | koşullu isabet + kamaşma sayacı |
| 200 | Hafif Makineli Tüfek | Lazer Gösterisi | Kalıcı | Makineli mermilerinin %15'i 1 düşman deler; Gökkuşağı ışın menzili +%8 | — | delme + karşı stat |

## Mızrak eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 201 | Kalkan | Falanks | Kalıcı | Mızrak: Kalkan darbesi cirit sayacını 1 ilerletir. Kalkan: ciritin vurduğu düşmanlar 3 sn Kalkan'dan %15 fazla hasar alır | — | sayaç ilerletme + koşullu hasar |
| 202 | Sihirli Küre | Kutsal Mızrak | Kalıcı | Mızrak hattında vurulan her düşman için %0,5 güç kadar kalkan (en çok %3) | — | sayıya göre kalkan |
| 203 | Pompalı Tüfek | Süngülü Pompalı | Kalıcı | Pompalı konisi %20 dar ama +%10 hasar; Mızrak saplama menzili +%6 | — | koni daraltma + karşı stat |
| 204 | Hafif Makineli Tüfek | Hat Taraması | Kalıcı | Makineli menzili +20; Mızrak cirit menzili 280 → 310 birim | — | menzil artışı + karşı stat |

## Kalkan eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 205 | Sihirli Küre | Koruyucu | Aralıklı | Oyuncu 1 sn hasar almaz | her 15 sn | dokunulmazlık |
| 206 | Pompalı Tüfek | Kalkan ve Namlu | Etkileşim | Kalkan'ın ittiği düşmanlar 2 sn boyunca Pompalı'dan, Pompalı'nın vurdukları 2 sn boyunca Kalkan'dan +%12 hasar alır | — | kırılganlık + karşı stat |
| 207 | Hafif Makineli Tüfek | Mobil Siper | Kalıcı | Makineli şarjörü 30 → 34 mermi; Kalkan'ın geri itmesi +%15 | — | şarjör + itme |

## Sihirli Küre eşleşmeleri

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 208 | Pompalı Tüfek | Denge Saçması | Kalıcı | Pompalı saçma başına hasar %42 → %45 güç; Küre'nin Yang eşiği %30 → %33 | — | saçma hasarı + yang eşiği |
| 209 | Hafif Makineli Tüfek | Sakin Tetik | Kalıcı | Makineli doldurma süresi %8 kısa; Küre'nin hasara dönen kalkanı %40 → %45 güç | — | doldurma kısaltma + yin hasarı |

## Pompalı Tüfek eşleşmesi

| # | Diğer silah | Ad | Tür | Etki | Bekleme | Yapı taşı |
|---|---|---|---|---|---|---|
| 210 | Hafif Makineli Tüfek | Cephanelik | Kalıcı | Biri doldururken diğeri %15 hızlı ateş eder | — | doldururken bonus |

## Yapı taşı aileleri (kod tarafı)
210 çift yaklaşık 45 farklı yapı taşı kullanıyor; bunlar 7 aileye toplanır. Kod maliyeti ailelerde, çiftler tablo satırı olur.
1. **Geçici silah/oyuncu güçlendirmesi:** saldırı hızı, menzil, yarıçap, alan payı, sonraki vuruş(lar) +%, kritik, delme/sekme sayısı, saçma/koni/dağılma, doldurma/bekleme/ok çekme kısaltma, tırmanış atlama, hareket hızı, hasar azaltma, özellik sayacı ilerletme (balista, cirit, yarık). Her silaha bu değerleri okuyan kanca gerekir (asıl iş burada).
2. **Düşmana durum:** kırılganlık, yavaşlatma, sersemletme, çivileme, kamaştırma, kanama, tutuşturma, zehirleme; yanma/zehir uzatma, yenileme, güçlendirme.
3. **Anlık hasar biçimleri:** patlama (anlık/gecikmeli), zincir, kıymık/kor yelpazesi, dalga, hat/huzme, yıldırım, ok yağmuru, ek/bölünen mermi, tekrar vuruş, yol hasarı.
4. **Durum dönüştürme:** yanma/zehir patlatma, durum yayma, ölümde tetiklenen (zincir, yayma, kalkan, mermi, doldurma).
5. **Konum:** itme, kaydırma, fırlatma, çekme, dışa itme.
6. **Oyuncuya:** kalkan (tek/akış/sayıya göre), can, can çalma, dokunulmazlık, dokunma hasarı, yansıtma.
7. **Cephane:** mermi iadesi/aktarma, anında doldurma, doldururken bonus.

## Açık sorular
- Co-op'ta arkadaşının silahı da çifti tamamlasın mı (senin Buz'un + onun Ateş'i)?
- Çift tetiklendiğinde ekranda kısa isim yazısı çıksın mı, yoksa yalnız efekt mi?
