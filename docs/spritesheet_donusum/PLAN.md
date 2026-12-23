# Canlı çizimleri (_draw) spritesheet'e çevirme - PLAN (2026-12-21)

Kullanıcı isteği: oyundaki tüm canlı piksel çizimleri (`func _draw`, ~187 betik) spritesheet'e
dönüşsün, FPS kazanılsın. Kullanıcının şartı: görünüm bozulmayacak, FPS düşmeyecek.
Not: cila dönemi (CLAUDE.md) - FPS işi, kullanıcı bilerek istedi.

## AYNI ANDA BAŞKA BİR AJAN ÇALIŞIYOR - ÇAKIŞMA KURALLARI
Yaratık parçalanması işi (`docs/yaratik_parcalanma/PLAN.md`) paralel yürüyor. Şunlara DOKUNMA:
`scripts/player_gibs.gd`, `scripts/gib_raster.gd`, `scripts/creature_gib_fx.gd`, `scripts/enemy.gd`,
`scripts/creature_blood.gd`, `scripts/fx_hit_blood.gd`, `tools/bake_creature_gibs.gd`,
`assets/fx/creature_gibs/`, `tests/test_creature_gibs.gd`, `tests/test_player_gibs.gd`,
`docs/yaratik_parcalanma/`.
Paylaşılan dosyalar (`tools/gen_fx_warmup_list.ps1` çıktısı, `docs/notlar/madde_161-170.md`, `INDEX.md`):
düzenlemeden hemen önce yeniden oku, küçük ekleme yap (üzerine yazma).

**Test / ölçüm kilidi**: test koşusu ve fps_micro aynı geçici dosyaları paylaşır. Koşmadan önce
`docs/.test_kilidi` dosyasına bak: varsa ve 30 dakikadan yeniyse bekle (sleep döngüsüyle
kontrol); yoksa kendi adınla oluştur, koşu bitince SİL. Kilit eskiyse (> 30 dk) silip al.

## Aşama 1 - Envanter (önce bu, kod değiştirmeden)
Her `_draw` betiğini sınıflandır -> `docs/spritesheet_donusum/envanter.md` (tablo):
- **A - çevrilebilir**: çizim yalnızca zamana (ve sabit parametrelere / az sayıda rastgele tohuma)
  bağlı, yerel uzayda sabit şekil (patlama, halka, kıvılcım, aura döngüsü...). -> spritesheet.
- **B - kısmen**: sabit bir parça + dinamik bir parça (ör. sabit sprite + değişen uzunlukta ışın).
  Sabit kısmı sheet'e, dinamik kısmı en ucuz yöntemle (Line2D / NinePatch / ölçekli sprite) yap.
- **C - çevrilemez**: geometri oyun durumuna bağlı (iki hareketli nokta arası ışın/zincir, ip,
  can barı, harita/minimap, UI düzeni, parçacık konumları oyuna göre). Dokunma, nedeni yaz.
- Her betik için: ne zaman/kaç tane aynı anda olur (sık mı, nadir mi), tahmini maliyet.

## Aşama 2 - Ölç ve sırala
- `tools/fps_micro/` ile (gizli masaüstü; görünür pencere AÇMA) mevcut maliyeti ölç; A/B hakemi
  `tools/fps_micro/proc_ab.ps1` (madde 272). Kalabalık/efekt yoğun senaryo seç.
- Çevirme sırasını en pahalı + en sık görünenden başlayarak belirle.

## Aşama 3 - Pişirme aracı + çeviri
- Headless Godot'ta çizim yakalanamaz. Pişirme için gerçek render gerekir: `tools/fps_micro/hidden_launch.ps1`
  kalıbıyla gizli masaüstünde bir araç sahnesi koş; SubViewport (şeffaf arka plan) içinde efekti
  sabit dt adımlarıyla ilerlet, her kareyi `get_texture().get_image()` ile al, yatay şerit PNG yaz.
  Tek ortak araç: `tools/bake_draw_fx/` (sahne + betik + ps1 sarmalayıcı). Piksel ızgarasına uy
  (1 sanat px = 3 ekran px, `docs/stil_rehberi.md`), filtre yok.
- Rastgelelik içeren efektlerde 2-4 tohumla pişir, oyunda rastgele seç.
- Renk parametresi alan efektler: beyaz/gri pişir + `modulate` ya da mevcut tint shader'ı.
- Oyun tarafında betiği AnimatedSprite2D / Sprite2D(hframes) oynatıcısına çevir; çağıranların
  arayüzü (fonksiyon adları, sinyaller, `spawn` imzaları) DEĞİŞMESİN. Eski `_draw` kodunu sil
  (yarım sistem bırakma) ama pişirme aracı eski çizim kodunu kullanıyorsa onu `tools/bake_draw_fx/`
  altına taşı.
- MP: efekt zaten iki yerde üretiliyor; yeni oynatıcı da iki yerde aynı çalışmalı (CLAUDE.md).
- Çalışma zamanında `load()` edilen yeni kaynaklar -> `tools/gen_fx_warmup_list.ps1` ile ısınma listesini yenile.
- 5-10 efektlik partiler halinde çalış; her parti sonunda: ilgili testler (`-Filter`), görsel
  karşılaştırma (eski `_draw` vs yeni sheet aynı karede yan yana tek küçük PNG ->
  `docs/spritesheet_donusum/karsilastirma_<parti>.png`), fps A/B.

## Kabul / dur kuralları
- Görsel fark belirgin olan efekti geri al, envanterde "görünüm tutmadı" diye işaretle.
- Bir parti FPS'i iyileştirmiyor ya da kötüleştiriyorsa (ortalama ya da p95) o partiyi geri al ve not düş.
- Toplam yeni doku belleği (Σ w*h*4) 60 MB'ı aşarsa DUR, raporla.
- Commit / push / export YOK. Git ile geri alma/stash/branch değiştirme YOK (kullanıcının commit edilmemiş
  değişiklikleri var); geri alma = kendi değişikliğini elle eski haline getirmek.

## Bitince
- `docs/notlar/madde_161-170.md` sonuna yeni madde, `INDEX.md` sonuna TEK satır.
- Rapor: A/B/C sayıları, çevrilen betik listesi, geri alınanlar ve nedeni, toplam FPS A/B (önce/sonra,
  ortalama + p95), VRAM, karşılaştırma PNG'leri, test sonuçları, kalan iş.
