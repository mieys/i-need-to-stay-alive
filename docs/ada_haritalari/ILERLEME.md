# ADA HARİTALARI - İLERLEME

Plan: `docs/ada_haritalari/PLAN.md`. Her oturum TEK aşama; bitince buraya tarih + kısa not + madde numarası.

- [ ] Açık karar 1 - Uçan Şeytan'ın yeri (Aşama 1'den önce)
- [ ] Açık karar 2 - "1-2-3-4. harita" = kilit sırası mı, tek koşuda art arda mı (Aşama 6'dan önce)
- [ ] Aşama 0 - Altyapı: ortak ada şekil modülü (ada çıktısı birebir) + profil `"meta"` anahtarı / tema FX'leri
- [ ] Aşama 1 - Boss dağılımı: ada K10 = Balkabağı Kafa
- [x] Aşama 2 - Çöl adası `col_ada` (yarımada; madde 936; dünya haritası görseli + seçilebilirlik madde 937'de yapıldı)
- [x] Aşama 3 - Bataklık adası `bataklik_ada` ("Sisli Bataklık", madde 959: ormanla çevrili açıklık, yaratıklar sisli ormandan; seçilebilir)
- [ ] Aşama 4 - Ayaz Dağı adası `kis_ada` + Üç Kardeş yeniden denge (KISMEN, madde 972: "Ayaz Zirvesi" yazıldı, seçilebilir; Üç Kardeş dengesi açık)
- [ ] Aşama 5 - MP + akış denetimi
- [ ] Aşama 6 - Harita sırası / seçim ekranı / FORCED_MAP (KISMEN, madde 937: seçim ekranı açık, yalnız ada + çöl yarımadası; harita sırası / açık karar 2 bekliyor)

## Günlük

- 2026-12-03: plan yazıldı (yalnız plan, kod yok).
- 2026-12-03: Aşama 2 bitti (madde 936). Çöl = YARIMADA (kullanıcı), silüet A. Aşama 0 atlandı: çöl için gerekmedi (col_fx kapalı, eski üreteçler import edildi); Bataklık/Ayaz Dağı FX'leri için meta işi hâlâ gerekli.
- 2026-12-03: madde 937 - seçim ekranında yalnız `dort_kose` + `col_ada`, diğer haritalar pasif (`secilebilir: false`), FORCED_MAP kalktı. Karakter 11-15 anahtarları pasif haritalarda (açık karar).
- 2026-12-03: madde 938 - çöl yarımadasının doğu koyu kaldırıldı (kullanıcı: kiteleme zor), geçilmez anakaraya kum perdesi (siyah karartma beğenilmedi; `sinir_karartma`, diğer adalarda kapalı kara olursa aynı anahtar).
- 2026-12-03: madde 939 - çöl yarımadasında engeller azaldı (168 -> 41 engel hücresi), ortadaki vaha kalktı (kullanıcı). Sonraki adalarda da az engel + ortada su yok.
- 2026-12-03: madde 941 - çöl yarımadasının sınırı ahşap çit, arkası hafif kalabalık çöl malzemesi + kum perdesi (kullanıcı seçti; dev duvar prototipi seçilmedi). Kırık sütun parçaları ve ev çevresindeki yarım süsler temizlendi.
- 2026-12-04: madde 942 - çöl yarımadasında kuzeye giden kıvrımlı yol + K10 zaferinde açılan kapı (kullanıcı: "başka haritaya geçiş yolu gibi"); yolun sonu şimdilik oyun alanı kenarı, harita geçişi Aşama 6 kararına bağlı.
- 2026-12-04: madde 943 - kuzey yoluna taş şerit (Road5 yuvarlak arnavut taşı, "Yer/Yol", kapı önüne taşar; kullanıcı prototipten A seçti).
- 2026-12-04: madde 944 - çitlere çöl tonu shader'ı (shaders/col_cit.gdshader, kumlu kahve, yalnız ton; kullanıcı prototipten B seçti).
- 2026-12-04: madde 945 - yarımadanın kumu turuncu + sakin çapraz dalga şeritleri (karolar harita/col_ada_kum/ kopyaları, shader kum_stil 1; kullanıcı referansı, prototipten C).
- 2026-12-04: madde 947 - kıyıya yakın 5 çimen yaması (setin kendi çöl çimeni ve bitkileri; kullanıcı: "sen yaratma assetlerimizi kullan").
- 2026-12-04: madde 948 - kıyı çimen yamaları Dört Köşe adasının çimen shader'ında (koyu deniz yeşili + V tutamlar; cim_zeytin maskesi, profil cimen_stil 1).
- 2026-12-04: madde 949 - kıyı çimeni çöle uygun saman yeşili (adanın deseni kaldı, renk YIQ dönüşümüyle; kullanıcı prototipten C seçti).
- 2026-12-04: madde 950 - minimap düzeltmesi (deniz tek ton, açılışta kara ortada, kenar çizgileri yok).
- 2026-12-04: Aşama 3 bitti (madde 959). Bataklık = ADA DEĞİL, ormanla çevrili açıklık (kullanıcı: "dışı geçilemeyen ağaçlarla kaplı, ağaçlarda sis, sınır çitlerle"); silüet B (kıvrılan dere), ~x1,28 (3417 hücre). Yaratıklar sisli ormandan (yeni "Sis ormanı" katmanı yalnız oyuncuya engel; creatures_from_outside). Banshee gece tuzağı sorun değil (en çok ~6 sn bekleme). Seçim ekranında artık 3 harita.
- 2026-12-04: madde 962 - çit suya girmiyor (dere halkayı dik + dar keser, çit yalnız tam kara hücrede); bataklık çiti shader prototipi A-D hazır, seçim bekliyor.
- 2026-12-04: madde 963-965 - bataklık çiti: ıslak koyu ahşap + bölgesel rastgele yosun (kullanıcı prototipten E2 seçti), bake'e bağlandı.
- 2026-12-04: madde 966 - bataklık zemini: parçalı çamur, kullanıcının çamur dokusu (U1), adanın çimen deseni koyu zeytin tonunda (G3).
- 2026-12-04: Aşama 4 başladı (madde 967) - kullanıcı: kış adası adanın %130'u. Silüet önizlemesi A Dağ halkası / B Buz sahanlığı / C İkiz tepe (`tools/kis_ada/out/siluet.png`), seçim bekliyor.
- 2026-12-05: madde 967 güncellendi - kullanıcı: "buzların üstünde bir tepe ... inilemeyecek derin uçurumlar", "bir dağın tepesindeymişiz gibi düşün" -> deniz yok, dağ zirvesi + uçurum + dipte buz. Şekil önizlemesi A Zirve kayası / B Düz zirve / C İkiz doruk, seçim bekliyor.
- 2026-12-05: kullanıcı B Düz zirveyi seçti. Gerçek karolu uçurum önizlemesi `tools/kis_ada/out/ucurum_proto.png` (Kış kar kenarı + Flying Islands taş yüzü + dipte koyulaşan buz), onay bekliyor.
- 2026-12-05: 1. uçurum önizlemesi reddedildi (kullanıcı: dağın üstündeymişiz gibi durmuyor, yüz kesik kesik bitiyor). 2. önizleme: aynı boy FI sarkık yüz + sis, kuzeyde yükselen dağ, uzak aşağısı A bulut / B puslu buz; onay bekliyor.
- 2026-12-05: kullanıcı yükseklikleri kısa buldu -> 3. önizleme: uçurum 8 karo + sarkıtlar (dibi bulutta), dağ basamakları 7 karo; yüz dikişsiz uzatıldı. Onay bekliyor.
- 2026-12-05: madde 972 - kullanıcı 3. önizlemeyi onayladı ("Olur, haritayı yaz"): Ayaz Zirvesi yazıldı, seçilebilir (4 harita). Arka plan A bulut denizi (gok_arka.gd). Açık: Üç Kardeş K10 dengesi, ev ısı kaynağı, MP (Aşama 5).
- 2026-12-05: madde 972 güncellendi - gök paralaksı kaldırıldı ("uçan ada" gibi), bulutlar zamanla hafif hareket, uçurum dipleri yumuşak bulut kıyısına gömülü, dağ 3 basamak yerine TEK dik duvar (16 karo; kullanıcı: "katman katman artışı sevmedim").
- 2026-12-05: madde 972 - tek duvarın dibi oval, asimetrik, dalgalı (kullanıcı: "dümdüz bi duvar gibi bitmesin"); yamaçlar bulutlara iner.
