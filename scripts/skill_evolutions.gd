extends RefCounted

## ==============================================================================
## YETENEK EVRİMLERİ (kullanıcı isteği 2026-09-28)
## ==============================================================================
## (2026-09-30: Assasin Çocuk da eklendi - 9 karakter. 2026-10-04: Shaman da - 10 karakter; aynı gün Büyücü Kız - 11 karakter.)
## "her 5 levelde bir her karaktere oynadığı karaktere göre 3 kart sunulacak ... kartlar rasgele olacak ... Bir skillin 4
## geliştirmesini de aldığında final geliştirme kartların arasına karışıp şans eseri denk gelebilecek. Temel skillerin 5
## ultinin 3 geliştirmesi bulunur". Soru-cevapla netleşenler:
##  - Evrim kartları 5/10/15... seviyelerde NORMAL level kartlarının YERİNE gelir (o seviyede stat kartı çıkmaz). Havuzda
##    evrim kalmadıysa (ya da karakterin evrimi henüz yazılmadıysa) o seviyede normal kartlar gösterilir.
##  - Sadece AÇIK yeteneklerin evrimleri çıkar (R 10. seviyede açılır - bkz. Characters.skill_unlock_level).
##  - Geliştirmelerin sırası yok (1-4 rastgele); FİNAL ancak o yeteneğin diğer TÜM geliştirmeleri alınınca havuza girer.
##    Elara R / Matthew R'de "final" yazmıyordu - kullanıcı: 3. geliştirme final sayılsın.
##  - Evrim ekranında karıştırma (reroll) YOK.
##
## TEK KAYNAK: kart metinleri, ad/kimlikler ve havuz kuralı burada. Etkiler player.gd'de has_evo("<id>") ile okunur (ağdaki
## kopya için remote_player.gd has_evo - main.gd extra["evo"] listesinden), yani bir evrimin sayısını değiştiren hem buradaki
## metni hem player.gd'deki "EVO_*" sabitini güncellemeli (ikisi yan yana, aynı adla aranabilir).
## Yeni bir karakterin evrimlerini eklemek: DEFS'e roster id'siyle "skill"/"skill2"/"skill3" listeleri (son eleman
## "final": true) + player.gd'de etkiler. Liste boşsa o karakter evrim kartı görmez.

const LEVEL_INTERVAL := 5
## level_up_screen.gd evrim kartının upgrade_chosen kimliği: "evo:<evrim id>" (main.gd _on_upgrade_chosen ayırır).
const CHOICE_PREFIX := "evo:"
const OFFER_COUNT := 3
const SLOTS := ["skill", "skill2", "skill3"]
const SLOT_KEYS := {"skill": "Q", "skill2": "E", "skill3": "R"}

## roster id -> yuva -> [ {id, name, desc, final?} ... ] (final her zaman listenin sonunda)
## DASH YETENEKLERİ E'DE (2026-11-12, kullanıcı kararı, KALICI): Talon E = Hamle Vuruşu, Elara E = Sıvışma, Assasin E = Şahin Hamlesi.
## Bu üç karakterde "E yeteneğini güçlendir" = DASH yeteneğini güçlendir. Kimlikler yuvayla eşleşir (talon_e* / elara_e* / assasin_e* = dash).
const DEFS := {
	## ---------------------------------------------------------------- Cadı (2026-10-13; sayılar scripts/cadi_math.gd EVO_*)
	15: {
		"skill": [
			{"id": "cadi_q1", "name": "Yapışkan Duman", "desc": "Dumana değen yaratıklar %30 yavaşlar."},
			{"id": "cadi_q2", "name": "Kalıcı Duman", "desc": "Duman yerde 3 saniye daha uzun kalır."},
			{"id": "cadi_q3", "name": "Tutumlu Karışım", "desc": "Zehirli Duman saniyede %50 daha az mana kalkanı harcar."},
			{"id": "cadi_q4", "name": "Yoğun Duman", "desc": "Dumanın boyutu %30 artar."},
			{"id": "cadi_qf", "name": "Kan Buharı", "desc": "Duman %3 can emme kazanır (alan hasarı olduğu için etkisi %33'tür).", "final": true},
		],
		"skill2": [
			{"id": "cadi_e1", "name": "Yüksek Uçuş", "desc": "Süpürge engellerin üstünden uçabilir."},
			{"id": "cadi_e2", "name": "Kıvrak Süpürge", "desc": "Süpürgedeyken %25 sıvışma kazanırsın (binen arkadaşların da)."},
			{"id": "cadi_e3", "name": "Rüzgâr Süpürgesi", "desc": "Süpürgenin hız bonusu %50'ye yükselir."},
			{"id": "cadi_e4", "name": "Süpüren Darbe", "desc": "Süpürgedeyken silahlarının saldırıları yaratıkları kısa bir mesafe geri iter (binen arkadaşlara verilmez)."},
			{"id": "cadi_ef", "name": "Pike", "desc": "Süpürgedeyken değdiğin yaratıklara saldırı gücünün %100'ü kadar hasar verir ve onları 2 saniye yere sabitlersin.", "final": true},
		],
		"skill3": [
			{"id": "cadi_r1", "name": "Uzun Etki", "desc": "İksir alanlarının yerde kalma süresi 1,5 saniye artar."},
			{"id": "cadi_r2", "name": "Hızlı Demleme", "desc": "İksir yükleri %25 daha hızlı dolar."},
			{"id": "cadi_rf", "name": "Geniş Karışım", "desc": "İksirlerin etki alanı %40 artar.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Suriyeli Hadime
	14: {
		"skill": [
			{"id": "hadime_q1", "name": "Patlayan Lanet", "desc": "Lanet isabet ettiğinde patlar ve çevresindeki yaratıklara verdiği hasarın %70'i kadar hasar verir."},
			{"id": "hadime_q2", "name": "Hafif Süzülüş", "desc": "Lanet Kitabı artık seni yavaşlatmaz; açıkken %10 hareket hızı kazanırsın."},
			{"id": "hadime_q3", "name": "Tutumlu Okuma", "desc": "Lanet Kitabı saniyede %50 daha az mana kalkanı harcar."},
			{"id": "hadime_q4", "name": "Hızlı Okuma", "desc": "Saldırı hızına bağlı olarak lanetleri daha hızlı yaratıp gönderirsin."},
			{"id": "hadime_qf", "name": "Çifte Lanet", "desc": "Her seferinde gönderdiğin lanet sayısı 2 katına çıkar (3 yerine 6).", "final": true},
		],
		"skill2": [
			{"id": "hadime_e1", "name": "Genişleyen Çukur", "desc": "Çukurun boyutu %50 artar."},
			{"id": "hadime_e2", "name": "Gezgin Çukur", "desc": "Çukur kalabalık yaratıklara doğru ilerler ve içine çektiklerini kendisiyle sürükler."},
			{"id": "hadime_e3", "name": "Kalkan Emici", "desc": "Çukur verdiği hasarın %20'si kadar mana kalkanını yeniler."},
			{"id": "hadime_e4", "name": "Hızlı Çöküş", "desc": "Çukurun bekleme süresi %30 azalır."},
			{"id": "hadime_ef", "name": "Yer Yarılması", "desc": "Çukur ömrünün sonunda patlar ve içindeki yaratıklara saldırı gücünün %150'si kadar hasar verir.", "final": true},
		],
		"skill3": [
			{"id": "hadime_r1", "name": "Uzun Kabus", "desc": "Karabasan formunun süresi 5 saniye artar."},
			{"id": "hadime_r2", "name": "Tekrarlayan Kabus", "desc": "Karabasan formunun bekleme süresi %25 azalır."},
			{"id": "hadime_rf", "name": "Bedelsiz Kabus", "desc": "Karabasan formu aktifken yeteneklerin mana kalkanı harcamaz.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Vampir Çocuk
	13: {
		"skill": [
			{"id": "vampir_q1", "name": "Doymak Bilmez", "desc": "Kan Emme 4 yerine 6 yaratığın kanını emer."},
			{"id": "vampir_q2", "name": "Açlık", "desc": "Kan Emme'nin bekleme süresi %50 azalır."},
			{"id": "vampir_q3", "name": "Kanla Beslenme", "desc": "Kan Emme ile verdiğin hasarın %3'ü kadar can yenilersin."},
			{"id": "vampir_q4", "name": "Kan Kalkanı", "desc": "Kan Emme ile verdiğin hasarın %6'sı kadar mana kalkanı yenilersin."},
			{"id": "vampir_qf", "name": "Kan Ziyafeti", "desc": "Kan Emme 6 yerine 7 yaratığın kanını emer.", "final": true},
		],
		"skill2": [
			{"id": "vampir_e1", "name": "Gölge Kanatlar", "desc": "Yarasa formundayken aldığın hasar %70 azalır."},
			{"id": "vampir_e2", "name": "Gece Uçuşu", "desc": "Yarasa formunun hareket hızı bonusu %60'a çıkar ve duvarların üstünden uçabilirsin."},
			{"id": "vampir_e3", "name": "Çabuk Dönüşüm", "desc": "Yarasa formunun bekleme süresi %25 azalır."},
			{"id": "vampir_e4", "name": "Kanat Darbesi", "desc": "Yarasa formundayken çarptığın yaratıkları yolundan savurursun."},
			{"id": "vampir_ef", "name": "Silahlı Yarasa", "desc": "Yarasa formundayken silahlarını kullanabilirsin.", "final": true},
		],
		"skill3": [
			{"id": "vampir_r1", "name": "Büyüyen Sürü", "desc": "Yarasa sayısı 2 artar."},
			{"id": "vampir_r2", "name": "Hızlı Kanatlar", "desc": "Yarasaların uçuş hızı %40 artar."},
			{"id": "vampir_rf", "name": "Kan Patlaması", "desc": "Yarasalar vurdukları yaratığın çevresinde kan patlatır; her patlama saldırı gücünün %10'u kadar hasar verir.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Melek (dostlarına verdiği güçlendirmeler kendisinde de geçerli)
	10: {
		"skill": [
			{"id": "melek_q1", "name": "İtici Işık", "desc": "Can bağı sürerken bağlı dostunun ve senin saldırıların yaratıkları kısa bir mesafe geri iter."},
			{"id": "melek_q2", "name": "Çabuk Dua", "desc": "Can Basma'nın bekleme süresi %25 azalır."},
			{"id": "melek_q3", "name": "Kopmaz Bağ", "desc": "Can verme menzili %50 artar ve kurulan iyileştirme bağı bir daha kopmaz."},
			{"id": "melek_q4", "name": "Bereket", "desc": "Can Basma'nın iyileştirmesi %20 artar."},
			{"id": "melek_qf", "name": "İkiz Şifa", "desc": "Aynı anda 2 dosta can verirsin (ikinci dost bu yeteneğin sağladığının %50'si kadar iyileşir).", "final": true},
		],
		"skill2": [
			{"id": "melek_e1", "name": "Kutsal Zırh", "desc": "Kalkan bağı sürerken bağlı dostun ve sen %10 mana kalkanı soğurma kazanırsınız, aldığınız hasar %15 azalır."},
			{"id": "melek_e2", "name": "Çabuk Kalkan", "desc": "Kalkan Yenileme'nin bekleme süresi %25 azalır."},
			{"id": "melek_e3", "name": "Güçlü Kalkan", "desc": "Kalkan Yenileme'nin verdiği mana kalkanı %25 artar."},
			{"id": "melek_e4", "name": "Sarsılmaz Bağ", "desc": "Kalkan verme menzili %50 artar ve kurulan kalkan bağı bir daha kopmaz."},
			{"id": "melek_ef", "name": "Kanatlı Adımlar", "desc": "Kalkan bağı sürerken bağlı dostun ve sen %25 hareket hızı kazanırsınız.", "final": true},
		],
		"skill3": [
			## 2026-10-11 R rework'üyle yenilendi (kimlikler aynı kaldı - kayıt/geri katılım listeleri bozulmasın).
			{"id": "melek_r1", "name": "Bedelsiz Işık", "desc": "Kutsal Korku mana kalkanı harcamaz ve bekleme süresi %15 azalır."},
			{"id": "melek_r2", "name": "Kutsal Lütuf", "desc": "%15 İyileştirme ve Kalkan Gücü kazanırsın."},
			{"id": "melek_rf", "name": "Yeniden Doğuş", "desc": "Kutsal Korku'yu kullandığında diğer yeteneklerinin (Can Basma ve Kalkan Yenileme) bekleme süresi anında sıfırlanır.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Oakley (2026-10-21, madde 348)
	## Q = Arı Sürüsü (33), E = Sarmaşıklar (10, roster 2'ye özel), R = Hayat Ağacı (39). Etkiler player.gd EVO_OAKLEY_* sabitleri +
	## fx_oakley_bee_guard.gd / oakley_vine.gd / oakley_tree.gd / enemy.gd (Salgın Zehir). "oakley_*" kimlikleri Melek'inkilerle ("melek_*") karışmaz.
	2: {
		"skill": [
			{"id": "oakley_q1", "name": "Çabuk Kovan", "desc": "Arı Sürüsü'nün bekleme süresi %25 azalır."},
			{"id": "oakley_q2", "name": "Öfkeli Sürü", "desc": "Arılar aynı yaratığı 1 saniye yerine 0,7 saniyede bir etkiler; zehir yükleri ve geri itmeler sıklaşır."},
			{"id": "oakley_q3", "name": "Geniş Halka", "desc": "Arı halkasının yarıçapı %30 büyür ve sürü 3 saniye daha uzun kalır."},
			{"id": "oakley_q4", "name": "Çiçek Tozu", "desc": "Arı zehri taşıyan bir yaratık ölürse %10 ihtimalle yerine bir çiçek düşer (her sürü için en fazla 3 çiçek)."},
			{"id": "oakley_qf", "name": "Salgın Zehir", "desc": "Arı zehri taşıyan bir yaratık ölünce taşıdığı tüm zehir yükleri 150 birim çevresindeki en yakın 6 yaratığa geçer.", "final": true},
		],
		"skill2": [
			{"id": "oakley_e1", "name": "Çabuk Filiz", "desc": "Sarmaşıklar'ın bekleme süresi %25 azalır."},
			{"id": "oakley_e2", "name": "Dikenli Sarmaşık", "desc": "Sarmaşıkların isabet hasarı saldırı gücünün %40'ından %60'ına çıkar."},
			{"id": "oakley_e3", "name": "Çok Filiz", "desc": "Sarmaşık sayısı 3'ten 5'e çıkar."},
			{"id": "oakley_e4", "name": "Sıkı Dolanma", "desc": "Sarmaşıkların yere sabitleme süresi 4 saniyeden 6 saniyeye çıkar; bosslardaki yavaşlatma %30'dan %50'ye çıkar."},
			{"id": "oakley_ef", "name": "Kök Hapishanesi", "desc": "Sarmaşıklarla sabitlenen (bosslarda yavaşlatılan) yaratıklar bu süre boyunca tüm kaynaklardan %25 fazla hasar alır.", "final": true},
		],
		"skill3": [
			{"id": "oakley_r1", "name": "Kadim Gövde", "desc": "Hayat Ağacı 20 yerine 24 saniye ayakta kalır ve gölge alanı %25 büyür."},
			{"id": "oakley_r2", "name": "Bereketli Meyve", "desc": "Ağacın verdiği can ve mana kalkanı %40 artar; ağaç solarken 3 yerine 6 çiçek bırakır."},
			{"id": "oakley_rf", "name": "Kadim Diriliş", "desc": "Ağacın gölgesinde yere düşen bir dost anında %50 canla ayağa kalkar (her ağaçta bir kez).", "final": true},
		],
	},
	## ---------------------------------------------------------------- Talon
	1: {
		"skill": [
			{"id": "talon_q1", "name": "Ateş Seli", "desc": "Silah Salvosu'nun saldırı hızı bonusu %400'den %500'e çıkar."},
			{"id": "talon_q2", "name": "Uzun Girdap", "desc": "Silahların dönüş hızı %20 artar ve salvo 2 saniye daha uzun sürer."},
			{"id": "talon_q3", "name": "Keskin Çember", "desc": "Dönen silahlar çarptıkları yaratıklara isabet başına saldırı gücünün %50'si kadar hasar verir."},
			{"id": "talon_q4", "name": "Koşan Salvo", "desc": "Salvo sürerken hareket hızın %20 artar."},
			{"id": "talon_qf", "name": "Kalkan Çemberi", "desc": "Salvo sürerken silahların çizdiği çember sana gelen tüm yaratık atışlarını ve yetenek mermilerini yok eder.", "final": true},
		],
		"skill2": [
			{"id": "talon_e1", "name": "Kalkan Hamlesi", "desc": "Hamleyle hasar verdiğin her yaratık için eksik mana kalkanının %5'i yenilenir."},
			{"id": "talon_e2", "name": "Çevik Hamle", "desc": "Hamle Vuruşu'nun bekleme süresi %30 azalır."},
			{"id": "talon_e3", "name": "Sert Duruş", "desc": "Hamleden sonra 3 saniye boyunca %15 mana kalkanı soğurma kazanırsın."},
			{"id": "talon_e4", "name": "Sarsıcı Hamle", "desc": "Hamle isabet ettiği yaratıkları 2 saniye sersemletir ve vuruş alanı %30 artar."},
			{"id": "talon_ef", "name": "Hayalet Hamle", "desc": "Hamle sırasında %100 sıvışma kazanırsın (sıvışma sınırını aşar).", "final": true},
		],
		"skill3": [
			{"id": "talon_r1", "name": "Yansıyan Hız", "desc": "Ayna Formu'nu kullandığında Silah Salvosu'nun (Q) bekleme süresi sıfırlanır."},
			{"id": "talon_r2", "name": "Uzun Yansıma", "desc": "Ayna Formu 4 saniye daha uzun sürer."},
			{"id": "talon_rf", "name": "Kan Aynası", "desc": "Ayna Formu'nun kopyaladığı silahlar %20 can çalma kazanır.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Elara
	8: {
		"skill": [
			{"id": "elara_q1", "name": "Delici Oklar", "desc": "Yetenek aktifken saldırıların fazladan %15 gerçek hasar verir (kalkanı yok sayar)."},
			{"id": "elara_q2", "name": "Kan Oku", "desc": "Yetenek aktifken %15 can çalma kazanırsın."},
			{"id": "elara_q3", "name": "Ağır Atış", "desc": "Yetenek aktifken saldırıların yaratıkları kısa bir mesafe geri iter."},
			{"id": "elara_q4", "name": "Uzun Odak", "desc": "Yeteneğin etki süresi 2 saniye uzar."},
			{"id": "elara_qf", "name": "Tam Odak", "desc": "Saldırı hızı bonusu TOPLAM saldırı hızına uygulanır.", "final": true},
		],
		"skill2": [
			{"id": "elara_e1", "name": "Rüzgar Adımı", "desc": "Sıvışma aktifken %50 sıvışma kazanırsın (sıvışma sınırını aşabilir)."},
			{"id": "elara_e2", "name": "Rüzgar Koşusu", "desc": "Sıvışma'nın hareket hızı bonusu %60'a çıkar."},
			{"id": "elara_e3", "name": "Akışta Kal", "desc": "Bir yaratığa hasar verdiğinde (saniyede en çok 4 kez) Sıvışma'nın kalan bekleme süresi %2 azalır."},
			{"id": "elara_e4", "name": "Atılım", "desc": "Sıvışma'yı kullandığında kısa bir mesafe ileri atılırsın."},
			{"id": "elara_ef", "name": "Kaybolan Gölge", "desc": "Sıvışma'yı her kullandığında 1,5 saniyeliğine görünmez olursun.", "final": true},
		],
		"skill3": [
			{"id": "elara_r1", "name": "Çabuk Tetik", "desc": "Çift Tetik'in bekleme süresi %20 azalır."},
			{"id": "elara_r2", "name": "Güçlü Tetik", "desc": "Çift Tetik aktifken %20 saldırı gücü kazanırsın."},
			{"id": "elara_rf", "name": "Kalkan Tetiği", "desc": "Çift Tetik mana kalkanı harcamaz ve kullandığında mana kalkanın anında tamamen dolar.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Korsan
	9: {
		"skill": [
			{"id": "korsan_q1", "name": "Büyük Barut", "desc": "Bombaların patlama alanı %30 artar."},
			{"id": "korsan_q2", "name": "Sersemleten Patlama", "desc": "Bombalar patladığında yaratıklar 1 saniye sersemler."},
			{"id": "korsan_q3", "name": "Ganimet", "desc": "Bombalarınla öldürdüğün her yaratık için 1 altın kazanırsın."},
			{"id": "korsan_q4", "name": "Patlama Rüzgarı", "desc": "Bombaların patladığında 2 saniyeliğine %30 hareket hızı kazanırsın."},
			{"id": "korsan_qf", "name": "Cehennem Ateşi", "desc": "Patlayan bombalar yere 4 saniyelik ateş alanı bırakır; alana giren yaratıklar yanarak saniyede saldırı gücünün %20'si kadar hasar alır.", "final": true},
		],
		"skill2": [
			{"id": "korsan_e1", "name": "Dolu Cephanelik", "desc": "Bomba yük sayısı 5'e yükselir."},
			{"id": "korsan_e2", "name": "Hızlı Dolum", "desc": "Bomba yüklerinin yenilenme hızı %25 artar."},
			{"id": "korsan_e3", "name": "Kuvvetli Barut", "desc": "Bomba hasarı artar (saldırı gücü oranı +%20)."},
			{"id": "korsan_e4", "name": "Barut Deposu", "desc": "Yerde aynı anda en fazla 6 bomba olabilir sınırı kalkar."},
			{"id": "korsan_ef", "name": "Mayın Saçan", "desc": "Patlayan bombalar etrafa küçük mayınlar saçar; mayına basan yaratık saldırı gücünün %30'u kadar hasar alır ve %30 yavaşlar.", "final": true},
		],
		"skill3": [
			{"id": "korsan_r1", "name": "Geniş Bombardıman", "desc": "Bombardıman alanı %50 genişler."},
			{"id": "korsan_r2", "name": "Ağır Ateş", "desc": "Bombardıman alanındaki yaratıklar %50 yavaşlar."},
			{"id": "korsan_rf", "name": "Seyyar Bombardıman", "desc": "Bombardıman alanı seninle birlikte hareket eder.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Şovalye Adam
	7: {
		"skill": [
			{"id": "sovalye_q1", "name": "Meydan Okuma", "desc": "Kullandığında çevrendeki yaratıkları kışkırtıp sana saldırtırsın; kışkırtılan yaratıklar %10 fazla hasar alır."},
			{"id": "sovalye_q2", "name": "Demir İrade", "desc": "Yetenek aktifken %20 mana kalkanı soğurma kazanırsın (mana kalkanı soğurma sınırını aşabilir)."},
			{"id": "sovalye_q3", "name": "Güçlü Yenilenme", "desc": "Yeteneğin yenilediği mana kalkanı %25 artar."},
			{"id": "sovalye_q4", "name": "Uzun Nöbet", "desc": "Yeteneğin etki süresi 2 saniye artar."},
			{"id": "sovalye_qf", "name": "Anında Kalkan", "desc": "Kullandığında anında maksimum mana kalkanının %15'i kadar mana kalkanı yenilersin.", "final": true},
		],
		"skill2": [
			{"id": "sovalye_e1", "name": "Çabuk Bariyer", "desc": "Koruma Bariyeri'nin bekleme süresi %25 azalır."},
			{"id": "sovalye_e2", "name": "Büyük Fedakarlık", "desc": "Dostların aldığı hasarı emme oranı %50'ye çıkar."},
			{"id": "sovalye_e3", "name": "Öfkeli Siper", "desc": "Yetenek aktifken verdiğin tüm hasar %20 artar (silahlar ve yetenekler)."},
			{"id": "sovalye_e4", "name": "Koruyucu Adım", "desc": "Yetenek aktifken hareket hızın %20 artar."},
			{"id": "sovalye_ef", "name": "İntikam Patlaması", "desc": "Yetenek aktifken aldığın tüm hasar birikir; yetenek bitince patlayarak çevrendeki yaratıklara verilir.", "final": true},
		],
		"skill3": [
			{"id": "sovalye_r1", "name": "Sarsıcı Patlama", "desc": "Kalkan patladığında yaratıkları çok uzağa iter."},
			{"id": "sovalye_r2", "name": "Yansıtan Kubbe", "desc": "Yetenek aktifken mana kalkanına vuran yaratıklar, Aldric'in azami mana kalkanının %10'u kadar hasar alır."},
			{"id": "sovalye_rf", "name": "Yürüyen Kale", "desc": "Yetenek aktifken hareket hızının %30'uyla mana kalkanıyla birlikte yürüyebilirsin.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Matthew
	3: {
		"skill": [
			## 2026-10-12 REWORK (madde 98): köpek gitti, kit şimşek oldu. Q ve R geliştirmelerinin ETKİLERİ (ve id'leri) aynı, yalnız
			## adlar/açıklamalar şimşeğe uyarlandı; E geliştirmeleri kullanıcının yeni listesi (Elektrik Topu).
			{"id": "matthew_q1", "name": "Savuran Şimşek", "desc": "Vurduğun yaratıkları senden uzağa iter."},
			{"id": "matthew_q2", "name": "Bedava Akım", "desc": "Şimşek Hücumu mana kalkanı harcamaz."},
			{"id": "matthew_q3", "name": "Yüksek Gerilim", "desc": "Şimşek Hücumu'nun hasarı %30 artar."},
			{"id": "matthew_q4", "name": "Hızlı Şarj", "desc": "Şimşek Hücumu'nun bekleme süresi %30 azalır."},
			{"id": "matthew_qf", "name": "Fırtına Zinciri", "desc": "Şimşek Hücumu'nun hedef sayısı 6'dan 10'a çıkar.", "final": true},
		],
		"skill2": [
			{"id": "matthew_e1", "name": "Hız Akımı", "desc": "Elektrik Topu'nun hasarı her 10 hareket hızı başına %1 artar."},
			{"id": "matthew_e2", "name": "Uzun Deşarj", "desc": "Elektrik Topu'nun etki süresi 1,5 saniye uzar."},
			{"id": "matthew_e3", "name": "Geri Besleme", "desc": "Elektrik Topu'yla verdiğin hasarın %5'i kadar iyileşirsin."},
			{"id": "matthew_e4", "name": "Aşırı Yük", "desc": "Elektrik Topu'nun çarpma hızı en fazla %40 toplam hareket hızına çıkar."},
			{"id": "matthew_ef", "name": "Dev Küre", "desc": "Elektrik topunun büyüklüğü %50 artar.", "final": true},
		],
		"skill3": [
			## Madde 787: R artık kalkan değil (Plazma Yükü) - r1 kapasite evrimi şarj hızına döndü.
			{"id": "matthew_r1", "name": "Yüksek Gerilim", "desc": "Plazma Yükü'nün şarjı %50 daha hızlı birikir."},
			{"id": "matthew_r2", "name": "Çabuk Dolum", "desc": "Plazma Yükü'nün bekleme süresi %25 azalır."},
			{"id": "matthew_rf", "name": "Statik Yük", "desc": "Plazma Yükü aktifken saldırıların yaratıkları %30 yavaşlatır.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Assasin Çocuk (kullanıcı isteği 2026-09-30)
	## Temel kesintiler "çünkü geliştirmelere eklenecek": Gölge Adımı artık saldırı gücü vermez (Q2'de), Şahin Hamlesi 3 yerine
	## 2 yük (E1'de), Gölge Hücumu'nun tempusu saldırı hızıyla artmaz (R1'de). Yuva geçmişi: 2026-09-30'da Q ile E yer değiştirdi,
	## 2026-11-12'de DASH YETENEKLERİ E'YE taşındı (kullanıcı kararı, KALICI) - evrimler yetenekleriyle birlikte taşındı, kimlikler HER ZAMAN
	## yeni yuvaya göre: assasin_e* = Şahin Hamlesi (E, dash), assasin_q* = Gölge Adımı (Q).
	5: {
		"skill": [
			{"id": "assasin_q1", "name": "Uzun Gölge", "desc": "Görünmezliğin süresi 6 saniye uzar."},
			{"id": "assasin_q2", "name": "Pusu", "desc": "Gölge Adımı aktifken %25 saldırı gücü kazanırsın."},
			{"id": "assasin_q3", "name": "Kesintisiz Uzmanlık", "desc": "Görünmez olduğun sürece Bıçak Uzmanlığı açık kalır (+%30 kritik şansı, +%15 hareket hızı, birimlerin içinden geçme)."}, ## madde 775: eski "Gölge Nefesi" (kalkan beklemesi sıfırlama) yerine,
			{"id": "assasin_q4", "name": "Sessiz Adımlar", "desc": "Görünmezken %20 hareket hızı kazanırsın."},
			{"id": "assasin_qf", "name": "Gölge Kopyası", "desc": "Görünmezliği aktifleştirdiğinde bulunduğun yere bir gölge kopyanı bırakırsın; görünmezlik sürerken Q'ya tekrar basmak seni kopyana geri ışınlar.", "final": true},
		],
		"skill2": [
			{"id": "assasin_e1", "name": "Üçüncü Hamle", "desc": "Şahin Hamlesi fazladan 1 yüke sahip olur (2 yerine 3 yük)."},
			{"id": "assasin_e2", "name": "Av Zinciri", "desc": "Bu yetenekle öldürdüğün her yaratık, dolmakta olan yükün bekleme süresini 0,2 saniye azaltır."},
			{"id": "assasin_e3", "name": "Keskin Pençe", "desc": "Şahin Hamlesi'nin hasar oranı %30 artar."},
			{"id": "assasin_e4", "name": "Rüzgar Gibi", "desc": "Hamle attığında 0,75 saniye boyunca %100 sıvışma kazanırsın (sıvışma sınırını aşar)."},
			{"id": "assasin_ef", "name": "Kunai Yağmuru", "desc": "Hamle attığında çevrene 6 kunai fırlatırsın; her kunai isabet ettiği yaratıkları delip geçerek saldırı gücünün %50'si kadar hasar verir.", "final": true},
		],
		"skill3": [
			{"id": "assasin_r1", "name": "Hızlanan Hücum", "desc": "Gölge Hücumu'nun saldırı sıklığı saldırı hızına bağlı olarak artar."},
			{"id": "assasin_r2", "name": "Çabuk Gölge", "desc": "Gölge Hücumu'nun bekleme süresi %25 azalır."},
			{"id": "assasin_rf", "name": "Gölge İzi", "desc": "Gölge Hücumu sırasında arkanda 1 saniye süren bir gölge izi bırakırsın; ize temas eden yaratıklar saldırı gücünün %80'i kadar hasar alır.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Shaman (kullanıcı isteği 2026-10-04)
	## Q = Saldırı Totemi (27), E = Kalkan Totemi (26), R = Elemental Golem (49). Kullanıcının metninde E3 "Yavaşlatma oranı %70
	## seviyesine yükselir" yazıyordu ama Kalkan Totemi'nin yavaşlatması yok (2026-09-29'da tüm totemlerden kaldırıldı) - bu
	## yüzden E3 alandaki yaratıklara %70 yavaşlatmayı İLK KEZ getirir (temel yavaşlatma yok).
	12: {
		"skill": [
			{"id": "shaman_q1", "name": "Üçüncü Totem", "desc": "Saldırı Totemi'nin yük sayısı 3'e çıkar."},
			{"id": "shaman_q2", "name": "Alev Dokunuşu", "desc": "Totemin saldırıları senin pasifinden yararlanır: her saldırı hedefi yakar (3 saniye boyunca saniyede saldırı gücünün %10'u)."},
			{"id": "shaman_q3", "name": "Çabuk Totem", "desc": "Saldırı Totemi'nin bekleme süresi %20 azalır."},
			{"id": "shaman_q4", "name": "Ruh Emici", "desc": "Totemin saldırıları %5 can çalma kazanır ve can çalma statlarından da faydalanır; çalınan can sana yenilenir."},
			{"id": "shaman_qf", "name": "Patlayan Alev", "desc": "Totemin saldırıları isabet ettiği hedefte patlar ve etrafındaki yaratıklara hasarın %50'si kadar hasar verir.", "final": true},
		],
		"skill2": [
			{"id": "shaman_e1", "name": "Geniş Alan", "desc": "Kalkan Totemi'nin alanı %30 büyür."},
			{"id": "shaman_e2", "name": "Savaş Ritmi", "desc": "Alanın içindeki oyuncular %15 saldırı hızı kazanır."},
			{"id": "shaman_e3", "name": "Yapışkan Zemin", "desc": "Alandaki yaratıklar %70 yavaşlar."},
			{"id": "shaman_e4", "name": "Güçlü Kalkan", "desc": "Totemin verdiği mana kalkanı %50 artar."},
			{"id": "shaman_ef", "name": "İtici Dalga", "desc": "Alan her hasar verdiğinde yaratıkları totemin merkezinden bir miktar dışarı iter.", "final": true},
		],
		"skill3": [
			{"id": "shaman_r1", "name": "Taş Deri", "desc": "Golem formundayken hasar azaltma %60 seviyesine yükselir."},
			{"id": "shaman_r2", "name": "Taşın Dirilişi", "desc": "Golem formundayken öldürdüğün her yaratık başına eksik canının %1'i kadar can yenilersin."},
			{"id": "shaman_rf", "name": "Dev Golem", "desc": "Golem formundayken boyutun %30 büyür, %15 saldırı gücü kazanırsın ve golem yeteneklerinin alanı %30 artar.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Büyücü Kız (kullanıcı isteği 2026-10-04)
	## Q = Büyü Değişimi (set değiştirir), E = Arcane Lanet / Hortum (set 1 / set 2), R = Don Nova / Meteor Patlaması. E ve R
	## evrimleri yuvadaki İKİ varyasyonu birden güçlendirir. Temel değişiklik "çünkü donma olayı geliştirmelere eklenecek": Don
	## Nova artık dondurmaz, 6 sn %80 yavaşlatır (R finali ilk 3 sn dondurur). Sayılar player.gd EVO_BUYUCU_* sabitlerinde.
	4: {
		"skill": [
			{"id": "buyucu_q1", "name": "Kalkan Akışı", "desc": "Her set değiştirdiğinde maksimum mana kalkanının %10'u yenilenir (bu etkinin 10 saniye bekleme süresi vardır)."},
			{"id": "buyucu_q2", "name": "Büyü Rüzgarı", "desc": "E veya ulti yeteneğini kullandığında 2 saniye boyunca %20 hareket hızı kazanırsın."},
			{"id": "buyucu_q3", "name": "Akıcı Büyü", "desc": "Tüm yeteneklerinin bekleme süresi %15 azalır."},
			{"id": "buyucu_q4", "name": "Tutumlu Büyü", "desc": "Yeteneklerinin mana kalkanı bedeli %25 azalır."},
			{"id": "buyucu_qf", "name": "Efsunlu Büyü", "desc": "Her 5 yetenek kullanımında (Q hariç) yeteneklerinden biri efsunlanır ve butonu parıldar: bir sonraki kullanımında boyutu ve hasarı %25 artar.", "final": true},
		],
		"skill2": [
			{"id": "buyucu_e1", "name": "Arcane Patlama", "desc": "Arcane Lanet her isabette patlar ve çevresindeki yaratıklara verdiği hasarın %75'i kadar hasar verir. Hortuma yakalanan yaratıklar %20 daha fazla hasar alır."},
			{"id": "buyucu_e2", "name": "Çabuk Büyü", "desc": "Arcane Lanet'in ve Hortum'un bekleme süresi %20 azalır."},
			{"id": "buyucu_e3", "name": "Güçlü Büyü", "desc": "Arcane Lanet'in ve Hortum'un saldırı gücü oranları %30 artar."},
			{"id": "buyucu_e4", "name": "Savuran Büyü", "desc": "Arcane Lanet'in çarptığı yaratıklar geriye itilir; hortuma yakalanan yaratıklar 1 saniye sersemler."},
			{"id": "buyucu_ef", "name": "Büyü Fırtınası", "desc": "Arcane Lanet 4 yerine 7 yaratığa seker. Hortum sayısı 5'e çıkar.", "final": true},
		],
		"skill3": [
			{"id": "buyucu_r1", "name": "Yükseliş", "desc": "Meteor Patlaması süresince havaya yükselir ve hedef alınamaz olursun. Don Nova yaratıkları etki alanının dışına iter."},
			{"id": "buyucu_r2", "name": "Meteor Sağanağı", "desc": "Meteorlar %30 daha sık düşer. Don Nova mana kalkanı harcamaz."},
			{"id": "buyucu_rf", "name": "Ateş ve Buz", "desc": "Meteorlar yere krater bırakır; üstüne basan yaratıklar yanarak 3 saniye boyunca saniyede saldırı gücünün %30'u kadar hasar alır. Don Nova yaratıkları ilk 3 saniye dondurur.", "final": true},
		],
	},
	## ---------------------------------------------------------------- Necromancer (kit yenilendi 2026-11-16, kullanıcı onayı)
	## Q = Kemik Savaşçısı (19, yakın dövüş), E = Kemik Okçusu (20, menzilli), R = Ölüler Ordusu (44, iskelet askerler; 2026-11-16 öncesi hayalet). Kimlikler yuvaya göre:
	## necro_q* = savaşçı, necro_e* = okçu, necro_r* = ordu. Q/E'de alınan her evrim o birliğin RÜTBESİNİ (görünümünü) yükseltir - bkz.
	## NecroArmyMath.warrior_unit/archer_unit (final görünümü değiştirmez). Sayıların TEK kaynağı scripts/necro_army_math.gd (metin onlarla aynı kalmalı).
	## Eski kit (İskelet Çağır / Golem / Lanetli Kafatası ve evrimleri) bu turda kaldırıldı.
	11: {
		"skill": [
			{"id": "necro_q1", "name": "Kemik Ordusu", "desc": "Aynı anda sahip olabileceğin savaşçı sınırı 5'ten 8'e çıkar. Savaşçıların rütbesi 1 artar."},
			{"id": "necro_q2", "name": "Ucuz Ruhlar", "desc": "Savaşçı çağırmanın ruh bedeli 10 yerine 7 olur. Savaşçıların rütbesi 1 artar."},
			{"id": "necro_q3", "name": "Sert Kemikler", "desc": "Savaşçıların canı %30 artar. Savaşçıların rütbesi 1 artar."},
			{"id": "necro_q4", "name": "Dayanıklı Ruhlar", "desc": "Savaşçılar 10 saniye daha uzun yaşar. Savaşçıların rütbesi 1 artar."},
			## 2026-11-16 (kullanıcı: "Q ve E deki final yaratıkları alıp R ye ekle"): Q/E finali görünümü değiştirmez (Yüzbaşı / Hayalet Okçu kalır);
			## eski QF Kemik Şövalyesi R finali komutanı, eski EF Kemik Büyücüsü R2 oldu.
			{"id": "necro_qf", "name": "Karşı Darbe", "desc": "Savaşçıların engelleme şansı %30'dan %40'a çıkar; bir saldırıyı engelleyen savaşçı hemen karşılık verip saldırgana saldırı gücünün %60'ı kadar hasar verir (her savaşçı saniyede en fazla bir kez).", "final": true},
		],
		"skill2": [
			{"id": "necro_e1", "name": "Dolu Sadak", "desc": "Aynı anda sahip olabileceğin okçu sınırı 5'ten 8'e çıkar. Okçuların rütbesi 1 artar."},
			{"id": "necro_e2", "name": "Ucuz Kemik", "desc": "Okçu çağırmanın ruh bedeli 6 yerine 4 olur. Okçuların rütbesi 1 artar."},
			{"id": "necro_e3", "name": "Gergin Kiriş", "desc": "Okçuların saldırı hızı %30 artar. Okçuların rütbesi 1 artar."},
			{"id": "necro_e4", "name": "Kartal Gözü", "desc": "Okçuların menzili %25, ok hasarı %15 artar. Okçuların rütbesi 1 artar."},
			{"id": "necro_ef", "name": "Üçlü Atış", "desc": "Okçuların her 3. atışı yelpaze şeklinde 3 ok fırlatır; her ok normal ok hasarı verir.", "final": true},
		],
		"skill3": [
			{"id": "necro_r1", "name": "Kalabalık Saflar", "desc": "Ölüler Ordusu 12 yerine 16 askerle gelir ve 20 yerine 25 saniye kalır."},
			{"id": "necro_r2", "name": "Kemik Büyücüleri", "desc": "Orduya 2 Kemik Büyücüsü katılır: hedefin üstünde ateş sütunu çıkarırlar (hedefe ve 40 birim çevresine saldırı gücünün %35'i kadar hasar) ve her biri 8 saniyede bir yakında ölen bir askeri yeniden kaldırır (her asker bir kez)."},
			{"id": "necro_rf", "name": "Kemik Komutanı", "desc": "Ordunun başında bir Kemik Şövalyesi çıkar (canı saldırı gücünün 10 katı + 80, 3'lü kombo; her 3. vuruşu 60 birim çevresine saldırı gücünün %80'i kadar hasar verip 1 saniye sersemletir); o yaşadıkça ordu %25 fazla hasar verir ve ordu dağılınca hayatta kalan her asker 1 ruh bırakır.", "final": true},
		],
	},
}


static func has_evolutions(char_id: int) -> bool:
	return DEFS.has(char_id)


static func slot_list(char_id: int, slot: String) -> Array:
	return (DEFS.get(char_id, {}) as Dictionary).get(slot, [])


## Bir evrimin tanımı + nerede olduğu ({} = yok): "slot", "index" (1-tabanlı, final dahil sıra), "count" (yuvadaki toplam).
static func find(evo_id: String) -> Dictionary:
	for char_id in DEFS:
		for slot in SLOTS:
			var list: Array = slot_list(int(char_id), slot)
			for i in range(list.size()):
				var e: Dictionary = list[i]
				if str(e["id"]) == evo_id:
					var out: Dictionary = e.duplicate()
					out["char_id"] = int(char_id)
					out["slot"] = slot
					out["index"] = i + 1
					out["count"] = list.size()
					return out
	return {}


## Bu seviyede kart olarak çıkabilecek evrimler: yuva açık (unlock_level_fn(slot) <= seviye), alınmamış, final ise o yuvanın
## diğer TÜM evrimleri alınmış. owned: {evo_id: true}.
static func available(char_id: int, owned: Dictionary, level: int) -> Array:
	var out: Array = []
	for slot in SLOTS:
		if Characters.skill_unlock_level(char_id, slot) > level:
			continue
		var list: Array = slot_list(char_id, slot)
		var regular_missing: bool = false
		for e in list:
			if not bool(e.get("final", false)) and not owned.has(str(e["id"])):
				regular_missing = true
		for e in list:
			if owned.has(str(e["id"])):
				continue
			if bool(e.get("final", false)) and regular_missing:
				continue
			var entry: Dictionary = e.duplicate()
			entry["slot"] = slot
			out.append(entry)
	return out


## Rastgele, tekrarsız en fazla `count` evrim (hepsi eşit ağırlıklı - kullanıcı: "şans eseri denk gelebilecek").
static func roll_offer(char_id: int, owned: Dictionary, level: int, count: int = OFFER_COUNT) -> Array:
	var pool: Array = available(char_id, owned, level)
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


## Bu seviye bir evrim seviyesi mi (5, 10, 15 ...).
static func is_evolution_level(level: int) -> bool:
	return level > 0 and level % LEVEL_INTERVAL == 0


## Bir yuvada sahip olunan evrim sayısı / toplam.
static func owned_count(char_id: int, slot: String, owned: Dictionary) -> int:
	var n: int = 0
	for e in slot_list(char_id, slot):
		if owned.has(str(e["id"])):
			n += 1
	return n


## HUD ipucu için: bu yuvada sahip olunan evrimlerin (ad, açıklama) listesi, tanımdaki sırayla.
static func owned_in_slot(char_id: int, slot: String, owned: Dictionary) -> Array:
	var out: Array = []
	for e in slot_list(char_id, slot):
		if owned.has(str(e["id"])):
			out.append(e)
	return out
