extends RefCounted


const WeaponTraits := preload("res://scripts/weapon_traits/weapon_traits.gd")

const KALICI := "kalici"
const ETKILESIM := "etkilesim"
const ARALIKLI := "aralikli"
const MAX_SLOTS := 3
const MAX_LEVEL := 3
const PAIR_WINDOW := 3.0
const CROWD_PER_SEC := 4
const CAP_MULT := 2.0
const SCALED := ["ap", "side_ap", "pct", "dur", "r", "knock", "dist", "push", "amp", "ext", "sec", "v", "of", "cap", "solo"]
const COUNT_STATS := ["pellets", "mag_add", "rico_count", "seis_targets", "kb_cap", "sp_cap", "pierce", "chain_add", "fan_extra", "leap_hops"]
const CHANCE_STATS := ["seis_chance", "wave_chance"]

const ROWS := [
	{"n": 1, "a": "buz_asasi", "b": "dagger", "name": "Soğuk Çelik", "type": ETKILESIM},
	{"n": 2, "a": "buz_asasi", "b": "fire_staff", "name": "Uyumsuzluk", "type": ETKILESIM},
	{"n": 3, "a": "buz_asasi", "b": "lightning_staff", "name": "Buz İletkeni", "type": ETKILESIM},
	{"n": 4, "a": "buz_asasi", "b": "tabanca", "name": "Soğuk Namlu", "type": KALICI},
	{"n": 5, "a": "buz_asasi", "b": "tuftuf", "name": "Donmuş Zehir", "type": ETKILESIM},
	{"n": 6, "a": "buz_asasi", "b": "tufek", "name": "Buz Merceği", "type": KALICI},
	{"n": 7, "a": "buz_asasi", "b": "arcane", "name": "Rezonans", "type": KALICI},
	{"n": 8, "a": "buz_asasi", "b": "yay", "name": "Kristal Ok", "type": KALICI},
	{"n": 9, "a": "buz_asasi", "b": "crossbow", "name": "Buz Cıvatası", "type": KALICI},
	{"n": 10, "a": "buz_asasi", "b": "boomerang", "name": "Buzlu Sekme", "type": KALICI},
	{"n": 11, "a": "buz_asasi", "b": "fisek", "name": "Termal Şok", "type": KALICI},
	{"n": 12, "a": "buz_asasi", "b": "pence", "name": "Kırağı Tırpanı", "type": KALICI},
	{"n": 13, "a": "buz_asasi", "b": "topuz", "name": "Sarsıntı", "type": ETKILESIM},
	{"n": 14, "a": "buz_asasi", "b": "uzunkilic", "name": "Buz Kesiği", "type": ETKILESIM},
	{"n": 15, "a": "buz_asasi", "b": "gokkusagi", "name": "Prizma", "type": KALICI},
	{"n": 16, "a": "buz_asasi", "b": "mizrak", "name": "Buz Ucu", "type": KALICI},
	{"n": 17, "a": "buz_asasi", "b": "kalkan", "name": "Buz Pisti", "type": ETKILESIM},
	{"n": 18, "a": "buz_asasi", "b": "yinyang", "name": "Serin Kalp", "type": KALICI},
	{"n": 19, "a": "buz_asasi", "b": "pompali", "name": "Kırağı Saçması", "type": KALICI},
	{"n": 20, "a": "buz_asasi", "b": "makineli", "name": "Soğutucu", "type": KALICI},
	{"n": 21, "a": "dagger", "b": "fire_staff", "name": "Dağlama", "type": ETKILESIM},
	{"n": 22, "a": "dagger", "b": "lightning_staff", "name": "Statik Yük", "type": ETKILESIM},
	{"n": 23, "a": "dagger", "b": "tabanca", "name": "Silahşor Dansı", "type": KALICI},
	{"n": 24, "a": "dagger", "b": "tuftuf", "name": "Zehirli Kenar", "type": KALICI},
	{"n": 25, "a": "dagger", "b": "tufek", "name": "Zayıf Nokta", "type": ETKILESIM},
	{"n": 26, "a": "dagger", "b": "arcane", "name": "Rün Kesiği", "type": KALICI},
	{"n": 27, "a": "dagger", "b": "yay", "name": "Avcı İkilisi", "type": ETKILESIM},
	{"n": 28, "a": "dagger", "b": "crossbow", "name": "Cıvata Patlatma", "type": ETKILESIM},
	{"n": 29, "a": "dagger", "b": "boomerang", "name": "Geri Dönen Bıçak", "type": KALICI},
	{"n": 30, "a": "dagger", "b": "fisek", "name": "Kıvılcım Kesiği", "type": KALICI},
	{"n": 31, "a": "dagger", "b": "pence", "name": "Çift Kesik", "type": KALICI},
	{"n": 32, "a": "dagger", "b": "topuz", "name": "Kırık Zırh", "type": ETKILESIM},
	{"n": 33, "a": "dagger", "b": "uzunkilic", "name": "Kılıç Ustası", "type": KALICI},
	{"n": 34, "a": "dagger", "b": "gokkusagi", "name": "Göz Kamaştırma", "type": ETKILESIM},
	{"n": 35, "a": "dagger", "b": "mizrak", "name": "Uzun ve Kısa", "type": KALICI},
	{"n": 36, "a": "dagger", "b": "kalkan", "name": "Kalkan Arkası", "type": KALICI},
	{"n": 37, "a": "dagger", "b": "yinyang", "name": "Denge Kesiği", "type": KALICI},
	{"n": 38, "a": "dagger", "b": "pompali", "name": "Dipçik", "type": ETKILESIM},
	{"n": 39, "a": "dagger", "b": "makineli", "name": "Kurşun Yağmuru", "type": KALICI},
	{"n": 40, "a": "fire_staff", "b": "lightning_staff", "name": "Aşırı Yük", "type": ETKILESIM},
	{"n": 41, "a": "fire_staff", "b": "tabanca", "name": "Akkor Mermi", "type": KALICI},
	{"n": 42, "a": "fire_staff", "b": "tuftuf", "name": "Zehir Tutuşması", "type": ETKILESIM},
	{"n": 43, "a": "fire_staff", "b": "tufek", "name": "Fosfor", "type": KALICI},
	{"n": 44, "a": "fire_staff", "b": "arcane", "name": "Alev Rünü", "type": ARALIKLI},
	{"n": 45, "a": "fire_staff", "b": "yay", "name": "Alevli Ok", "type": KALICI},
	{"n": 46, "a": "fire_staff", "b": "crossbow", "name": "Kundak Cıvatası", "type": ETKILESIM},
	{"n": 47, "a": "fire_staff", "b": "boomerang", "name": "Ateş Çemberi", "type": KALICI},
	{"n": 48, "a": "fire_staff", "b": "fisek", "name": "Kısa Fitil", "type": KALICI},
	{"n": 49, "a": "fire_staff", "b": "pence", "name": "Kor Tırpan", "type": KALICI},
	{"n": 50, "a": "fire_staff", "b": "topuz", "name": "Kor Saçma", "type": ETKILESIM},
	{"n": 51, "a": "fire_staff", "b": "uzunkilic", "name": "Ateş Kesiği", "type": KALICI},
	{"n": 52, "a": "fire_staff", "b": "gokkusagi", "name": "Gün Batımı", "type": KALICI},
	{"n": 53, "a": "fire_staff", "b": "mizrak", "name": "Alevli Mızrak", "type": KALICI},
	{"n": 54, "a": "fire_staff", "b": "kalkan", "name": "Sıcak Kalkan", "type": KALICI},
	{"n": 55, "a": "fire_staff", "b": "yinyang", "name": "Kor Kalbi", "type": KALICI},
	{"n": 56, "a": "fire_staff", "b": "pompali", "name": "Ejder Nefesi", "type": KALICI},
	{"n": 57, "a": "fire_staff", "b": "makineli", "name": "Isınmış Namlu", "type": KALICI},
	{"n": 58, "a": "lightning_staff", "b": "tabanca", "name": "Şok Mermisi", "type": KALICI},
	{"n": 59, "a": "lightning_staff", "b": "tuftuf", "name": "Asit Pil", "type": ETKILESIM},
	{"n": 60, "a": "lightning_staff", "b": "tufek", "name": "Ray Tüfeği", "type": ARALIKLI},
	{"n": 61, "a": "lightning_staff", "b": "arcane", "name": "Fırtına Rünü", "type": KALICI},
	{"n": 62, "a": "lightning_staff", "b": "yay", "name": "Yıldırım Oku", "type": KALICI},
	{"n": 63, "a": "lightning_staff", "b": "crossbow", "name": "Mıknatıs Cıvata", "type": ETKILESIM},
	{"n": 64, "a": "lightning_staff", "b": "boomerang", "name": "Elektrik Halkası", "type": KALICI},
	{"n": 65, "a": "lightning_staff", "b": "fisek", "name": "Elektrik Fırtınası", "type": KALICI},
	{"n": 66, "a": "lightning_staff", "b": "pence", "name": "Statik Tırpan", "type": KALICI},
	{"n": 67, "a": "lightning_staff", "b": "topuz", "name": "Gök Gürültüsü", "type": ETKILESIM},
	{"n": 68, "a": "lightning_staff", "b": "uzunkilic", "name": "İletken Çelik", "type": KALICI},
	{"n": 69, "a": "lightning_staff", "b": "gokkusagi", "name": "Plazma Düğümü", "type": ETKILESIM},
	{"n": 70, "a": "lightning_staff", "b": "mizrak", "name": "Şimşek Mızrağı", "type": KALICI},
	{"n": 71, "a": "lightning_staff", "b": "kalkan", "name": "Şok Darbesi", "type": KALICI},
	{"n": 72, "a": "lightning_staff", "b": "yinyang", "name": "Kutup Yükü", "type": KALICI},
	{"n": 73, "a": "lightning_staff", "b": "pompali", "name": "Şok Saçması", "type": KALICI},
	{"n": 74, "a": "lightning_staff", "b": "makineli", "name": "Dinamo", "type": KALICI},
	{"n": 75, "a": "tabanca", "b": "tuftuf", "name": "Zehir Kovanı", "type": KALICI},
	{"n": 76, "a": "tabanca", "b": "tufek", "name": "Mermi Kemeri", "type": KALICI},
	{"n": 77, "a": "tabanca", "b": "arcane", "name": "Rün Mermisi", "type": ETKILESIM},
	{"n": 78, "a": "tabanca", "b": "yay", "name": "Kovboy ve Avcı", "type": KALICI},
	{"n": 79, "a": "tabanca", "b": "crossbow", "name": "Çift Tetik", "type": ARALIKLI},
	{"n": 80, "a": "tabanca", "b": "boomerang", "name": "Sekmeli Kurşun", "type": KALICI},
	{"n": 81, "a": "tabanca", "b": "fisek", "name": "Barut Kokusu", "type": ARALIKLI},
	{"n": 82, "a": "tabanca", "b": "pence", "name": "Yakın Atış", "type": KALICI},
	{"n": 83, "a": "tabanca", "b": "topuz", "name": "Ezik Zırh", "type": ETKILESIM},
	{"n": 84, "a": "tabanca", "b": "uzunkilic", "name": "Kılıç ve Kurşun", "type": KALICI},
	{"n": 85, "a": "tabanca", "b": "gokkusagi", "name": "Renkli Kurşun", "type": KALICI},
	{"n": 86, "a": "tabanca", "b": "mizrak", "name": "Süngü Hücumu", "type": KALICI},
	{"n": 87, "a": "tabanca", "b": "kalkan", "name": "Siper", "type": KALICI},
	{"n": 88, "a": "tabanca", "b": "yinyang", "name": "Şanslı Kurşun", "type": KALICI},
	{"n": 89, "a": "tabanca", "b": "pompali", "name": "Dolu Fişeklik", "type": KALICI},
	{"n": 90, "a": "tabanca", "b": "makineli", "name": "Kurşun Seli", "type": KALICI},
	{"n": 91, "a": "tuftuf", "b": "tufek", "name": "Zehir İğnesi", "type": KALICI},
	{"n": 92, "a": "tuftuf", "b": "arcane", "name": "Simya", "type": KALICI},
	{"n": 93, "a": "tuftuf", "b": "yay", "name": "Avcı Zehri", "type": ETKILESIM},
	{"n": 94, "a": "tuftuf", "b": "crossbow", "name": "Zehir Çivisi", "type": ETKILESIM},
	{"n": 95, "a": "tuftuf", "b": "boomerang", "name": "Zehir Dönüşü", "type": KALICI},
	{"n": 96, "a": "tuftuf", "b": "fisek", "name": "Zehir Bombası", "type": ETKILESIM},
	{"n": 97, "a": "tuftuf", "b": "pence", "name": "Zehirli Tırpan", "type": KALICI},
	{"n": 98, "a": "tuftuf", "b": "topuz", "name": "Zehir Sızıntısı", "type": ETKILESIM},
	{"n": 99, "a": "tuftuf", "b": "uzunkilic", "name": "Zayıflatma", "type": ETKILESIM},
	{"n": 100, "a": "tuftuf", "b": "gokkusagi", "name": "Renk Zehri", "type": KALICI},
	{"n": 101, "a": "tuftuf", "b": "mizrak", "name": "Zehirli Uç", "type": KALICI},
	{"n": 102, "a": "tuftuf", "b": "kalkan", "name": "Zehirli Diken", "type": KALICI},
	{"n": 103, "a": "tuftuf", "b": "yinyang", "name": "Zehir ve Şifa", "type": KALICI},
	{"n": 104, "a": "tuftuf", "b": "pompali", "name": "Zehir Saçması", "type": KALICI},
	{"n": 105, "a": "tuftuf", "b": "makineli", "name": "Kronik", "type": ETKILESIM},
	{"n": 106, "a": "tufek", "b": "arcane", "name": "Güdümlü Atış", "type": KALICI},
	{"n": 107, "a": "tufek", "b": "yay", "name": "Uzak Göz", "type": KALICI},
	{"n": 108, "a": "tufek", "b": "crossbow", "name": "Delici Cıvata", "type": KALICI},
	{"n": 109, "a": "tufek", "b": "boomerang", "name": "Geri Sayım", "type": ARALIKLI},
	{"n": 110, "a": "tufek", "b": "fisek", "name": "Topçu", "type": ARALIKLI},
	{"n": 111, "a": "tufek", "b": "pence", "name": "Av ve Avcı", "type": ETKILESIM},
	{"n": 112, "a": "tufek", "b": "topuz", "name": "Ağır Darbe", "type": ETKILESIM},
	{"n": 113, "a": "tufek", "b": "uzunkilic", "name": "Düello", "type": KALICI},
	{"n": 114, "a": "tufek", "b": "gokkusagi", "name": "Prizmatik Mercek", "type": ARALIKLI},
	{"n": 115, "a": "tufek", "b": "mizrak", "name": "Uzun Hat", "type": KALICI},
	{"n": 116, "a": "tufek", "b": "kalkan", "name": "Siper Atışı", "type": KALICI},
	{"n": 117, "a": "tufek", "b": "yinyang", "name": "Sakin Nefes", "type": KALICI},
	{"n": 118, "a": "tufek", "b": "pompali", "name": "Av Tüfeği", "type": KALICI},
	{"n": 119, "a": "tufek", "b": "makineli", "name": "Bastırma Ateşi", "type": KALICI},
	{"n": 120, "a": "arcane", "b": "yay", "name": "Büyülü Yay", "type": KALICI},
	{"n": 121, "a": "arcane", "b": "crossbow", "name": "Rün Cıvatası", "type": ETKILESIM},
	{"n": 122, "a": "arcane", "b": "boomerang", "name": "Büyülü Dönüş", "type": ARALIKLI},
	{"n": 123, "a": "arcane", "b": "fisek", "name": "Takımyıldızı", "type": ARALIKLI},
	{"n": 124, "a": "arcane", "b": "pence", "name": "Ruh Tırpanı", "type": KALICI},
	{"n": 125, "a": "arcane", "b": "topuz", "name": "Çekim Rünü", "type": ETKILESIM},
	{"n": 126, "a": "arcane", "b": "uzunkilic", "name": "Uçan Kılıç", "type": ARALIKLI},
	{"n": 127, "a": "arcane", "b": "gokkusagi", "name": "Spektrum", "type": KALICI},
	{"n": 128, "a": "arcane", "b": "mizrak", "name": "Hayalet Mızrak", "type": KALICI},
	{"n": 129, "a": "arcane", "b": "kalkan", "name": "Büyü Kalkanı", "type": ARALIKLI},
	{"n": 130, "a": "arcane", "b": "yinyang", "name": "Büyülü Sayfalar", "type": KALICI},
	{"n": 131, "a": "arcane", "b": "pompali", "name": "Büyülü Saçma", "type": KALICI},
	{"n": 132, "a": "arcane", "b": "makineli", "name": "Büyü Mermisi", "type": KALICI},
	{"n": 133, "a": "yay", "b": "crossbow", "name": "Okçu Birliği", "type": KALICI},
	{"n": 134, "a": "yay", "b": "boomerang", "name": "Avcının Dönüşü", "type": ARALIKLI},
	{"n": 135, "a": "yay", "b": "fisek", "name": "Işık Oku", "type": KALICI},
	{"n": 136, "a": "yay", "b": "pence", "name": "Av Tuzağı", "type": ETKILESIM},
	{"n": 137, "a": "yay", "b": "topuz", "name": "Kemik Ok", "type": ETKILESIM},
	{"n": 138, "a": "yay", "b": "uzunkilic", "name": "Şövalye ve Okçu", "type": KALICI},
	{"n": 139, "a": "yay", "b": "gokkusagi", "name": "Gökkuşağı Oku", "type": KALICI},
	{"n": 140, "a": "yay", "b": "mizrak", "name": "Cirit", "type": KALICI},
	{"n": 141, "a": "yay", "b": "kalkan", "name": "Kalkan Duvarı", "type": KALICI},
	{"n": 142, "a": "yay", "b": "yinyang", "name": "Denge Oku", "type": KALICI},
	{"n": 143, "a": "yay", "b": "pompali", "name": "Saçma Ok", "type": ARALIKLI},
	{"n": 144, "a": "yay", "b": "makineli", "name": "Ok Yağmuru", "type": ARALIKLI},
	{"n": 145, "a": "crossbow", "b": "boomerang", "name": "Ağır Dönüş", "type": KALICI},
	{"n": 146, "a": "crossbow", "b": "fisek", "name": "Kundaklı Cıvata", "type": KALICI},
	{"n": 147, "a": "crossbow", "b": "pence", "name": "Yarık", "type": KALICI},
	{"n": 148, "a": "crossbow", "b": "topuz", "name": "Çekiç ve Çivi", "type": ETKILESIM},
	{"n": 149, "a": "crossbow", "b": "uzunkilic", "name": "Şövalye Arbaleti", "type": KALICI},
	{"n": 150, "a": "crossbow", "b": "gokkusagi", "name": "Işık Çivisi", "type": KALICI},
	{"n": 151, "a": "crossbow", "b": "mizrak", "name": "Zıpkın", "type": ETKILESIM},
	{"n": 152, "a": "crossbow", "b": "kalkan", "name": "Kale", "type": KALICI},
	{"n": 153, "a": "crossbow", "b": "yinyang", "name": "Denge Cıvatası", "type": KALICI},
	{"n": 154, "a": "crossbow", "b": "pompali", "name": "Çifte Yük", "type": KALICI},
	{"n": 155, "a": "crossbow", "b": "makineli", "name": "Ağır Destek", "type": KALICI},
	{"n": 156, "a": "boomerang", "b": "fisek", "name": "Dönen Fitil", "type": ARALIKLI},
	{"n": 157, "a": "boomerang", "b": "pence", "name": "Döner Bıçak", "type": KALICI},
	{"n": 158, "a": "boomerang", "b": "topuz", "name": "Sarsan Dönüş", "type": KALICI},
	{"n": 159, "a": "boomerang", "b": "uzunkilic", "name": "Kılıç Fırlatma", "type": ARALIKLI},
	{"n": 160, "a": "boomerang", "b": "gokkusagi", "name": "Işık Çemberi", "type": ARALIKLI},
	{"n": 161, "a": "boomerang", "b": "mizrak", "name": "Dönen Mızrak", "type": KALICI},
	{"n": 162, "a": "boomerang", "b": "kalkan", "name": "Kalkan Fırlatma", "type": KALICI},
	{"n": 163, "a": "boomerang", "b": "yinyang", "name": "Dönen Denge", "type": KALICI},
	{"n": 164, "a": "boomerang", "b": "pompali", "name": "Saçma Dönüş", "type": ARALIKLI},
	{"n": 165, "a": "boomerang", "b": "makineli", "name": "Hızlı Dönüş", "type": KALICI},
	{"n": 166, "a": "fisek", "b": "pence", "name": "Patlayan Kesik", "type": KALICI},
	{"n": 167, "a": "fisek", "b": "topuz", "name": "Sarsıntı Dalgası", "type": ETKILESIM},
	{"n": 168, "a": "fisek", "b": "uzunkilic", "name": "Ateşleme", "type": KALICI},
	{"n": 169, "a": "fisek", "b": "gokkusagi", "name": "Renk Yağmuru", "type": KALICI},
	{"n": 170, "a": "fisek", "b": "mizrak", "name": "Roket Mızrak", "type": ARALIKLI},
	{"n": 171, "a": "fisek", "b": "kalkan", "name": "Geri Tepme", "type": ARALIKLI},
	{"n": 172, "a": "fisek", "b": "yinyang", "name": "Kutlama", "type": KALICI},
	{"n": 173, "a": "fisek", "b": "pompali", "name": "Patlayan Saçma", "type": KALICI},
	{"n": 174, "a": "fisek", "b": "makineli", "name": "Cephane Sandığı", "type": KALICI},
	{"n": 175, "a": "pence", "b": "topuz", "name": "Vahşi Kombo", "type": KALICI},
	{"n": 176, "a": "pence", "b": "uzunkilic", "name": "Çapraz Kesik", "type": ETKILESIM},
	{"n": 177, "a": "pence", "b": "gokkusagi", "name": "Hilal", "type": ARALIKLI},
	{"n": 178, "a": "pence", "b": "mizrak", "name": "Uzun Sap", "type": KALICI},
	{"n": 179, "a": "pence", "b": "kalkan", "name": "Diken Kalkan", "type": KALICI},
	{"n": 180, "a": "pence", "b": "yinyang", "name": "Ruh Hasadı", "type": KALICI},
	{"n": 181, "a": "pence", "b": "pompali", "name": "Yakın Mesafe", "type": KALICI},
	{"n": 182, "a": "pence", "b": "makineli", "name": "Kesik ve Kurşun", "type": ETKILESIM},
	{"n": 183, "a": "topuz", "b": "uzunkilic", "name": "Ezici Savuruş", "type": KALICI},
	{"n": 184, "a": "topuz", "b": "gokkusagi", "name": "Kırık Işık", "type": KALICI},
	{"n": 185, "a": "topuz", "b": "mizrak", "name": "Kazık", "type": ETKILESIM},
	{"n": 186, "a": "topuz", "b": "kalkan", "name": "Örs", "type": ETKILESIM},
	{"n": 187, "a": "topuz", "b": "yinyang", "name": "Kutsal Çekiç", "type": ARALIKLI},
	{"n": 188, "a": "topuz", "b": "pompali", "name": "Kırıcı Saçma", "type": KALICI},
	{"n": 189, "a": "topuz", "b": "makineli", "name": "Sarsılmış Hedefler", "type": ETKILESIM},
	{"n": 190, "a": "uzunkilic", "b": "gokkusagi", "name": "Işık Kılıcı", "type": KALICI},
	{"n": 191, "a": "uzunkilic", "b": "mizrak", "name": "Şövalye Hücumu", "type": KALICI},
	{"n": 192, "a": "uzunkilic", "b": "kalkan", "name": "Klasik İkili", "type": KALICI},
	{"n": 193, "a": "uzunkilic", "b": "yinyang", "name": "Paladin", "type": KALICI},
	{"n": 194, "a": "uzunkilic", "b": "pompali", "name": "Süvari", "type": KALICI},
	{"n": 195, "a": "uzunkilic", "b": "makineli", "name": "Koruma Ateşi", "type": KALICI},
	{"n": 196, "a": "gokkusagi", "b": "mizrak", "name": "Işık Mızrağı", "type": ARALIKLI},
	{"n": 197, "a": "gokkusagi", "b": "kalkan", "name": "Ayna Kalkan", "type": KALICI},
	{"n": 198, "a": "gokkusagi", "b": "yinyang", "name": "Aydınlanma", "type": KALICI},
	{"n": 199, "a": "gokkusagi", "b": "pompali", "name": "Renk Saçması", "type": KALICI},
	{"n": 200, "a": "gokkusagi", "b": "makineli", "name": "Lazer Gösterisi", "type": KALICI},
	{"n": 201, "a": "mizrak", "b": "kalkan", "name": "Falanks", "type": KALICI},
	{"n": 202, "a": "mizrak", "b": "yinyang", "name": "Kutsal Mızrak", "type": KALICI},
	{"n": 203, "a": "mizrak", "b": "pompali", "name": "Süngülü Pompalı", "type": KALICI},
	{"n": 204, "a": "mizrak", "b": "makineli", "name": "Hat Taraması", "type": KALICI},
	{"n": 205, "a": "kalkan", "b": "yinyang", "name": "Koruyucu", "type": ARALIKLI},
	{"n": 206, "a": "kalkan", "b": "pompali", "name": "Kalkan ve Namlu", "type": ETKILESIM},
	{"n": 207, "a": "kalkan", "b": "makineli", "name": "Mobil Siper", "type": KALICI},
	{"n": 208, "a": "yinyang", "b": "pompali", "name": "Denge Saçması", "type": KALICI},
	{"n": 209, "a": "yinyang", "b": "makineli", "name": "Sakin Tetik", "type": KALICI},
	{"n": 210, "a": "pompali", "b": "makineli", "name": "Cephanelik", "type": KALICI},
]

const C_FIRE := Color(1.0, 0.6, 0.2)
const C_VOLT := Color(0.65, 0.85, 1.0)
const C_VENOM := Color(0.6, 1.0, 0.4)
const C_ARC := Color(0.88, 0.55, 1.0)
const C_LIGHT := Color(1.0, 0.95, 0.8)
const C_ICE := Color(0.75, 0.9, 1.0)

const FX := {
	1: {"pair": {"k": "fragile", "pct": 0.3, "dur": 3.0, "cd": 3.0, "per": true, "then": [{"k": "shards", "count": 3, "r": 90.0, "ap": 0.5, "slow": 0.3, "freeze": 0.8}]}},
	2: {"pair": {"k": "discord", "ap": 1.4, "frozen_mult": 1.6, "r": 100.0, "cd": 3.0, "per": true, "aoe": true}},
	3: {"pair": {"k": "chain", "count": 5, "r": 130.0, "ap": 0.5, "col": "ice", "freeze": 0.8, "slow": 0.3, "slow_dur": 2.0, "cd": 2.0, "per": true, "aoe": true}},
	4: {"hit": [{"on": "tabanca", "k": "slow", "pct": 0.3, "dur": 2.0}, {"on": "tabanca", "k": "freeze_area", "every_n": 6, "r": 70.0, "dur": 1.0, "ap": 0.4}], "look": {"tabanca": "buz_c"}},
	5: {"pair": {"k": "spread", "need": "poisoned", "count": 5, "r": 100.0, "dur_pct": 1.0, "cd": 3.0, "per": true, "aoe": true, "then": [{"k": "freeze_area", "r": 70.0, "dur": 0.8, "ap": 0.3}]}},
	6: {"hit": [{"on": "tufek", "k": "behind", "count": 4, "ap": 0.4, "col": "ice", "len": 180.0, "slow": 0.35, "slow_dur": 2.0, "freeze": 0.6}], "look": {"tufek": "buz_c"}},
	7: {"hit": [{"on": "buz_asasi", "k": "tag", "tag": "cold", "dur": 3.0}, {"on": "arcane", "k": "chain", "need": "tag:cold", "count": 2, "r": 160.0, "pct": 0.6, "col": "arc", "freeze": 1.0, "slow": 0.3, "slow_dur": 2.0, "cd": 0.6, "per": true}]},
	8: {"hit": [{"on": "yay", "k": "shards", "count": 3, "r": 90.0, "ap": 0.35, "slow": 0.3, "freeze": 0.5, "max": 6, "win": 1.0}], "look": {"yay": "buz_c"}},
	9: {"hit": [{"on": "crossbow", "k": "slow_area", "r": 52.0, "pct": 0.35, "dur": 1.5}], "ev": [{"w": "crossbow", "e": "balista", "k": "freeze_area", "r": 88.0, "dur": 1.5, "ap": 0.5}], "look": {"crossbow": "buz_c"}},
	10: {"stats": {"boomerang": {"rico_count": 1}}, "hit": [{"on": "boomerang", "k": "slow", "pct": 0.3, "dur": 2.0}], "ev": [{"w": "boomerang", "e": "rico", "k": "freeze", "dur": 1.0, "sheet": "crystal_burst"}]},
	11: {"hit": [{"on": "buz_asasi", "k": "tag", "tag": "cold", "dur": 3.0}], "ev": [{"w": "fisek", "e": "explode", "k": "zap", "all": true, "each_need": "tag:cold", "ap": 1.0, "freeze": 1.0, "slow": 0.4, "slow_dur": 2.0}]},
	12: {"ev": [{"w": "pence", "e": "swing", "k": "slow", "all": true, "pct": 0.3, "dur": 2.0}, {"w": "pence", "e": "swing", "k": "freeze_area", "chance": 0.25, "r": 88.0, "dur": 1.0, "ap": 0.4}]},
	13: {"pair": {"k": "freeze_area", "r": 100.0, "dur": 1.2, "ap": 0.6, "slow": 0.3, "slow_dur": 2.0, "cd": 3.0, "per": true, "aoe": true}},
	14: {"pair": {"k": "execute", "r": 120.0, "pct": 0.15, "cd": 2.0, "per": false, "aoe": true, "then": [{"k": "nova", "r": 88.0, "ap": 0.4, "slow": 0.4, "slow_dur": 2.0, "freeze": 1.0, "sheet": "freeze"}]}},
	15: {"hit": [{"on": "gokkusagi", "k": "chain", "count": 2, "r": 100.0, "pct": 0.6, "col": "light", "slow": 0.3, "freeze": 0.6, "cd": 0.3}]},
	16: {"ev": [{"w": "mizrak", "e": "thrust", "k": "at_end", "cd": 2.0, "do": {"k": "freeze_area", "r": 88.0, "dur": 1.2, "ap": 0.5}}]},
	17: {"pair": {"k": "fling", "dist": 80.0, "ap": 0.6, "push": 30.0, "land_r": 40.0, "freeze": 1.0, "slow": 0.4, "slow_dur": 2.0, "cd": 2.0, "per": true, "aoe": true}},
	18: {"ev": [{"w": "yinyang", "e": "yin_shield", "k": "nova", "at": "self", "r": 80.0, "ap": 0.3, "sheet": "freeze", "freeze": 1.0, "slow": 0.4, "slow_dur": 2.0, "cd": 1.5}]},
	19: {"hit": [{"on": "pompali", "k": "slow", "pct": 0.25, "dur": 1.5, "hits": "any"}, {"on": "pompali", "k": "freeze", "chance": 0.15, "dur": 0.8, "sheet": "crystal_burst", "hits": "any"}], "look": {"pompali": C_ICE}},
	20: {"hit": [{"on": "makineli", "k": "slow", "pct": 0.15, "dur": 1.0}], "ev": [{"w": "makineli", "e": "reload", "on_state": true, "k": "freeze_area", "r": 88.0, "dur": 1.2, "ap": 0.4, "slow": 0.3, "slow_dur": 2.0}]},
	21: {"hit": [{"on": "dagger", "k": "burn"}], "pair": {"k": "pop", "what": "burn", "need": "burning", "pct": 1.5, "count": 3, "r": 90.0, "splash_pct": 0.5, "cd": 3.0, "per": true, "aoe": true}},
	22: {"pair": {"k": "cascade", "ap": 0.6, "r": 60.0, "depth": 3, "fx": "volt", "dur": 3.0, "cd": 2.0, "per": true}},
	23: {"ev": [{"w": "dagger", "e": "burst", "k": "salvo", "to": "tabanca", "count": 4, "pct": 0.6}]},
	24: {"hit": [{"on": "dagger", "k": "poison"}, {"on": "dagger", "k": "spread", "need": "poisoned", "count": 2, "r": 90.0, "dur_pct": 1.0, "cd": 1.0, "per": true}]},
	25: {"pair": {"k": "bomb", "time": 1.0, "ap": 0.6, "pct": 0.5, "r": 60.0, "cd": 2.5, "per": true, "aoe": true}},
	26: {"hit": [{"on": "dagger", "k": "rune", "chance": 0.2, "delay": 0.8, "r": 52.0, "ap": 0.6, "cd": 0.5}]},
	27: {"hit": [{"on": "dagger", "k": "mark", "dur": 0.8, "cd": 0.4, "per": true}], "death": [{"on": "yay", "k": "arrow", "count": 3, "pct": 0.6, "r": 320.0, "max": 4, "win": 1.0}]},
	28: {"pair": {"k": "blast", "r": 65.0, "ap": 0.9, "sheet": "kb_ates", "cd": 2.0, "per": true, "aoe": true}},
	29: {"ev": [{"w": "boomerang", "e": "return", "k": "nova", "at": "self", "r": 65.0, "ap": 0.4, "sheet": "spin_slash", "cd": 1.0}, {"w": "dagger", "e": "burst", "k": "next", "to": "boomerang", "key": "dmg", "pct": 0.5}]},
	30: {"hit": [{"on": "dagger", "k": "blast", "chance": 0.25, "r": 45.0, "ap": 0.5, "sheet": "kb_ates"}], "ev": [{"w": "fisek", "e": "explode", "k": "haste", "to": "dagger", "pct": 0.3, "dur": 2.0}]},
	31: {"ev": [{"w": "pence", "e": "swing", "k": "bleed", "all": true}], "dmg": [{"on": "dagger", "k": "need", "need": "bleeding", "pct": 0.3}], "hit": [{"on": "dagger", "k": "cross", "need": "bleeding", "count": 0, "ap": 0.3, "chance": 0.25}]},
	32: {"pair": {"k": "vuln", "pct": 0.25, "dur": 4.0, "cd": 4.0, "per": true, "then": [{"k": "blades", "at": "t", "count": 6, "r": 100.0, "ap": 0.4, "sheet": "shuriken"}]}},
	33: {"ev": [{"w": "uzunkilic", "e": "swing", "k": "haste", "to": "dagger", "pct": 0.4, "dur": 1.5, "cd": 1.5}, {"w": "dagger", "e": "burst", "k": "wave_sure", "to": "uzunkilic"}, {"w": "dagger", "e": "burst", "k": "ghost", "count": 2, "ap": 0.5, "cd": 0.6}]},
	34: {"pair": {"k": "dazzle", "count": 3, "r": 90.0, "dur": 1.5, "cd": 4.0, "per": true, "aoe": true}},
	35: {"ev": [{"w": "mizrak", "e": "thrust", "k": "bleed", "all": true}, {"w": "mizrak", "e": "cirit_hit", "k": "cross", "count": 0, "ap": 0.6}]},
	36: {"ev": [{"w": "kalkan", "e": "bash", "k": "blades", "icon": "dagger", "count": 5, "spread_deg": 70.0, "r": 170.0, "ap": 0.4, "bleed": true, "cd": 1.0}]},
	37: {"ev": [{"w": "dagger", "e": "burst", "k": "shield", "ap": 0.08, "show": true, "cd": 1.0}, {"w": "dagger", "e": "burst", "k": "salvo", "to": "yinyang", "count": 3, "pct": 0.5, "cd": 0.8}]},
	38: {"pair": {"k": "fling", "dist": 70.0, "ap": 0.5, "push": 25.0, "land_r": 40.0, "cd": 2.0, "per": true, "aoe": true}},
	39: {"dmg": [{"on": "makineli", "k": "near", "within": 100.0, "pct": 0.25}], "ev": [{"w": "dagger", "e": "burst", "k": "salvo", "to": "makineli", "count": 5, "pct": 0.5, "gap": 0.04}]},
	40: {"hit": [{"on": "lightning_staff", "k": "burn"}], "pair": {"k": "cascade", "now": true, "ap": 0.45, "r": 60.0, "depth": 2, "fx": "fire", "dur": 1.5, "cd": 3.0, "per": true, "aoe": true}},
	41: {"hit": [{"on": "tabanca", "k": "burn"}, {"on": "tabanca", "k": "blast", "need": "burning", "r": 45.0, "ap": 0.35, "sheet": "kb_ates", "cd": 0.5, "per": true}], "look": {"tabanca": "fire"}},
	42: {"hit": [{"on": "tuftuf", "k": "burn"}], "pair": {"k": "pop", "what": "poison", "need": "poisoned", "pct": 1.5, "count": 4, "r": 90.0, "splash_pct": 0.5, "cd": 3.0, "per": true, "aoe": true, "then": [{"k": "nova", "r": 50.0, "sheet": "zehir_sivi", "burn": true}]}},
	43: {"hit": [{"on": "tufek", "k": "burn"}, {"on": "tufek", "k": "behind", "count": 6, "ap": 0.3, "col": "fire", "len": 200.0, "burn": true}], "look": {"tufek": "fire"}},
	44: {"hit": [{"on": "arcane", "k": "burn"}], "every": {"on": "arcane", "sec": 3.0, "k": "fireball", "r": 70.0, "ap": 1.0}},
	45: {"hit": [{"on": "yay", "k": "burn"}, {"on": "yay", "k": "cascade", "need": "burning", "ap": 0.4, "r": 50.0, "depth": 1, "fx": "fire", "dur": 1.0, "cd": 0.5, "per": true}], "look": {"yay": "fire"}},
	46: {"hit": [{"on": "crossbow", "k": "burn"}], "pair": {"k": "amp", "what": "burn", "need": "burning", "ext": 2.0, "pct": 0.4, "cd": 3.0, "per": true}, "ev": [{"w": "crossbow", "e": "balista", "need_any": "burning", "k": "nova", "r": 75.0, "ap": 1.0, "burn": true, "sheet": "kb_ates"}]},
	47: {"hit": [{"on": "boomerang", "k": "burn"}], "ev": [{"w": "boomerang", "e": "apex", "k": "nova", "r": 65.0, "ap": 0.4, "burn": true, "sheet": "kb_ates", "cd": 2.0}], "look": {"boomerang": "fire"}},
	48: {"ev": [{"w": "fisek", "e": "explode", "k": "blasts", "count": 4, "r": 45.0, "ap": 0.4, "spread": 60.0, "burn": true}]},
	49: {"ev": [{"w": "pence", "e": "swing", "k": "burn", "all": true}, {"w": "pence", "e": "swing", "k": "flame_wave", "every_n": 3, "r": 140.0, "ap": 0.5, "width": 40.0}]},
	50: {"pair": {"k": "embers", "need": "burning", "count": 6, "r": 110.0, "ap": 0.4, "burn": true, "cd": 3.0, "per": true, "aoe": true}, "ev": [{"w": "topuz", "e": "pulse", "k": "burn", "all": true}]},
	51: {"ev": [{"w": "uzunkilic", "e": "swing", "k": "burn", "all": true}, {"w": "uzunkilic", "e": "swing", "k": "flame_wave", "r": 120.0, "ap": 0.4, "width": 40.0}]},
	52: {"hit": [{"on": "gokkusagi", "k": "burn"}], "dmg": [{"on": "fire_staff", "k": "need", "need": "dazzled", "pct": 0.4}], "ev": [{"w": "gokkusagi", "e": "dazzle", "k": "blast", "r": 60.0, "ap": 0.6, "sheet": "kb_ates", "burn": true}]},
	53: {"ev": [{"w": "mizrak", "e": "thrust", "k": "burn", "all": true}, {"w": "mizrak", "e": "cirit_hit", "k": "blast", "r": 45.0, "ap": 0.4, "sheet": "kb_ates", "burn": true}]},
	54: {"hurt": [{"w": "kalkan", "k": "touch", "do": {"k": "nova", "at": "self", "r": 60.0, "ap": 0.5, "burn": true, "sheet": "kb_ates", "cd": 1.5}}], "ev": [{"w": "kalkan", "e": "bash", "k": "burn", "all": true}]},
	55: {"hit": [{"on": "fire_staff", "k": "mark", "dur": 3.0, "cd": 2.5, "per": true}, {"on": "yinyang", "k": "burn"}, {"on": "yinyang", "k": "blast", "need": "burning", "r": 50.0, "ap": 0.5, "sheet": "kb_ates", "cd": 0.6, "per": true}], "death": [{"on": "fire_staff", "k": "shield", "ap": 0.04, "cd": 0.5, "show": true}]},
	56: {"hit": [{"on": "pompali", "k": "burn"}], "ev": [{"w": "pompali", "e": "volley", "near": 110.0, "k": "cone_blast", "r": 60.0, "ap": 0.5, "burn": true, "cd": 1.0}], "look": {"pompali": C_FIRE}},
	57: {"hit": [{"on": "makineli", "k": "burn", "while": "hot"}, {"on": "makineli", "k": "blast", "need": "burning", "every_n": 10, "r": 45.0, "ap": 0.5, "sheet": "kb_ates"}], "look": {"makineli": C_FIRE}},
	58: {"hit": [{"on": "tabanca", "k": "chain", "count": 2, "r": 110.0, "pct": 0.4}, {"on": "tabanca", "k": "stun", "chance": 0.15, "dur": 0.5}], "look": {"tabanca": C_VOLT}},
	59: {"pair": {"k": "thunder", "need": "poisoned", "r": 70.0, "ap": 0.6, "dur": 0.4, "cd": 3.0, "per": true, "aoe": true, "then": [{"k": "amp", "what": "poison", "pct": 0.5, "dur": 3.0}]}, "jump": [{"need": "poisoned", "from": "src", "pct": 0.3}]},
	60: {"every": {"on": "tufek", "sec": 6.0, "k": "rail", "pct": 0.6}},
	61: {"hit": [{"on": "arcane", "k": "chain", "count": 3, "r": 150.0, "ap": 0.35}]},
	62: {"hit": [{"on": "yay", "k": "bolt", "chance": 0.3, "count": 3, "r": 110.0, "ap": 0.5}], "look": {"yay": C_VOLT}},
	63: {"pair": {"k": "pull", "r": 140.0, "dist": 50.0, "cd": 3.0, "per": true, "aoe": true, "then": [{"k": "thunder", "r": 60.0, "ap": 0.5, "dur": 0.3}]}},
	64: {"hit": [{"on": "boomerang", "k": "chain", "count": 1, "r": 100.0, "ap": 0.3, "hits": "any"}], "ev": [{"w": "boomerang", "e": "apex", "k": "thunder", "r": 70.0, "ap": 0.5, "dur": 0.3, "cd": 3.0}], "look": {"boomerang": C_VOLT}},
	65: {"ev": [{"w": "fisek", "e": "explode", "k": "bolt", "count": 4, "r": 160.0, "ap": 0.6, "stun": 0.5}]},
	66: {"hit": [{"on": "pence", "k": "chain", "count": 1, "r": 100.0, "pct": 0.4, "hits": "any"}], "jump": [{"need": "bleeding", "from": "t", "pct": 0.3}]},
	67: {"pair": {"k": "thunder", "r": 75.0, "ap": 0.5, "dur": 0.5, "cd": 3.0, "per": true, "aoe": true}},
	68: {"ev": [{"w": "uzunkilic", "e": "wave_hit", "k": "zap", "ap": 0.4, "fx": "bolt", "max": 8, "win": 1.0}], "hit": [{"on": "uzunkilic", "k": "chain", "chance": 0.3, "count": 1, "r": 100.0, "pct": 0.3, "hits": "any"}]},
	69: {"pair": {"k": "cascade", "now": true, "ap": 0.3, "r": 70.0, "depth": 2, "fx": "volt", "dur": 1.5, "cd": 3.0, "per": true, "aoe": true}},
	70: {"ev": [{"w": "mizrak", "e": "thrust", "k": "zap", "all": true, "ap": 0.3, "fx": "bolt", "max": 6, "win": 1.0}]},
	71: {"ev": [{"w": "kalkan", "e": "bash", "k": "chain", "all": true, "count": 2, "r": 100.0, "ap": 0.4, "cd": 0.5}]},
	72: {"hit": [{"on": "lightning_staff", "k": "shield", "of": 0.06, "bank": 1.0, "show": true}], "ev": [{"w": "yinyang", "e": "yin_shield", "k": "bolt", "count": 3, "r": 200.0, "ap": 0.4, "cd": 1.2}]},
	73: {"hit": [{"on": "pompali", "k": "chain", "chance": 0.2, "count": 2, "r": 100.0, "pct": 0.3, "hits": "any"}], "look": {"pompali": C_VOLT}},
	74: {"ev": [{"w": "makineli", "e": "fire", "k": "bolt", "every_n": 8, "count": 2, "r": 200.0, "ap": 0.5, "skip_t": false}]},
	75: {"hit": [{"on": "tabanca", "k": "poison"}], "ev": [{"w": "tabanca", "e": "reload", "on_state": true, "k": "nova", "at": "self", "r": 70.0, "ap": 0.2, "poison": true, "sheet": "zehir_sivi"}], "look": {"tabanca": "zehir_damla"}},
	76: {"ev": [{"w": "tabanca", "e": "reload", "on_state": true, "k": "salvo", "to": "tufek", "count": 3, "pct": 0.7}, {"w": "tufek", "e": "reload", "on_state": true, "k": "salvo", "to": "tabanca", "count": 4, "pct": 0.6}], "lvl3": "count"},
	77: {"hit": [{"on": "tabanca", "k": "mark", "dur": 0.8, "cd": 0.3, "per": true}], "death": [{"on": "arcane", "k": "shot", "to": "arcane", "count": 2, "pct": 0.7, "max": 4, "win": 1.0}]},
	78: {"add": [{"w": "yay", "key": "speed", "while": "reloading", "of": "tabanca", "v": 0.4}], "ev": [{"w": "tabanca", "e": "reload", "on_state": true, "k": "ring", "to": "yay", "count": 8, "pct": 0.5, "cd": 2.0}, {"w": "yay", "e": "fan", "k": "salvo", "to": "tabanca", "count": 2, "pct": 0.6}]},
	79: {"every": {"on": "crossbow", "sec": 4.0, "k": "arm"}, "ev": [{"w": "crossbow", "e": "fire", "armed": true, "k": "salvo", "to": "crossbow", "count": 4, "pct": 0.7}]},
	80: {"hit": [{"on": "tabanca", "k": "chain", "count": 1, "r": 130.0, "pct": 0.6, "col": "steel"}], "ev": [{"w": "boomerang", "e": "return", "k": "ammo", "to": "tabanca", "count": 3, "cd": 2.0}]},
	81: {"ev": [{"w": "fisek", "e": "explode", "k": "ammo", "to": "tabanca", "full": true, "cd": 3.0, "then": [{"k": "charge", "to": "tabanca", "count": 6}]}], "hit": [{"on": "tabanca", "k": "blast", "charged": true, "r": 40.0, "ap": 0.35, "sheet": "kb_ates"}]},
	82: {"hit": [{"on": "tabanca", "k": "behind", "near": 110.0, "count": 4, "len": 130.0, "w": 36.0, "pct": 0.5, "col": "steel", "bleed": true, "cd": 0.15}, {"on": "tabanca", "k": "cross", "need": "bleeding", "count": 0, "ap": 0.35, "cd": 0.4, "per": true}]},
	83: {"pair": {"k": "domino", "count": 5, "r": 120.0, "ap": 0.5, "cd": 3.0, "per": true, "aoe": true}},
	84: {"pierce": [{"w": "tabanca", "chance": 1.0, "count": 1, "pct": 0.6}], "ev": [{"w": "uzunkilic", "e": "wave", "k": "salvo", "to": "tabanca", "count": 3, "pct": 0.6, "cd": 1.0}]},
	85: {"hit": [{"on": "tabanca", "k": "light", "count": 3, "r": 140.0, "pct": 0.35}], "look": {"tabanca": C_LIGHT}},
	86: {"ev": [{"w": "mizrak", "e": "cirit", "k": "salvo", "to": "tabanca", "count": 4, "pct": 0.6}]},
	87: {"hurt": [{"w": "kalkan", "k": "guard", "while": "reloading", "of": "tabanca", "pct": 0.35}], "ev": [{"w": "tabanca", "e": "reload", "on_state": true, "k": "nova", "at": "self", "r": 65.0, "ap": 0.3, "knock": 50.0, "sheet": "kb_hava"}]},
	88: {"ev": [{"w": "yinyang", "e": "yin_shield", "k": "charge", "to": "tabanca", "count": 3, "cd": 2.0}], "hit": [{"on": "tabanca", "k": "blast", "charged": true, "r": 50.0, "ap": 0.5, "sheet": "kb_ates"}]},
	89: {"ev": [{"w": "pompali", "e": "reload", "on_state": true, "k": "ammo", "to": "tabanca", "full": true}, {"w": "pompali", "e": "reload", "on_state": true, "k": "ring", "to": "tabanca", "count": 10, "pct": 0.5}, {"w": "tabanca", "e": "reload", "on_state": true, "k": "salvo", "to": "pompali", "count": 1, "pct": 0.5, "cd": 1.5}]},
	90: {"add": [{"w": "tabanca", "key": "speed", "while": "firing", "of": "makineli", "v": 0.2}, {"w": "makineli", "key": "speed", "while": "firing", "of": "tabanca", "v": 0.2}], "ev": [{"w": "makineli", "e": "reload", "on_state": true, "k": "salvo", "to": "tabanca", "count": 6, "pct": 0.5, "gap": 0.05}]},
	91: {"hit": [{"on": "tufek", "k": "poison"}, {"on": "tufek", "k": "behind", "count": 5, "ap": 0.2, "col": "venom", "len": 180.0, "poison": true}], "dmg": [{"on": "tufek", "k": "need", "need": "poisoned", "pct": 0.3}], "look": {"tufek": "zehir_damla"}},
	92: {"hit": [{"on": "arcane", "k": "chain", "need": "poisoned", "count": 2, "r": 150.0, "pct": 0.5, "col": "venom", "poison": true, "cd": 0.5, "per": true}]},
	93: {"pair": {"k": "nova", "need": "poisoned", "r": 70.0, "ap": 0.3, "slow": 0.4, "slow_dur": 2.0, "poison": true, "sheet": "zehir_sivi", "cd": 3.0, "per": true, "aoe": true}},
	94: {"pair": {"k": "root", "dur": 1.0, "amp": 2.0, "cd": 4.0, "per": true, "aoe": true, "then": [{"k": "rain", "count": 1, "spread": 0.0, "r": 60.0, "ap": 0.7}, {"k": "nova", "wait": 0.2, "r": 65.0, "ap": 0.2, "poison": true, "sheet": "zehir_sivi"}]}},
	95: {"hit": [{"on": "boomerang", "k": "poison", "hits": "any"}], "ev": [{"w": "boomerang", "e": "return", "k": "nova", "at": "self", "r": 70.0, "ap": 0.2, "poison": true, "sheet": "zehir_sivi", "cd": 2.0}], "look": {"boomerang": "zehir_damla"}},
	96: {"ev": [{"w": "fisek", "e": "explode", "need_any": "poisoned", "k": "pop", "what": "poison", "all": true, "each_need": "poisoned", "pct": 1.5, "count": 2, "r": 80.0, "splash_pct": 0.5}]},
	97: {"ev": [{"w": "pence", "e": "swing", "k": "poison", "all": true}], "hit": [{"on": "pence", "k": "mark", "need": "poisoned", "dur": 0.6, "cd": 0.5, "per": true}], "death": [{"on": "pence", "k": "spread_from", "count": 3, "r": 90.0}]},
	98: {"pair": {"k": "cascade", "need": "poisoned", "ap": 0.5, "r": 65.0, "depth": 3, "fx": "venom", "poison": true, "dur": 3.0, "cd": 2.0, "per": true}},
	99: {"ev": [{"w": "uzunkilic", "e": "wave_hit", "k": "poison"}, {"w": "uzunkilic", "e": "swing", "k": "pop", "all": true, "each_need": "poisoned", "what": "poison", "pct": 0.6, "cd": 1.0}]},
	100: {"hit": [{"on": "gokkusagi", "k": "poison"}, {"on": "gokkusagi", "k": "spread", "need": "poisoned", "count": 2, "r": 90.0, "dur_pct": 1.0, "cd": 1.0, "per": true, "hits": "any"}]},
	101: {"ev": [{"w": "mizrak", "e": "thrust", "k": "poison", "all": true}, {"w": "mizrak", "e": "cirit_hit", "k": "pop", "need": "poisoned", "what": "poison", "pct": 1.0}]},
	102: {"ev": [{"w": "kalkan", "e": "bash", "k": "poison", "all": true}], "hurt": [{"w": "kalkan", "k": "touch", "do": {"k": "zap", "need": "poisoned", "ap": 0.5, "cd": 0.5}}]},
	103: {"hit": [{"on": "tuftuf", "k": "mark", "dur": 6.0, "cd": 5.0, "per": true}], "death": [{"on": "tuftuf", "k": "heal", "pct": 0.02, "ally": true, "max": 2, "win": 1.0}, {"on": "tuftuf", "k": "nova", "r": 50.0, "ap": 0.3, "poison": true, "sheet": "zehir_sivi", "max": 3, "win": 1.0}]},
	104: {"hit": [{"on": "pompali", "k": "poison"}, {"on": "pompali", "k": "blast", "need": "poisoned", "chance": 0.2, "r": 40.0, "ap": 0.25, "sheet": "zehir_sivi", "poison": true, "hits": "any"}], "look": {"pompali": C_VENOM}},
	105: {"hit": [{"on": "makineli", "k": "extend", "sec": 0.5, "cap": 4.0, "cd": 0.2, "per": true}, {"on": "makineli", "k": "pop", "need": "poisoned", "what": "poison", "pct": 0.6, "count": 3, "r": 90.0, "splash_pct": 0.5, "every_n": 8}]},
	106: {"hit": [{"on": "tufek", "k": "chain", "count": 3, "r": 150.0, "pct": 0.5, "col": "arc"}], "look": {"tufek": "arcane_c"}},
	107: {"hit": [{"on": "yay", "k": "tag", "tag": "t107", "dur": 3.0, "sheet": "execute_mark", "cd": 3.0, "per": true}, {"on": "tufek", "k": "chain", "need": "tag:t107", "count": 1, "r": 140.0, "pct": 0.6, "col": "steel"}], "dmg": [{"on": "tufek", "k": "need", "need": "tag:t107", "pct": 0.5}]},
	108: {"pierce": [{"w": "crossbow", "chance": 1.0, "count": 2, "pct": 0.8}, {"w": "tufek", "chance": 1.0, "count": 1, "pct": 1.0}], "ev": [{"w": "crossbow", "e": "balista", "k": "salvo", "to": "tufek", "count": 2, "pct": 0.8}]},
	109: {"ev": [{"w": "boomerang", "e": "return", "k": "salvo", "to": "tufek", "count": 2, "pct": 1.0, "cd": 2.0}]},
	110: {"every": {"on": "tufek", "sec": 4.0, "k": "boom", "r": 70.0, "ap": 1.0}},
	111: {"pair": {"k": "doom", "dur": 3.0, "cd": 2.0, "per": true}, "death": [{"on": "tufek", "k": "blast", "r": 65.0, "ap": 0.6, "sheet": "kb_kan", "bleed": true}, {"on": "tufek", "k": "ammo", "to": "tufek", "full": true, "cd": 2.0}]},
	112: {"pair": {"k": "fling", "dist": 100.0, "ap": 0.7, "push": 35.0, "land_r": 45.0, "cd": 3.0, "per": true, "aoe": true}},
	113: {"ev": [{"w": "uzunkilic", "e": "swing", "k": "salvo", "to": "tufek", "count": 2, "pct": 0.7, "min_victims": 3, "cd": 1.0}], "hit": [{"on": "tufek", "k": "ghost", "count": 2, "ap": 0.5, "at_nth": 3, "hits": "any", "cd": 0.8}]},
	114: {"every": {"on": "tufek", "sec": 3.0, "k": "prism", "count": 5, "r": 160.0, "ap": 0.4}},
	115: {"pierce": [{"w": "tufek", "chance": 1.0, "count": 1, "pct": 1.0}], "ev": [{"w": "mizrak", "e": "cirit", "k": "salvo", "to": "tufek", "count": 2, "pct": 1.0}]},
	116: {"ev": [{"w": "kalkan", "e": "bash", "k": "charge", "to": "tufek", "count": 2}], "hit": [{"on": "tufek", "k": "blast", "charged": true, "r": 60.0, "ap": 0.8, "knock": 40.0, "sheet": "kb_ates"}]},
	117: {"add": [{"w": "yinyang", "key": "speed", "while": "reloading", "of": "tufek", "v": 0.8}], "ev": [{"w": "tufek", "e": "reload", "on_state": true, "k": "shield", "ap": 0.06, "low": false, "show": true}, {"w": "tufek", "e": "reload", "on_state": true, "k": "salvo", "to": "yinyang", "count": 5, "pct": 0.7}]},
	118: {"hit": [{"on": "pompali", "k": "tag", "tag": "t118", "dur": 2.0, "hits": "any"}, {"on": "tufek", "k": "behind", "need": "tag:t118", "count": 6, "ap": 0.3, "len": 140.0, "w": 40.0, "col": "steel"}]},
	119: {"hit": [{"on": "makineli", "k": "slow", "pct": 0.2, "dur": 1.5}, {"on": "makineli", "k": "tag", "tag": "t119", "dur": 2.0}, {"on": "tufek", "k": "blast", "need": "tag:t119", "r": 45.0, "ap": 0.4, "sheet": "kb_ates", "cd": 0.5}]},
	120: {"ev": [{"w": "yay", "e": "fan", "k": "shot", "to": "arcane", "count": 2, "pct": 0.6}]},
	121: {"pair": {"k": "rune", "delay": 1.0, "r": 80.0, "ap": 0.9, "cd": 2.0, "per": true, "aoe": true}},
	122: {"ev": [{"w": "boomerang", "e": "return", "k": "shot", "to": "arcane", "count": 3, "pct": 0.6, "cd": 2.0}]},
	123: {"ev": [{"w": "fisek", "e": "fire", "every_n": 2, "k": "shot", "to": "fisek", "pct": 0.8, "second": true}]},
	124: {"hit": [{"on": "pence", "k": "mark", "dur": 0.6, "cd": 0.4, "per": true}], "death": [{"on": "arcane", "k": "shot", "to": "arcane", "pct": 0.6, "max": 5, "win": 1.0}]},
	125: {"pair": {"k": "pull", "r": 150.0, "dist": 60.0, "cd": 3.0, "per": true, "aoe": true, "then": [{"k": "nova", "r": 60.0, "ap": 0.7, "sheet": "kb_mor"}]}},
	126: {"every": {"on": "uzunkilic", "sec": 2.0, "k": "arm"}, "ev": [{"w": "uzunkilic", "e": "swing", "armed": true, "k": "ghost", "count": 3, "ap": 0.6}]},
	127: {"hit": [{"on": "gokkusagi", "k": "behind", "count": 3, "pct": 0.6, "col": "light", "len": 150.0, "cd": 0.3}]},
	128: {"ev": [{"w": "mizrak", "e": "thrust", "k": "ghost_end", "r": 60.0, "pct": 0.8}]},
	129: {"every": {"on": "arcane", "sec": 6.0, "k": "shield", "ap": 0.2, "nova": {"k": "nova", "at": "self", "r": 65.0, "ap": 0.5, "sheet": "kb_mor"}}},
	130: {"hit": [{"on": "yinyang", "k": "chain", "count": 2, "r": 130.0, "pct": 0.5, "col": "arc"}]},
	131: {"hit": [{"on": "pompali", "k": "chain", "chance": 0.3, "count": 1, "r": 110.0, "pct": 0.6, "col": "arc", "hits": "any"}], "look": {"pompali": C_ARC}},
	132: {"ev": [{"w": "makineli", "e": "fire", "every_n": 5, "k": "shot", "to": "arcane", "count": 2, "pct": 0.5}]},
	133: {"ev": [{"w": "crossbow", "e": "balista", "k": "rain", "count": 8, "ap": 0.3, "spread": 70.0, "r": 26.0}]},
	134: {"ev": [{"w": "boomerang", "e": "return", "k": "shot", "to": "yay", "count": 3, "pct": 0.8, "cd": 1.5}]},
	135: {"hit": [{"on": "yay", "k": "blast", "chance": 0.25, "r": 45.0, "ap": 0.5, "sheet": "kb_isik"}]},
	136: {"pair": {"k": "root", "dur": 1.2, "cd": 3.0, "per": true, "aoe": true, "then": [{"k": "bleed"}, {"k": "pull", "r": 110.0, "dist": 50.0}, {"k": "rain", "wait": 0.25, "count": 6, "ap": 0.35, "spread": 32.0, "r": 26.0}]}},
	137: {"pair": {"k": "blades", "at": "t", "icon": "yay", "count": 8, "r": 130.0, "ap": 0.5, "cd": 2.0, "per": true, "aoe": true}},
	138: {"ev": [{"w": "uzunkilic", "e": "swing", "k": "salvo", "to": "yay", "count": 3, "pct": 0.5, "min_victims": 2, "cd": 1.0}], "hit": [{"on": "yay", "k": "ghost", "count": 2, "ap": 0.5, "every_n": 3}]},
	139: {"hit": [{"on": "yay", "k": "nova", "fan": true, "r": 45.0, "ap": 0.4, "dazzle": 0.6, "sheet": "kb_isik", "max": 2, "win": 1.0}, {"on": "yay", "k": "counter", "to": "gokkusagi", "trait": "dazzle", "sec": 1.0, "fan": true}], "look": {"yay": C_LIGHT}},
	140: {"pierce": [{"w": "yay", "chance": 1.0, "count": 2, "pct": 0.8}], "ev": [{"w": "mizrak", "e": "cirit", "k": "shot", "to": "yay", "count": 3, "pct": 0.6}]},
	141: {"ev": [{"w": "kalkan", "e": "bash", "k": "haste", "to": "yay", "pct": 0.6, "dur": 2.0, "cd": 1.0, "then": [{"k": "salvo", "to": "yay", "count": 2, "pct": 0.6}]}]},
	142: {"ev": [{"w": "yinyang", "e": "yin_shield", "k": "salvo", "to": "yay", "count": 4, "pct": 0.6, "cd": 1.5}]},
	143: {"every": {"on": "yay", "sec": 3.0, "k": "split3", "side": 2, "pct": 0.6}},
	144: {"every": {"on": "makineli", "sec": 3.0, "k": "arm"}, "hit": [{"on": "makineli", "k": "rain", "armed": true, "count": 8, "ap": 0.3, "spread": 70.0, "r": 26.0}]},
	145: {"ev": [{"w": "boomerang", "e": "rico", "k": "counter", "to": "crossbow", "trait": "attacks", "every_key": "bal_every", "every_def": 4, "cd": 1.0}, {"w": "crossbow", "e": "balista", "k": "tag", "tag": "t145", "dur": 3.0, "all": true}], "hit": [{"on": "boomerang", "k": "blast", "need": "tag:t145", "r": 45.0, "ap": 0.4, "sheet": "kb_ates", "cd": 0.5, "per": true}], "dmg": [{"on": "boomerang", "k": "need", "need": "tag:t145", "pct": 0.3}]},
	146: {"hit": [{"on": "crossbow", "k": "embers", "count": 4, "r": 90.0, "ap": 0.3, "burn": true, "max": 4, "win": 1.0}], "look": {"crossbow": "fisek_kivilcim"}},
	147: {"ev": [{"w": "crossbow", "e": "balista", "k": "cross", "all": true, "count": 0, "ap": 0.6, "bleed": true}], "tm": [{"w": "crossbow", "kind": "balista", "need": "bleeding", "pct": 0.3}]},
	148: {"pair": {"k": "root", "dur": 1.0, "ap": 0.8, "cd": 3.0, "per": true, "then": [{"k": "nova", "r": 50.0, "ap": 0.3, "sheet": "kb_toz"}]}},
	149: {"ev": [{"w": "crossbow", "e": "balista", "k": "nova", "r": 75.0, "ap": 0.5, "knock": 60.0, "sheet": "kb_hava"}, {"w": "crossbow", "e": "balista", "k": "wave_sure", "to": "uzunkilic"}]},
	150: {"hit": [{"on": "crossbow", "k": "light", "count": 3, "r": 130.0, "ap": 0.3}], "look": {"crossbow": C_LIGHT}},
	151: {"pair": {"k": "fling", "dist": 80.0, "ap": 0.5, "push": 25.0, "land_r": 40.0, "cd": 2.0, "per": true, "aoe": true}},
	152: {"ev": [{"w": "crossbow", "e": "balista", "k": "shield", "ap": 0.1, "show": true}, {"w": "kalkan", "e": "bash", "k": "rain", "count": 3, "spread": 50.0, "r": 36.0, "ap": 0.5, "cd": 1.5}]},
	153: {"hit": [{"on": "crossbow", "k": "shield", "ap": 0.03, "show": true, "max": 2, "win": 1.0}], "ev": [{"w": "yinyang", "e": "yin_shield", "k": "salvo", "to": "crossbow", "count": 2, "pct": 0.7, "cd": 2.0}]},
	154: {"ev": [{"w": "pompali", "e": "volley", "near": 100.0, "k": "counter", "to": "crossbow", "trait": "attacks", "every_key": "bal_every", "every_def": 4}, {"w": "crossbow", "e": "balista", "k": "tag", "tag": "t154", "dur": 3.0, "all": true}], "dmg": [{"on": "pompali", "k": "need", "need": "tag:t154", "pct": 0.3}], "hit": [{"on": "pompali", "k": "blast", "need": "tag:t154", "chance": 0.25, "r": 40.0, "ap": 0.3, "sheet": "kb_ates", "hits": "any"}]},
	155: {"add": [{"w": "crossbow", "key": "speed", "while": "reloading", "of": "makineli", "v": 0.4}], "ev": [{"w": "crossbow", "e": "balista", "k": "haste", "to": "makineli", "pct": 0.3, "dur": 2.0}, {"w": "makineli", "e": "reload", "on_state": true, "k": "salvo", "to": "crossbow", "count": 3, "pct": 0.6}]},
	156: {"every": {"on": "boomerang", "sec": 3.0, "k": "arm"}, "ev": [{"w": "boomerang", "e": "apex", "armed": true, "k": "blast", "r": 70.0, "ap": 0.9, "sheet": "kb_ates", "burn": true}]},
	157: {"ev": [{"w": "boomerang", "e": "rico", "k": "bleed"}, {"w": "boomerang", "e": "return", "k": "next", "to": "pence", "key": "aoe", "pct": 0.4}], "hit": [{"on": "pence", "k": "cross", "need": "bleeding", "count": 0, "ap": 0.3, "chance": 0.3}]},
	158: {"ev": [{"w": "boomerang", "e": "apex", "k": "stun_area", "r": 65.0, "dur": 0.5, "ap": 0.4, "sheet": "kb_toz", "cd": 2.0}, {"w": "topuz", "e": "pulse", "k": "next", "to": "boomerang", "key": "dmg", "pct": 0.5}]},
	159: {"every": {"on": "uzunkilic", "sec": 3.0, "k": "arm"}, "ev": [{"w": "uzunkilic", "e": "swing", "armed": true, "k": "repeat", "pct": 0.8}, {"w": "boomerang", "e": "return", "k": "wave_sure", "to": "uzunkilic"}]},
	160: {"every": {"on": "boomerang", "sec": 3.0, "k": "arm"}, "ev": [{"w": "boomerang", "e": "apex", "armed": true, "k": "light", "count": 5, "r": 200.0, "pct": 0.5}]},
	161: {"hit": [{"on": "boomerang", "k": "behind", "count": 2, "pct": 0.8, "len": 120.0, "col": "steel", "cd": 0.3}], "ev": [{"w": "mizrak", "e": "cirit", "k": "next", "to": "boomerang", "key": "dmg", "pct": 0.5}]},
	162: {"hit": [{"on": "boomerang", "k": "push", "dist": 45.0}], "ev": [{"w": "boomerang", "e": "rico", "k": "nova", "r": 65.0, "ap": 0.35, "stun": 0.4, "sheet": "kb_hava", "max": 2, "win": 1.0}], "stats": {"boomerang": {"rico_count": 1}}},
	163: {"ev": [{"w": "boomerang", "e": "return", "k": "shield", "ap": 0.05, "show": true, "cd": 1.0}, {"w": "yinyang", "e": "yin_shield", "k": "orbit", "icon": "boomerang", "count": 2, "orbit_r": 62.0, "time": 3.0, "ap": 0.3, "cd": 4.0}]},
	164: {"ev": [{"w": "boomerang", "e": "return", "k": "salvo", "to": "pompali", "count": 1, "pct": 0.8, "cd": 2.0}]},
	165: {"ev": [{"w": "boomerang", "e": "return", "k": "salvo", "to": "makineli", "count": 6, "pct": 0.5, "gap": 0.04, "cd": 1.5}]},
	166: {"ev": [{"w": "pence", "e": "swing", "k": "blast", "chance": 0.35, "r": 50.0, "ap": 0.5, "sheet": "kb_ates"}]},
	167: {"pair": {"k": "blast", "r": 65.0, "ap": 0.7, "sheet": "kb_toz", "cd": 3.0, "per": true, "aoe": true, "then": [{"k": "outward", "r": 100.0, "dist": 60.0}]}},
	168: {"ev": [{"w": "uzunkilic", "e": "wave_hit", "k": "blast", "r": 40.0, "ap": 0.35, "sheet": "kb_ates", "max": 6, "win": 1.0}, {"w": "fisek", "e": "explode", "k": "wave_sure", "to": "uzunkilic"}]},
	169: {"ev": [{"w": "fisek", "e": "explode", "k": "dazzle", "all": true, "dur": 1.0}], "dmg": [{"on": "fisek", "k": "need", "need": "dazzled", "pct": 0.3}]},
	170: {"every": {"on": "mizrak", "sec": 2.0, "k": "arm"}, "ev": [{"w": "mizrak", "e": "thrust", "armed": true, "k": "line_end", "r": 65.0, "ap": 0.8}]},
	171: {"every": {"on": "kalkan", "sec": 3.0, "k": "arm"}, "ev": [{"w": "kalkan", "e": "bash", "armed": true, "k": "cone_blast", "r": 65.0, "ap": 0.7, "knock": 60.0, "sheet": "kb_ates"}]},
	172: {"ev": [{"w": "fisek", "e": "explode", "k": "shield", "ap": 0.02, "per_victim": true, "cap": 0.12, "show": true}, {"w": "yinyang", "e": "yin_shield", "k": "fireworks", "count": 4, "seek": 190.0, "r": 45.0, "ap": 0.45, "cd": 1.5}]},
	173: {"hit": [{"on": "pompali", "k": "blast", "chance": 0.15, "r": 40.0, "ap": 0.3, "sheet": "kb_ates", "hits": "any"}], "look": {"pompali": C_FIRE}},
	174: {"ev": [{"w": "makineli", "e": "reload", "on_state": true, "k": "shot", "to": "fisek", "pct": 1.0}, {"w": "fisek", "e": "fire", "k": "ammo", "to": "makineli", "count": 5}]},
	175: {"ev": [{"w": "topuz", "e": "pulse", "k": "bleed", "all": true}, {"w": "topuz", "e": "pulse", "k": "cross", "need_any": "bleeding", "count": 3, "r": 90.0, "ap": 0.4, "bleed": true}], "add": [{"w": "topuz", "key": "seis_chance", "need": "bleeding", "chance": 0.3}]},
	176: {"pair": {"k": "cross", "count": 5, "r": 90.0, "ap": 0.6, "bleed": true, "cd": 2.0, "per": true, "aoe": true}},
	177: {"every": {"on": "pence", "sec": 2.0, "k": "arm"}, "ev": [{"w": "pence", "e": "swing", "armed": true, "k": "crescent", "r": 160.0, "ap": 0.6, "width": 50.0}]},
	178: {"ev": [{"w": "mizrak", "e": "thrust", "k": "at_end", "cd": 1.0, "do": {"k": "cross", "count": 4, "r": 70.0, "ap": 0.5}}]},
	179: {"hurt": [{"w": "pence", "k": "touch", "do": {"k": "cross", "count": 3, "r": 80.0, "ap": 0.4, "bleed": true, "cd": 0.5}}], "ev": [{"w": "kalkan", "e": "bash", "k": "bleed", "all": true}]},
	180: {"hit": [{"on": "pence", "k": "mark", "dur": 0.6, "cd": 0.4, "per": true}], "death": [{"on": "pence", "k": "heal", "pct": 0.01, "max": 3, "win": 1.0}, {"on": "pence", "k": "shot", "to": "yinyang", "pct": 0.6, "max": 3, "win": 1.0}]},
	181: {"dmg": [{"on": "pompali", "k": "near", "within": 100.0, "pct": 0.35}], "hit": [{"on": "pompali", "k": "bleed", "chance": 0.3}], "ev": [{"w": "pence", "e": "swing", "min_victims": 3, "k": "salvo", "to": "pompali", "count": 1, "pct": 0.8, "cd": 1.5}]},
	182: {"pair": {"k": "ring", "to": "makineli", "count": 10, "pct": 0.6, "cd": 2.5, "per": false, "then": [{"k": "bleed"}]}},
	183: {"ev": [{"w": "topuz", "e": "pulse", "k": "blades", "at": "t", "sheet": "wind_wave", "count": 6, "r": 130.0, "ap": 0.4, "width": 22.0, "knock": 20.0, "cd": 0.8}]},
	184: {"add": [{"w": "topuz", "key": "seis_chance", "need": "dazzled", "chance": 1.0}], "tm": [{"w": "topuz", "kind": "pulse", "need": "dazzled", "pct": 0.5}], "ev": [{"w": "topuz", "e": "pulse", "k": "dazzle", "all": true, "chance": 0.35, "dur": 0.6}]},
	185: {"pair": {"k": "root", "dur": 1.0, "ap": 0.6, "cd": 3.0, "per": true, "aoe": true, "then": [{"k": "behind", "count": 4, "ap": 0.4, "len": 120.0, "w": 30.0, "col": "steel"}]}},
	186: {"ev": [{"w": "kalkan", "e": "bash", "k": "tag", "tag": "t186a", "dur": 2.0, "all": true}, {"w": "topuz", "e": "pulse", "k": "tag", "tag": "t186b", "dur": 2.0, "all": true}], "hit": [{"on": "topuz", "k": "stun_area", "need": "tag:t186a", "r": 60.0, "dur": 0.6, "ap": 0.4, "sheet": "kb_toz", "cd": 2.0}], "dmg": [{"on": "topuz", "k": "need", "need": "tag:t186a", "pct": 0.25}, {"on": "kalkan", "k": "need", "need": "tag:t186b", "pct": 0.25}]},
	187: {"every": {"on": "yinyang", "sec": 6.0, "k": "heal", "pct": 0.03, "nova": {"k": "nova", "at": "self", "r": 70.0, "ap": 0.5, "stun": 0.4, "sheet": "seismic_ring"}}},
	188: {"hit": [{"on": "pompali", "k": "push", "dist": 15.0, "hits": "any"}], "ev": [{"w": "topuz", "e": "pulse", "k": "ring", "to": "pompali", "count": 4, "pct": 0.4, "gap": 0.05, "cd": 1.5}], "stats": {"topuz": {"seis_targets": 1}}},
	189: {"hit": [{"on": "topuz", "k": "tag", "tag": "t189a", "dur": 2.0}, {"on": "makineli", "k": "tag", "tag": "t189b", "dur": 2.0}, {"on": "makineli", "k": "blast", "need": "tag:t189a", "every_n": 5, "r": 45.0, "ap": 0.45, "sheet": "kb_toz"}, {"on": "topuz", "k": "blast", "need": "tag:t189b", "r": 60.0, "ap": 0.6, "sheet": "kb_toz", "cd": 1.0}]},
	190: {"ev": [{"w": "uzunkilic", "e": "wave_hit", "k": "light", "count": 2, "r": 130.0, "ap": 0.35, "max": 5, "win": 1.0}, {"w": "uzunkilic", "e": "wave_hit", "k": "counter", "to": "gokkusagi", "trait": "dazzle", "sec": 1.0}], "stats": {"uzunkilic": {"wave_range": 40.0, "wave_width": 10.0}}},
	191: {"ev": [{"w": "mizrak", "e": "cirit", "k": "wave_sure", "to": "uzunkilic"}, {"w": "uzunkilic", "e": "wave_hit", "k": "tag", "tag": "t191", "dur": 3.0}, {"w": "mizrak", "e": "cirit_hit", "need": "tag:t191", "k": "cross", "count": 0, "ap": 0.5}], "tm": [{"w": "mizrak", "kind": "cirit", "need": "tag:t191", "pct": 0.4}]},
	192: {"ev": [{"w": "kalkan", "e": "bash", "k": "wave_sure", "to": "uzunkilic"}, {"w": "uzunkilic", "e": "wave", "k": "shield", "ap": 0.04, "show": true, "cd": 1.0}, {"w": "uzunkilic", "e": "wave", "k": "blades", "sheet": "wind_wave", "count": 3, "r": 150.0, "ap": 0.4, "width": 22.0, "knock": 30.0, "cd": 1.0}], "stats": {"uzunkilic": {"wave_push": 30.0}}},
	193: {"ev": [{"w": "uzunkilic", "e": "swing", "k": "shield", "ap": 0.01, "per_victim": true, "cap": 0.08, "show": true, "cd": 0.5}, {"w": "yinyang", "e": "yin_shield", "k": "ghost", "count": 2, "ap": 0.6}]},
	194: {"ev": [{"w": "uzunkilic", "e": "wave", "k": "salvo", "to": "pompali", "count": 1, "pct": 1.0, "cd": 1.0}], "stats": {"pompali": {"pellets": 2}}},
	195: {"ev": [{"w": "uzunkilic", "e": "wave", "k": "ammo", "to": "makineli", "full": true, "cd": 2.0}, {"w": "uzunkilic", "e": "wave", "k": "salvo", "to": "makineli", "count": 6, "pct": 0.5, "gap": 0.04, "cd": 1.0}]},
	196: {"every": {"on": "mizrak", "sec": 4.0, "k": "arm"}, "ev": [{"w": "mizrak", "e": "thrust", "armed": true, "k": "dazzle", "all": true, "dur": 1.2, "then": [{"k": "zap", "ap": 0.4}]}]},
	197: {"hurt": [{"w": "kalkan", "k": "reflect", "chance": 0.3}], "stats": {"gokkusagi": {"dz_need": -0.3}}, "ev": [{"w": "kalkan", "e": "bash", "k": "dazzle", "all": true, "dur": 1.0}]},
	198: {"ev": [{"w": "yinyang", "e": "yin_shield", "k": "yin_share", "pct": 0.5, "solo": 0.25}, {"w": "yinyang", "e": "yin_shield", "k": "nova", "at": "self", "r": 65.0, "dazzle": 1.0, "col": "light", "cd": 2.0}]},
	199: {"ev": [{"w": "pompali", "e": "volley", "near": 100.0, "k": "counter", "to": "gokkusagi", "trait": "dazzle", "sec": 1.0}], "hit": [{"on": "pompali", "k": "light", "chance": 0.25, "count": 1, "r": 110.0, "pct": 0.5, "hits": "any", "max": 8, "win": 1.0}, {"on": "pompali", "k": "dazzle", "chance": 0.1, "dur": 0.8, "hits": "any", "max": 3, "win": 1.0}], "look": {"pompali": C_LIGHT}},
	200: {"pierce": [{"w": "makineli", "chance": 1.0, "count": 2, "pct": 0.7}], "hit": [{"on": "makineli", "k": "light", "every_n": 8, "count": 4, "r": 170.0, "ap": 0.35}], "look": {"makineli": C_LIGHT}},
	201: {"ev": [{"w": "kalkan", "e": "bash", "k": "blades", "icon": "mizrak", "count": 3, "spread_deg": 36.0, "r": 190.0, "ap": 0.5, "cd": 1.2}, {"w": "mizrak", "e": "cirit_hit", "k": "stun", "dur": 0.6, "sheet": "crack_x"}]},
	202: {"ev": [{"w": "mizrak", "e": "thrust", "k": "shield", "ap": 0.015, "per_victim": true, "cap": 0.08, "show": true, "cd": 0.5}, {"w": "yinyang", "e": "yin_shield", "k": "drop", "icon": "mizrak", "count": 2, "seek": 220.0, "r": 45.0, "ap": 0.7, "cd": 1.2}]},
	203: {"ev": [{"w": "mizrak", "e": "thrust", "k": "salvo", "to": "pompali", "count": 1, "pct": 0.5, "cd": 1.5}, {"w": "pompali", "e": "volley", "near": 110.0, "k": "blades", "icon": "mizrak", "count": 1, "spread_deg": 0.0, "r": 180.0, "ap": 0.7, "cd": 1.5}]},
	204: {"ev": [{"w": "mizrak", "e": "cirit", "k": "haste", "to": "makineli", "pct": 0.5, "dur": 2.0}, {"w": "mizrak", "e": "cirit", "k": "salvo", "to": "makineli", "count": 8, "pct": 0.5, "gap": 0.04}, {"w": "makineli", "e": "reload", "on_state": true, "k": "blades", "icon": "mizrak", "count": 6, "r": 180.0, "ap": 0.6}]},
	205: {"every": {"on": "kalkan", "sec": 12.0, "k": "invuln", "dur": 1.5, "nova": {"k": "nova", "at": "self", "r": 70.0, "ap": 0.4, "knock": 70.0, "sheet": "kb_hava"}}},
	206: {"pair": {"k": "fling", "dist": 110.0, "ap": 0.7, "push": 35.0, "land_r": 50.0, "cd": 2.0, "per": true, "aoe": true}},
	207: {"hurt": [{"w": "kalkan", "k": "guard", "while": "reloading", "of": "makineli", "pct": 0.4}], "ev": [{"w": "makineli", "e": "reload", "on_state": true, "k": "nova", "at": "self", "r": 60.0, "ap": 0.2, "knock": 50.0, "sheet": "kb_hava"}], "stats": {"makineli": {"mag_add": 6}}},
	208: {"hit": [{"on": "pompali", "k": "shield", "of": 0.05, "bank": 1.0, "show": true, "hits": "any"}], "ev": [{"w": "yinyang", "e": "yin_shield", "k": "salvo", "to": "pompali", "count": 1, "pct": 0.8, "cd": 2.0}]},
	209: {"add": [{"w": "yinyang", "key": "speed", "while": "reloading", "of": "makineli", "v": 0.8}], "ev": [{"w": "yinyang", "e": "yin_shield", "k": "ammo", "to": "makineli", "count": 10}, {"w": "yinyang", "e": "yin_shield", "k": "ring", "to": "makineli", "count": 10, "pct": 0.5, "cd": 2.0}]},
	210: {"add": [{"w": "pompali", "key": "speed", "while": "reloading", "of": "makineli", "v": 0.4}, {"w": "makineli", "key": "speed", "while": "reloading", "of": "pompali", "v": 0.4}], "ev": [{"w": "pompali", "e": "reload", "on_state": true, "k": "salvo", "to": "makineli", "count": 6, "pct": 0.5, "gap": 0.04}, {"w": "makineli", "e": "reload", "on_state": true, "k": "salvo", "to": "pompali", "count": 1, "pct": 1.0}]},
}

static var _by_n: Dictionary = {}
static var _by_pair: Dictionary = {}


static func _index() -> void:
	if not _by_n.is_empty():
		return
	for r: Dictionary in ROWS:
		_by_n[int(r["n"])] = r
		_by_pair[pair_key(str(r["a"]), str(r["b"]))] = r


static func pair_key(a: String, b: String) -> String:
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]


static func row(n: int) -> Dictionary:
	_index()
	return _by_n.get(n, {})


static func row_for(a: String, b: String) -> Dictionary:
	_index()
	return _by_pair.get(pair_key(a, b), {})


static func spec(n: int) -> Dictionary:
	return FX.get(n, {})


static func is_live(n: int) -> bool:
	return FX.has(n)


static func own_keys(entries: Array) -> Array:
	var out: Array = []
	for e in entries:
		if out.size() >= MAX_SLOTS:
			break
		if e is Dictionary:
			var k: String = str((e as Dictionary).get("key", ""))
			if k != "" and not out.has(k):
				out.append(k)
	return out


static func active(keys: Array) -> Array:
	var out: Array = []
	for i in range(keys.size()):
		for j in range(i + 1, keys.size()):
			var r: Dictionary = row_for(str(keys[i]), str(keys[j]))
			if not r.is_empty() and is_live(int(r["n"])):
				out.append(int(r["n"]))
	out.sort()
	return out


static func rows_for(wk: String, keys: Array, levels: Dictionary = {}) -> Array:
	var out: Array = []
	if not keys.has(wk):
		return out
	for k in keys:
		if str(k) == wk:
			continue
		var r: Dictionary = row_for(wk, str(k))
		if r.is_empty() or not is_live(int(r["n"])):
			continue
		var n: int = int(r["n"])
		out.append({"n": n, "lvl": clampi(int(levels.get(n, levels.get(str(n), 1))), 1, MAX_LEVEL), "other": str(k)})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["n"]) < int(y["n"]))
	return out


static func signature(combos: Array) -> String:
	var parts: PackedStringArray = []
	for c in combos:
		parts.append("%d:%d" % [int(c["n"]), int(c["lvl"])])
	return ",".join(parts)


static func level_mult(lvl: int) -> float:
	return 1.0 + 0.5 * float(clampi(lvl, 1, MAX_LEVEL) - 1)


static func param(n: int, p: Dictionary, key: String, lvl: int, d: float = 0.0) -> float:
	var v: float = float(p.get(key, d))
	if SCALED.has(key):
		return v * level_mult(lvl)
	if lvl >= MAX_LEVEL:
		var l3: String = str(spec(n).get("lvl3", ""))
		if key == "count" and l3 == "count":
			return v + 1.0
		if key == "chance" and l3 == "chance":
			return minf(1.0, v * 1.5)
	return v


static func stat_delta(n: int, key: String, v: float, lvl: int) -> float:
	var l3: String = str(spec(n).get("lvl3", ""))
	if COUNT_STATS.has(key):
		return v + (1.0 if lvl >= MAX_LEVEL and l3 == "count" else 0.0)
	if CHANCE_STATS.has(key):
		return v * (1.5 if lvl >= MAX_LEVEL and l3 == "chance" else 1.0)
	return v * level_mult(lvl)


static func stat_adds(wk: String, combos: Array) -> Dictionary:
	var out: Dictionary = {}
	for c in combos:
		var n: int = int(c["n"])
		var add: Dictionary = (spec(n).get("stats", {}) as Dictionary).get(wk, {})
		for k in add:
			out[k] = float(out.get(k, 0.0)) + stat_delta(n, str(k), float(add[k]), int(c["lvl"]))
	return out


static func stat_limit(trait_id: String, key: String) -> float:
	for sd: Dictionary in WeaponTraits.stat_pool(trait_id):
		var add: Dictionary = sd["add"]
		if add.has(key):
			return CAP_MULT * float(sd["cap"]) * absf(float(add[key]))
	return -1.0


static func base_value(trait_id: String, key: String) -> float:
	var def: Dictionary = WeaponTraits.DEFS.get(trait_id, {})
	var base_set: Dictionary = (def.get("base", {}) as Dictionary).get("set", {})
	return float(base_set.get(key, WeaponTraits.STAT_DEFAULTS.get(key, 0.0)))


static func apply_stats(stats: Dictionary, wk: String, combos: Array) -> void:
	if combos.is_empty() or stats.is_empty():
		return
	var trait_id: String = str(stats.get("id", ""))
	var adds: Dictionary = stat_adds(wk, combos)
	for k in adds:
		var key: String = str(k)
		var d: float = float(adds[k])
		var cur: float = float(stats.get(key, WeaponTraits.STAT_DEFAULTS.get(key, 0.0)))
		var limit: float = stat_limit(trait_id, key)
		if limit >= 0.0:
			var room: float = maxf(0.0, limit - absf(cur - base_value(trait_id, key)))
			d = clampf(d, -room, room)
		stats[key] = int(round(cur + d)) if COUNT_STATS.has(key) else cur + d
