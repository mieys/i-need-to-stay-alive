# YAYIN ÖNCESİ HATA AVI (2026-12-22)

Amaç: oyuncunun yayında hataya rastlama ihtimalini düşürmek. Yeni özellik, denge ayarı ve görsel tasarım değişikliği YOK.

## Ortak kurallar (üç kol da uyar)

**Kanıt.** Bir şey ancak yeniden üretilince (test, denetim, günlük) ya da kodda adım adım gösterilince hatadır. Her bulgu bir etiket alır:
- KESİN: yeniden üretildi. KODDAN: zincir kodda okundu, çalıştırılmadı. ŞÜPHELİ: kanıt eksik, düzeltilmez, rapora yazılır.

**Önem.** S1 çökme, kilitlenme, kayıt kaybı, koşunun bitmesi. S2 yanlış davranış, MP uyuşmazlığı, sıkışan durum. S3 küçük ya da nadir.

**Düzeltme.**
- S1 ve S2 KESİN / KODDAN bulguları düzelt; S3'ü yalnız küçük ve risksizse. En küçük değişikliği yap, yeniden düzenleme yapma.
- Her düzeltmeye test: mümkünse önce düşen, sonra geçen. Test yazılamıyorsa rapora nedenini yaz.
- Denge sayısı, yetenek tasarımı, FX görünüşü, metin üslubu, oyun kuralı değişmez. Karar gerekiyorsa rapora "KULLANICI KARARI" diye yaz.
- Test yanlışsa testi düzelt; ama testi geçirmek için beklentiyi gevşetme. Kod mu test mi yanlış, INDEX.md'deki maddeyi `Grep` ile bularak karar ver.
- Oyun koduna yorum ekleme (kullanıcı kuralı). Kod içinde Türkçe metin eklersen `tr()` / mevcut çeviri düzenine uy.
- `git checkout / restore / stash / reset / clean / commit / push` YASAK: ağaçta commit edilmemiş ~700 dosya var. Dosya silme yok. Export alma.
- Düzenlemeden hemen önce dosyayı yeniden oku. Bu ağaçta BAŞKA OTURUMLAR da çalışıyor. HUD dosyalarına (`scripts/hud*.gd`, `gold_gain_popup.gd`), `scripts/fx_muzzle_upright.gd` ve `scripts/weapon_traits/seken_kursun.gd`'ye yazma; orada hata bulursan rapora yaz.
- `.po` dosyalarını PowerShell ile yazma. `.tscn`'i elle büyük değiştirme. `harita/Harita.tmx`'e dokunma.
- `docs/notlar/` altına yazma. Kullanıcının gerçek `%APPDATA%\Godot` klasörüne yazma, yalnız oku.
- Yalnız kendi başlattığın süreçleri kapat (PID ile). `taskkill /IM` yasak.

**Dosya sahipliği.** Bir kol yalnız kendi dosyalarını düzenler. Başka kolun dosyasında hata bulursa rapordaki "DEVİR" bölümüne dosya:satır + önerilen düzeltme yazar.

**Taban.** `docs/hata_avi/taban.txt` oluşana kadar `scripts/`, `scenes/`, `tests/` altında HİÇBİR ŞEYİ DÜZENLEME (değişmemiş kodun paketi koşuyor). O sırada kod oku, bulgu topla.

**Testler.**
- Koşucu: `powershell -ExecutionPolicy Bypass -File tools/enemy_rewrite/run_tests_parallel.ps1 -Files "a.gd,b.gd" -Workers 2 -Out <dosya>`. Her işçi yalıtılmıştır, bu yüzden kollar aynı anda koşabilir. İşçi sayısını 2'nin üstüne çıkarma (16 GB bellek paylaşılıyor).
- Eski `run_tests.ps1` paralel koşulamaz, kullanma. Tam paketi kollar koşmaz; sonunda ana oturum koşar.
- 2 dakikayı aşabilecek komutu arka planda çalıştır. Birbirinden bağımsız denetimleri aynı anda 2'şer koş.
- Gerçek pencere yalnız gizli masaüstünde: `tools/buyuk_test/run.ps1`. Görünür pencere YASAK.
- Aynı anda en çok bir `buyuk_test` koşusu; başlatmadan `Get-CimInstance Win32_Process` ile `buyuk_test` geçen süreç var mı bak.
- FPS ölçümü bu işin parçası değil (makine yüklü, sayı yanıltır).

**Rapor.** Kol başına `docs/hata_avi/rapor_<kol>.md`; iş ilerledikçe yaz, sona bırakma. Bölümler: Özet, Düzeltilenler (önem, dosya:satır, neden, düzeltme, test), Düzeltilmeyenler, KULLANICI KARARI, DEVİR, Koşulan denetimler ve sonuçları, Bakılmayan alanlar. Bakılmayan alanı açıkça yaz.

## Her kolda aranan hata kalıpları
1. `await` / `Timer` / `Tween` sonrası silinmiş düğüm, silinmiş oyuncu, değişmiş sahne. Lambda'nın yakaladığı düğümün ölmesi ("Lambda capture at index 0 was freed", gerçek koşuda 70 kez).
2. Serbest kalmış nesneye `as Tip`, tipli parametre ya da tipli dizi ile dokunma (exe'de ÇÖKER, madde 879). Kayıtlı düğüm önce `Variant` + `is_instance_valid`.
3. `%` biçim dizesi ile argüman sayısı uyuşmazlığı. Gerçek örnek: `inventory_panel.gd _ch_build_weapons` "not enough arguments for format string" (16 kez). Çevrilmiş metindeki `%s` / `%d` sayısı kaynakla aynı mı: 9 dilin hepsinde betikle tara.
4. Sıfıra bölme, boş diziye `pick_random` / `[0]` / `% size()`, sözlükte olmayan anahtar, `null` sahne.
5. Durum bayrağının takılı kalması: yetenek ortasında ölüm, evde / dükkanda olma, düşme, yeniden doğma, sersemleme, oyunun duraklaması, sahne değişimi. Özellikle R'ler, basılı tutma yetenekleri, dash, uçuş, görünmezlik, `time_scale`, giriş kilidi, kamera, çarpışma maskesi.
6. İki kez tetikleme: iki kez ödül, iki kez ölüm, iki kez satın alma, hızlı çift tık, aynı karede iki RPC.
7. MP: host kontrolü eksik RPC, istemcide koşan host mantığı, gönderen kimliğinin doğrulanmaması, efektin yalnız kasterde görünmesi, geç katılana eksik durum, oyuncu ayrılınca artık kalan nesne.
8. Koşular arası sızıntı: autoload ve `static var` durumunun yeni koşuda, ana menüye dönüşte, yeniden başlatmada sıfırlanmaması.
9. Exe farkı: `OS.is_debug_build`, `res://` klasör listeleme (`DirAccess`, `.remap` / `.import`), `assert` içindeki yan etki, `export_presets.cfg` dışlama süzgecine giren ama `load` edilen dosya, `app_icon.png` açılamıyor hatası (gerçek günlükte 3 kez).

## KOL A: Çok oyunculu, lobi, kayıt
Sahip olduğu dosyalar: `network_manager.gd`, `remote_player.gd`, `lobby*.gd`, `room_*.gd`, `party_panel.gd`, `main_menu*.gd`, `mission_player_copy.gd`, `game_over*.gd`, `records*.gd`, `meta_*.gd`, `secure_cfg.gd`, `security_guard.gd`, `settings*.gd`, `pause_menu.gd`, `boot_*.gd`, `loading*.gd`, `project.godot`, `export_presets.cfg`.
1. Bütün `@rpc` işlevlerini listele: yetki, gönderen denetimi, serbest düğüm, dizin sınırı.
2. `tools/mp_audit/run_audit.ps1` kiplerinin HEPSİNİ koş (`bramperf` hariç), her koşuya farklı `-Port`, 2'şer. Betik motor hatalarını da yazar: beklenen sonuç + sıfır betik hatası gerekir.
3. Kayıt dosyaları: bozuk, boş, yarım, eski sürüm, salt okunur dosyada açılış. Yalıtılmış APPDATA ile.
4. Ayrılma, host devri, yeniden katılma, oyun sonu -> menü -> yeni koşu.

## KOL B: Oyuncu, karakterler, silahlar, evciller, efsunlar
Sahip olduğu dosyalar: `player.gd`, `player_*.gd`, `weapon*.gd` (`weapon_shop*` hariç), `weapon_traits/`, `*projectile*.gd`, `enchant*.gd`, `skill*.gd`, `spirit*.gd`, `*_fx.gd`, `fx_*.gd`, `*_pet.gd`, `necro*.gd`, `buldozer*`, `shaman*`, `totem*`, `pembe*`, `characters.gd`, `character_showcase.gd`, `inventory_panel.gd`, eşya düşüşleri (`*_drop.gd`, `xp_orb.gd`).
1. Her karakterin Q / E / R / Space zinciri: kalıp 5'i tek tek karakter başına denetle, sonucu tabloya yaz.
2. Yeni tarama testi `tests/test_yetenek_kesinti.gd`: her karakter x her yetenek için yetenek ortasında (a) ölüm, (b) eve giriş, (c) hedefin silinmesi, (d) oyuncunun silinmesi. Betik hatası olmayacak ve durum eski haline dönecek.
3. `buyuk_test` kipleri `data`, `ch`, `cw`, `wt` (`wt`'yi `BT_WEAPONS` ile parçala). `CHARS_ALL` eksikse yeni karakterleri ortam değişkeni ile ver.
4. Bütün silahlar x kademe x efsun birleşimlerinde betik hatası.

## KOL C: Yaratıklar, bosslar, haritalar, kale, görevler, dükkanlar, dil
Sahip olduğu dosyalar: `enemy*.gd`, `*_boss*.gd`, `boss_*.gd`, `map_*.gd`, `world_event*`, `house*.gd`, `babaanne*`, `kale*`, `castle*`, `dungeon/`, `main.gd`, `game_manager.gd`, `level_*.gd`, `*shop*.gd` (hud hariç), `chest*.gd`, `merchant*`, `localization/`, geri kalan her şey.
1. `taban.txt`'te düşen her testi ele al: gerçek hata mı, eskimiş beklenti mi. Bilinen eski liste: `docs/cila/dusen_testler_2026-12-22.txt`. HUD testlerini başka oturum yazıyor, onları yalnız raporla.
2. Her harita x her kademe: doğuş, boss, boss ölümü, kademe geçişi, koşunun bitişi. `buyuk_test` kipleri `uzun` (iki harita, hızlandırılmış tam koşu), `crowd`, `esc`, `dukkan`, `menu_donus`.
3. Görev ve boss yaşam döngüsü: görev sürerken oyun sonu, boss ölürken oyuncu ölümü, ev saldırısı sırasında seviye atlama.
4. Biçim dizesi taraması (kalıp 3) bütün `scripts/` ve 9 dil.
5. Ekonomi: çift tık, tam o an yetmeyen altın, dolu yuva, satma ve iade.

## Bitiş
Ana oturum raporları okur, farkları denetler, tam paketi bir kez koşar ve tabanla karşılaştırır. Yeni düşen test kalmaz. `docs/hata_avi/SONUC.md` yazılır.
