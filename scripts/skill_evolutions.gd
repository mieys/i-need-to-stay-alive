extends RefCounted


const LEVEL_INTERVAL := 5
const CHOICE_PREFIX := "evo:"
const OFFER_COUNT := 3
const SLOTS := ["skill", "skill2", "skill3"]
const SLOT_KEYS := {"skill": "Q", "skill2": "E", "skill3": "R"}

const DEFS := {
	20: {
		"skill": [
			{"id": "ninja_q1", "name": "Yoğun Zehir", "desc": "Duman Bombası'nın zehri gücünün %200'ü yerine %280'i kadar hasar verir."},
			{"id": "ninja_q2", "name": "Koca Duman", "desc": "Zehirli duman %25 daha geniş bir alana yayılır."},
			{"id": "ninja_q3", "name": "Çevik Parmaklar", "desc": "Duman Bombası'nın bekleme süresi 14'ten 10 saniyeye düşer."},
			{"id": "ninja_q4", "name": "Ağır Duman", "desc": "Zehirli duman 6 yerine 8 saniye kalır."},
			{"id": "ninja_qf", "name": "Sisin İçinden", "desc": "Dumandan çıktıktan sonra 2 saniye daha görünmez kalırsın.", "final": true},
		],
		"skill2": [
			{"id": "ninja_e1", "name": "Uzun Atılış", "desc": "Gölge Kesiği'nin mesafesi %40 artar."},
			{"id": "ninja_e2", "name": "Bilenmiş Katana", "desc": "Gölge Kesiği %40 daha sert vurur."},
			{"id": "ninja_e3", "name": "Sessiz Adım", "desc": "Gölge Kesiği'nin bekleme süresi 10'dan 7 saniyeye düşer."},
			{"id": "ninja_e4", "name": "Geniş Savuruş", "desc": "Gölge Kesiği %35 daha geniş bir alanı keser."},
			{"id": "ninja_ef", "name": "Gölgenin Kılıcı", "desc": "Gölgene ışınlanınca çevrendeki yaratıkları aynı güçte bir kez daha kesersin.", "final": true},
		],
		"skill3": [
			{"id": "ninja_r1", "name": "Dolu Kese", "desc": "Shuriken Halkası 8 yerine 11 shuriken atar."},
			{"id": "ninja_r2", "name": "Hızlı Bilek", "desc": "Shuriken Halkası'nın bekleme süresi 15'ten 11 saniyeye düşer."},
			{"id": "ninja_rf", "name": "Dönen Halka", "desc": "Havada bekleyen shurikenler çevrende dönmeye devam eder ve değdikleri yaratığa gücünün %75'i kadar hasar verir.", "final": true},
		],
	},
	18: {
		"skill": [
			{"id": "arashi_q1", "name": "Koca Yumruk", "desc": "Rüzgar yumrukları %40 daha geniş bir alana vurur."},
			{"id": "arashi_q2", "name": "Sert Rüzgar", "desc": "Rüzgar yumrukları ve rüzgar tokadı %25 daha sert vurur."},
			{"id": "arashi_q3", "name": "Çabuk Nefes", "desc": "Rüzgar Yumrukları'nın bekleme süresi 12'den 9 saniyeye düşer."},
			{"id": "arashi_q4", "name": "Geniş Alkış", "desc": "Rüzgar tokadının ve yere çarpmanın patlaması %35 daha geniş olur."},
			{"id": "arashi_qf", "name": "Gök Gürültüsü", "desc": "Üçüncü vuruş (tokat ya da yere çarpma) yaratıkları 1,5 saniye sersemletir.", "final": true},
		],
		"skill2": [
			{"id": "arashi_e1", "name": "Keskin Tekme", "desc": "Taklayla birleşen vuruşlar (uçan tekme, dönen tekme, yere çarpma) %25 daha sert olur."},
			{"id": "arashi_e2", "name": "Hafif Ayak", "desc": "Rüzgar Taklası'nın bekleme süresi 3'ten 2,1 saniyeye düşer."},
			{"id": "arashi_e3", "name": "Boşa Savur", "desc": "Taklada ve taklayla birleşen vuruşlarda havadayken hasar almazsın."},
			{"id": "arashi_e4", "name": "Uzun Sıçrayış", "desc": "Rüzgar Taklası'nın mesafesi %40 artar."},
			{"id": "arashi_ef", "name": "Zincir Takla", "desc": "Taklayla birleşen vuruş yaratık öldürürse Rüzgar Taklası hemen yeniden hazır olur.", "final": true},
		],
		"skill3": [
			{"id": "arashi_r1", "name": "Uzun Kasırga", "desc": "Kasırga 8 yerine 11 saniye sürer."},
			{"id": "arashi_r2", "name": "Aç Hortum", "desc": "Hortum %30 daha geniş bir alandaki yaratıkları havaya kaldırır."},
			{"id": "arashi_rf", "name": "Fırtınanın Gözü", "desc": "Hortum çevredeki yaratıkları kendine doğru çeker (bosslar hariç).", "final": true},
		],
	},
	17: {
		"skill": [
			{"id": "demirci_q1", "name": "Geniş Meydan", "desc": "Kızgın Örs'ün kışkırtma alanı %30 genişler."},
			{"id": "demirci_q2", "name": "Akkor Demir", "desc": "Kızgın Örs patlaması %25 daha sert vurur."},
			{"id": "demirci_q3", "name": "Kalın Deri", "desc": "Kızgın Örs açıkken aldığın hasar %20 azalır (biriken hasar azaltmadan önce sayıldığı için patlama küçülmez)."},
			{"id": "demirci_q4", "name": "Çabuk Öfke", "desc": "Kızgın Örs'ün bekleme süresi 16'dan 12 saniyeye düşer."},
			{"id": "demirci_qf", "name": "Sarsıcı Patlama", "desc": "Patlama vurduğu yaratıkları 2 saniye sersemletir ve biriken hasarın %25'i kadar can yenilersin.", "final": true},
		],
		"skill2": [
			{"id": "demirci_e1", "name": "Geniş Omuz", "desc": "Buldozer önünde en çok 16 yerine 26 yaratık taşır."},
			{"id": "demirci_e2", "name": "Tam Gaz", "desc": "Buldozer 3,5 yerine 5 saniye sürer."},
			{"id": "demirci_e3", "name": "Sapan", "desc": "Dönüşlerde savrulan yaratıklar ve çarptıkları 2 kat hasar alır, 1 saniye daha uzun sersemler."},
			{"id": "demirci_e4", "name": "Çabuk Toparlanma", "desc": "Buldozer'in bekleme süresi 8'den 5,5 saniyeye düşer."},
			{"id": "demirci_ef", "name": "Yıkım Topu", "desc": "Çakma her zaman duvara çarpmış sayılır (1,5 kat hasar, 2 saniye sersemletme) ve taşıdığın her yaratık için azami canının %1'ini yenilersin.", "final": true},
		],
		"skill3": [
			{"id": "demirci_r1", "name": "Sertleşmiş Çelik", "desc": "Tavlanmış Çelik açıkken aldığın hasar %15 azalır."},
			{"id": "demirci_r2", "name": "Durdurulamaz", "desc": "Tavlanmış Çelik açıkken hareket hızın %20 artar ve tüm kitle kontrol etkilerine bağışık olursun."},
			{"id": "demirci_rf", "name": "Kızıl Tav", "desc": "Tavlanmış Çelik'i açtığın an canının %25'ini yenilersin.", "final": true},
		],
	},
	16: {
		"skill": [
			{"id": "pembe_q1", "name": "Cam Hapis", "desc": "Süper Uçuş önce elit ve bosslara nişan alır. Aynı elite ya da bossa 2 saniyeden uzun ateş edersen onu en fazla 3 saniye havada asılı tutan pembe bir cam bariyere hapseder. Bariyerin canı bıçakların ona verdiği hasar kadardır; hapsolan yaratık bariyeri içeriden aşındırır (bosslar 2 kat hızlı)."},
			{"id": "pembe_q2", "name": "Cam Yankısı", "desc": "E duvarının içinden geçen bıçak ikiye ayrılır: ikinci bıçak duvarın ötesindeki en yakın başka yaratığa uçar."},
			{"id": "pembe_q3", "name": "Kristal Kalp", "desc": "Süper Uçuş bıçaklarıyla öldürdüğün her yaratık canının %1'ini yeniler (uçuş başına en çok %15)."},
			{"id": "pembe_q4", "name": "Uçan Kale", "desc": "Süper Uçuş sürerken aldığın hasar %20 azalır."},
			{"id": "pembe_qf", "name": "Cam Silahlar", "desc": "Süper Uçuş sürerken tüm silahların ve atışları parıltılı pembe cama döner; her silah isabeti %10 ilave gerçek hasar verir.", "final": true},
		],
		"skill2": [
			{"id": "pembe_e1", "name": "Kalın Cam", "desc": "Duvarın canı gücünün %400'ünden %600'üne çıkar."},
			{"id": "pembe_e2", "name": "Keskin Kenar", "desc": "Duvarın çarpma hasarı gücünün %150'sinden %220'sine çıkar."},
			{"id": "pembe_e3", "name": "Sersemleten Çarpma", "desc": "Duvarın çarptığı yaratıklar 0,75 saniye sersemler."},
			{"id": "pembe_e4", "name": "Cam Prizma", "desc": "Duvarın içinden geçen yetenek atışların ve dost yetenek atışları %15 ekstra hasar verir."},
			{"id": "pembe_ef", "name": "Patlayan Cam", "desc": "Duvar kırılınca ya da süresi dolunca patlar: çevresindeki yaratıklara gücünün %200'ü kadar hasar verir ve onları 1 saniye sersemletir.", "final": true},
		],
		"skill3": [
			{"id": "pembe_r1", "name": "İtici Işın", "desc": "Işın her 0,5 saniyede vurduğu yaratıkları geriye iter."},
			{"id": "pembe_r2", "name": "Odak", "desc": "Kristal Işın'ın bekleme süresi 130'dan 100 saniyeye düşer."},
			{"id": "pembe_r3", "name": "Pembe Dehşet", "desc": "Kristal Işın başlarken haritadaki tüm yaratıklar 3 saniye korkup kaçar (bosslar hariç); ışın açıkken tüm ekran hafif pembe görünür."},
			{"id": "pembe_rf", "name": "Saf Kristal", "desc": "Kristal Işın gerçek hasar verir: yaratıkların kalkanını tamamen yok sayar.", "final": true},
		],
	},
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
			{"id": "cadi_ef", "name": "Pike", "desc": "Süpürgedeyken değdiğin yaratıklara gücünün %100'ü kadar hasar verir ve onları 2 saniye yere sabitlersin.", "final": true},
		],
		"skill3": [
			{"id": "cadi_r1", "name": "Uzun Etki", "desc": "İksir alanlarının yerde kalma süresi 1,5 saniye artar."},
			{"id": "cadi_r2", "name": "Hızlı Demleme", "desc": "İksir yükleri %25 daha hızlı dolar."},
			{"id": "cadi_rf", "name": "Geniş Karışım", "desc": "İksirlerin etki alanı %40 artar.", "final": true},
		],
	},
	14: {
		"skill": [
			{"id": "hadime_q1", "name": "Patlayan Lanet", "desc": "Lanet isabet ettiğinde patlar ve çevresindeki yaratıklara verdiği hasarın %70'i kadar hasar verir."},
			{"id": "hadime_q2", "name": "Hafif Süzülüş", "desc": "Lanet Kitabı artık seni yavaşlatmaz; açıkken %10 hareket hızı kazanırsın."},
			{"id": "hadime_q3", "name": "Tutumlu Okuma", "desc": "Lanet Kitabı saniyede %50 daha az mana kalkanı harcar."},
			{"id": "hadime_q4", "name": "Hızlı Okuma", "desc": "Silah hızına bağlı olarak lanetleri daha hızlı yaratıp gönderirsin."},
			{"id": "hadime_qf", "name": "Çifte Lanet", "desc": "Her seferinde gönderdiğin lanet sayısı 2 katına çıkar (3 yerine 6).", "final": true},
		],
		"skill2": [
			{"id": "hadime_e1", "name": "Genişleyen Çukur", "desc": "Çukurun boyutu %50 artar."},
			{"id": "hadime_e2", "name": "Gezgin Çukur", "desc": "Çukur kalabalık yaratıklara doğru ilerler ve içine çektiklerini kendisiyle sürükler."},
			{"id": "hadime_e3", "name": "Kalkan Emici", "desc": "Çukur verdiği hasarın %20'si kadar mana kalkanını yeniler."},
			{"id": "hadime_e4", "name": "Hızlı Çöküş", "desc": "Çukurun bekleme süresi %30 azalır."},
			{"id": "hadime_ef", "name": "Yer Yarılması", "desc": "Çukur ömrünün sonunda patlar ve içindeki yaratıklara gücünün %150'si kadar hasar verir.", "final": true},
		],
		"skill3": [
			{"id": "hadime_r1", "name": "Uzun Kabus", "desc": "Karabasan formunun süresi 5 saniye artar."},
			{"id": "hadime_r2", "name": "Tekrarlayan Kabus", "desc": "Karabasan formunun bekleme süresi %25 azalır."},
			{"id": "hadime_rf", "name": "Bedelsiz Kabus", "desc": "Karabasan formu aktifken yeteneklerin mana kalkanı harcamaz.", "final": true},
		],
	},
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
			{"id": "vampir_r1", "name": "Büyüyen Sürü", "desc": "Yarasa sayısı 4 artar."},
			{"id": "vampir_r2", "name": "Hızlı Kanatlar", "desc": "Yarasaların uçuş hızı %40 artar."},
			{"id": "vampir_rf", "name": "Kan Patlaması", "desc": "Yarasalar vurdukları yaratığın çevresinde kan patlatır; her patlama gücünün %10'u kadar hasar verir.", "final": true},
		],
	},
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
			{"id": "melek_r1", "name": "Bedelsiz Işık", "desc": "Kutsal Korku mana kalkanı harcamaz ve bekleme süresi %15 azalır."},
			{"id": "melek_r2", "name": "Kutsal Lütuf", "desc": "%15 İyileştirme ve Kalkan Gücü kazanırsın."},
			{"id": "melek_rf", "name": "Yeniden Doğuş", "desc": "Kutsal Korku'yu kullandığında diğer yeteneklerinin (Can Basma ve Kalkan Yenileme) bekleme süresi anında sıfırlanır.", "final": true},
		],
	},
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
			{"id": "oakley_e2", "name": "Dikenli Sarmaşık", "desc": "Sarmaşıkların saniyelik hasarı gücünün %35'inden %50'sine çıkar."},
			{"id": "oakley_e3", "name": "Çok Filiz", "desc": "Sarmaşık sayısı 3'ten 5'e çıkar."},
			{"id": "oakley_e4", "name": "Sıkı Dolanma", "desc": "Sarmaşıkların yere sabitleme süresi 2 saniyeden 3,5 saniyeye çıkar; bosslardaki yavaşlatma %30'dan %50'ye çıkar."},
			{"id": "oakley_ef", "name": "Kök Hapishanesi", "desc": "Sarmaşıklarla sabitlenen (bosslarda yavaşlatılan) yaratıklar bu süre boyunca tüm kaynaklardan %25 fazla hasar alır.", "final": true},
		],
		"skill3": [
			{"id": "oakley_r1", "name": "Kadim Gövde", "desc": "Hayat Ağacı 20 yerine 24 saniye ayakta kalır ve gölge alanı %25 büyür."},
			{"id": "oakley_r2", "name": "Bereketli Meyve", "desc": "Ağacın verdiği can ve mana kalkanı %40 artar; ağaç solarken 3 yerine 6 çiçek bırakır."},
			{"id": "oakley_rf", "name": "Kadim Diriliş", "desc": "Ağacın gölgesinde yere düşen bir dost anında %50 canla ayağa kalkar (her ağaçta bir kez).", "final": true, "mp_only": true},
		],
	},
	1: {
		"skill": [
			{"id": "talon_q1", "name": "Ateş Seli", "desc": "Silah Salvosu'nun silah hızı bonusu %400'den %500'e çıkar."},
			{"id": "talon_q2", "name": "Uzun Girdap", "desc": "Silahların dönüş hızı %20 artar ve salvo 2 saniye daha uzun sürer."},
			{"id": "talon_q3", "name": "Keskin Çember", "desc": "Dönen silahlar çarptıkları yaratıklara isabet başına gücünün %50'si kadar hasar verir."},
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
			{"id": "talon_r1", "name": "Ters Çember", "desc": "Ayna Formu'nu kullandığında Silah Salvosu (Q) yeniden hazır olur. Form açıkken salvoda kopya silahlar daha geniş bir dış çemberde ters yöne döner."},
			{"id": "talon_r2", "name": "Kırılan Ayna", "desc": "Ayna Formu bitince kopya silahlar yaratıkların arasına fırlayıp patlar; her patlama gücünün %150'si kadar alan hasarı verir."},
			{"id": "talon_rf", "name": "Kan Aynası", "desc": "Ayna Formu'nun kopyaladığı silahlar %20 can çalma kazanır. Form açıkken öldürdüğün her 8 yaratık formu 1 saniye uzatır (en fazla 10 saniye).", "final": true},
		],
	},
	8: {
		"skill": [
			{"id": "elara_q1", "name": "Delici Oklar", "desc": "Yetenek aktifken saldırıların fazladan %15 gerçek hasar verir (kalkanı yok sayar)."},
			{"id": "elara_q2", "name": "Kan Oku", "desc": "Yetenek aktifken %15 can çalma kazanırsın."},
			{"id": "elara_q3", "name": "Ağır Atış", "desc": "Yetenek aktifken saldırıların yaratıkları kısa bir mesafe geri iter."},
			{"id": "elara_q4", "name": "Uzun Odak", "desc": "Yeteneğin etki süresi 2 saniye uzar."},
			{"id": "elara_qf", "name": "Tam Odak", "desc": "Silah hızı bonusu TOPLAM silah hızına uygulanır.", "final": true},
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
			{"id": "elara_r2", "name": "Güçlü Tetik", "desc": "Çift Tetik aktifken %20 güç kazanırsın."},
			{"id": "elara_rf", "name": "Kalkan Tetiği", "desc": "Çift Tetik mana kalkanı harcamaz ve kullandığında mana kalkanın anında tamamen dolar.", "final": true},
		],
	},
	9: {
		"skill": [
			{"id": "korsan_q1", "name": "Sert İniş", "desc": "Barut Sıçrayışı düştüğün yerde de patlar: yaratıklara kalkış patlaması kadar hasar verir ve onları uzağa iter."},
			{"id": "korsan_q2", "name": "Çifte Barut", "desc": "Barut Sıçrayışı'nın 2 yükü olur."},
			{"id": "korsan_q3", "name": "Yakala Beni", "desc": "Barut Sıçrayışı'nda havadayken hedef alınamaz ve hasar almazsın."},
			{"id": "korsan_q4", "name": "Uzun Menzil", "desc": "Barut Sıçrayışı seni %40 daha uzağa uçurur ve bekleme süresi %15 azalır."},
			{"id": "korsan_qf", "name": "Seken Gülle", "desc": "Yere düşünce 2 kez daha sekersin: her sekmede bastığın yöne döner, düştüğün yerde %60 hasarla patlarsın.", "final": true},
		],
		"skill2": [
			{"id": "korsan_e1", "name": "Dolu Cephanelik", "desc": "Bomba yük sayısı 5'e yükselir."},
			{"id": "korsan_e2", "name": "Hızlı Dolum", "desc": "Bomba yüklerinin yenilenme hızı %25 artar."},
			{"id": "korsan_e3", "name": "Büyük Barut", "desc": "Bombaların patlama alanı %30 artar."},
			{"id": "korsan_e4", "name": "Sersemleten Patlama", "desc": "Bombalar patladığında yaratıklar 1 saniye sersemler."},
			{"id": "korsan_ef", "name": "Mayın Saçan", "desc": "Patlayan bombalar etrafa küçük mayınlar saçar; mayına basan yaratık gücünün %30'u kadar hasar alır ve %30 yavaşlar.", "final": true},
		],
		"skill3": [
			{"id": "korsan_r1", "name": "Dolu Ambar", "desc": "Hayalet Gemi'nin patlama alanı %30 genişler."},
			{"id": "korsan_r2", "name": "Ruh Dalgası", "desc": "Hayalet Gemi'nin patlamasından sağ çıkan yaratıklar 4 saniye %50 yavaşlar."},
			{"id": "korsan_rf", "name": "Hayalet Filo", "desc": "İki yana çapraz birer gemi daha yola çıkar; her biri kendi yolunda patlar ve %50 hasar verir.", "final": true},
		],
	},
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
	3: {
		"skill": [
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
			{"id": "matthew_r1", "name": "Yüksek Gerilim", "desc": "Plazma Yükü'nün şarjı %50 daha hızlı birikir."},
			{"id": "matthew_r2", "name": "Çabuk Dolum", "desc": "Plazma Yükü'nün bekleme süresi %25 azalır."},
			{"id": "matthew_rf", "name": "Statik Yük", "desc": "Plazma Yükü aktifken saldırıların yaratıkları %30 yavaşlatır.", "final": true},
		],
	},
	5: {
		"skill": [
			{"id": "assasin_q1", "name": "Uzun Gölge", "desc": "Görünmezliğin süresi 2 saniye uzar."},
			{"id": "assasin_q2", "name": "Pusu", "desc": "Görünmezlikten çıkınca silahların 4 yerine 7 saniye boyunca hep kritik vurur."},
			{"id": "assasin_q3", "name": "Keskin Gölge", "desc": "Gölge Adımı'nın kesikleri gücünün %150'si yerine %225'i kadar hasar verir."},
			{"id": "assasin_q4", "name": "Sessiz Adımlar", "desc": "Görünmezken %30 yerine %50 hızlanırsın."},
			{"id": "assasin_qf", "name": "Gölge Kopyası", "desc": "Görünmez olduğunda bulunduğun yere bir gölge kopyanı bırakırsın; görünmezlik sürerken Q'ya tekrar basınca kopyana geri ışınlanır ve aradaki bütün yaratıkları kesersin.", "final": true},
		],
		"skill2": [
			{"id": "assasin_e1", "name": "Üçüncü Hamle", "desc": "Şahin Hamlesi fazladan 1 yüke sahip olur (2 yerine 3 yük)."},
			{"id": "assasin_e2", "name": "Av Payı", "desc": "Hamleyle öldürdüğün her yaratık maksimum canının %2'si kadar iyileştirir (hamle başına en fazla 5 yaratık)."},
			{"id": "assasin_e3", "name": "Keskin Pençe", "desc": "Şahin Hamlesi'nin hasar oranı %30 artar."},
			{"id": "assasin_e4", "name": "Rüzgar Gibi", "desc": "Hamle bittikten sonra 0,75 saniye boyunca %100 sıvışma kazanırsın (sıvışma sınırını aşar)."},
			{"id": "assasin_ef", "name": "Kunai Yağmuru", "desc": "Hamle attığında çevrene 6 kunai fırlatırsın; her kunai isabet ettiği yaratıkları delip geçerek gücünün %100'ü kadar hasar verir. Kunailerin öldürdükleri de hamle yükünü doldurur.", "final": true},
		],
		"skill3": [
			{"id": "assasin_r1", "name": "Sıkı Düğüm", "desc": "Aynı ultide kendin kapattığın her yeni halka bir öncekinden %25 daha fazla vurur (%1500, %1875, %2250...)."},
			{"id": "assasin_r2", "name": "Çabuk Gölge", "desc": "Gölge Düğümü'nün bekleme süresi %25 azalır."},
			{"id": "assasin_rf", "name": "Gölge İzi", "desc": "Gölge Düğümü'nün ipine değen yaratıklar her 0,5 saniyede bir gücünün %80'i kadar hasar alır.", "final": true},
		],
	},
	12: {
		"skill": [
			{"id": "shaman_q1", "name": "Koca Kaya", "desc": "Kaya %30 daha büyük olur ve daha geniş bir hattı ezer."},
			{"id": "shaman_q2", "name": "Kızgın Taş", "desc": "Kayanın ezdiği yaratıklar yanar (3 saniye boyunca saniyede gücünün %10'u)."},
			{"id": "shaman_q3", "name": "Çabuk Kaya", "desc": "Yuvarlanan Taş'ın bekleme süresi %20 azalır."},
			{"id": "shaman_q4", "name": "Ruh Emici", "desc": "Kayanın vuruşları %5 can çalma kazanır ve can çalma statlarından da faydalanır; çalınan can sana yenilenir."},
			{"id": "shaman_qf", "name": "Yer Sarsıntısı", "desc": "Kaya durduğunda ve sana geri döndüğünde yeri sarsar: etrafındaki yaratıkları iter ve gücünün %150'si kadar hasar verir.", "final": true},
		],
		"skill2": [
			{"id": "shaman_e1", "name": "Geniş Alan", "desc": "Kalkan Totemi'nin alanı %30 büyür."},
			{"id": "shaman_e2", "name": "Savaş Ritmi", "desc": "Alanın içindeki oyuncular %15 silah hızı kazanır."},
			{"id": "shaman_e3", "name": "Yapışkan Zemin", "desc": "Alandaki yaratıklar %70 yavaşlar."},
			{"id": "shaman_e4", "name": "Güçlü Kalkan", "desc": "Totemin verdiği mana kalkanı %50 artar."},
			{"id": "shaman_ef", "name": "İtici Dalga", "desc": "Alan her hasar verdiğinde yaratıkları totemin merkezinden bir miktar dışarı iter.", "final": true},
		],
		"skill3": [
			{"id": "shaman_r1", "name": "Taş Deri", "desc": "Golem formundayken hasar azaltma %60 seviyesine yükselir."},
			{"id": "shaman_r2", "name": "Taşın Dirilişi", "desc": "Golem formundayken öldürdüğün her yaratık başına eksik canının %1'i kadar can yenilersin."},
			{"id": "shaman_rf", "name": "Dev Golem", "desc": "Golem formundayken boyutun %30 büyür, %15 güç kazanırsın ve golem yeteneklerinin alanı %30 artar.", "final": true},
		],
	},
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
			{"id": "buyucu_e3", "name": "Güçlü Büyü", "desc": "Arcane Lanet'in ve Hortum'un güç oranları %30 artar."},
			{"id": "buyucu_e4", "name": "Savuran Büyü", "desc": "Arcane Lanet'in çarptığı yaratıklar geriye itilir; hortuma yakalanan yaratıklar 1 saniye sersemler (her yaratık döküm başına bir kez)."},
			{"id": "buyucu_ef", "name": "Büyü Fırtınası", "desc": "Arcane Lanet 4 yerine 7 yaratığa seker. Hortum sayısı 5'e çıkar.", "final": true},
		],
		"skill3": [
			{"id": "buyucu_r1", "name": "Yükseliş", "desc": "Meteor Patlaması süresince havaya yükselir ve hedef alınamaz olursun. Don Nova yaratıkları etki alanının dışına iter."},
			{"id": "buyucu_r2", "name": "Meteor Sağanağı", "desc": "Meteorlar %30 daha sık düşer. Don Nova mana kalkanı harcamaz."},
			{"id": "buyucu_rf", "name": "Ateş ve Buz", "desc": "Meteorlar yere krater bırakır; üstüne basan yaratıklar yanarak 3 saniye boyunca saniyede gücünün %30'u kadar hasar alır. Don Nova yaratıkları ilk 3 saniye dondurur.", "final": true},
		],
	},
	11: {
		"skill": [
			{"id": "necro_q1", "name": "Kemik Ordusu", "desc": "Aynı anda sahip olabileceğin savaşçı sınırı 3'ten 5'e çıkar. Savaşçıların rütbesi 1 artar."},
			{"id": "necro_q2", "name": "Ucuz Ruhlar", "desc": "Savaşçı çağırmanın ruh bedeli 10 yerine 7 olur. Savaşçıların rütbesi 1 artar."},
			{"id": "necro_q3", "name": "Sert Kemikler", "desc": "Savaşçıların canı %30 artar. Savaşçıların rütbesi 1 artar."},
			{"id": "necro_q4", "name": "Dayanıklı Ruhlar", "desc": "Hücum emri savaşçıların canının %25'ini geri verir. Savaşçıların rütbesi 1 artar."},
			{"id": "necro_qf", "name": "Karşı Darbe", "desc": "Savaşçıların engelleme şansı %30'dan %40'a çıkar; bir saldırıyı engelleyen savaşçı hemen karşılık verip saldırgana gücünün %80'i kadar hasar verir (her savaşçı saniyede en fazla bir kez).", "final": true},
		],
		"skill2": [
			{"id": "necro_e1", "name": "Dolu Sadak", "desc": "Aynı anda sahip olabileceğin okçu sınırı 3'ten 5'e çıkar. Okçuların rütbesi 1 artar."},
			{"id": "necro_e2", "name": "Ucuz Kemik", "desc": "Okçu çağırmanın ruh bedeli 6 yerine 4 olur. Okçuların rütbesi 1 artar."},
			{"id": "necro_e3", "name": "Gergin Kiriş", "desc": "Okçuların silah hızı %30 artar. Okçuların rütbesi 1 artar."},
			{"id": "necro_e4", "name": "Kartal Gözü", "desc": "Okçuların menzili %25, ok hasarı %15 artar. Okçuların rütbesi 1 artar."},
			{"id": "necro_ef", "name": "Üçlü Atış", "desc": "Okçuların her 3. atışı yelpaze şeklinde 3 ok fırlatır; her ok normal ok hasarı verir.", "final": true},
		],
		"skill3": [
			{"id": "necro_r1", "name": "Kalabalık Saflar", "desc": "Ölüler Ordusu 6 yerine 8 askerle gelir ve 20 yerine 25 saniye kalır."},
			{"id": "necro_r2", "name": "Kemik Büyücüleri", "desc": "Orduya 2 Kemik Büyücüsü katılır: hedefin üstünde ateş sütunu çıkarırlar (hedefe ve 40 birim çevresine gücünün %28'i kadar hasar) ve her biri 8 saniyede bir yakında ölen bir askeri yeniden kaldırır (her asker bir kez)."},
			{"id": "necro_rf", "name": "Kemik Komutanı", "desc": "Ordunun başında bir Kemik Şövalyesi çıkar (canı gücünün 8 katı + 64, 3'lü kombo; her 3. vuruşu 60 birim çevresine gücünün %64'ü kadar hasar verip 1 saniye sersemletir); o yaşadıkça ordu %25 fazla hasar verir ve ordu dağılınca hayatta kalan her asker 1 ruh bırakır.", "final": true},
		],
	},
}


static func has_evolutions(char_id: int) -> bool:
	return DEFS.has(char_id)


static func slot_list(char_id: int, slot: String, solo: bool = false) -> Array:
	var list: Array = (DEFS.get(char_id, {}) as Dictionary).get(slot, [])
	if not solo:
		return list
	return list.filter(func(e: Dictionary) -> bool: return not bool(e.get("mp_only", false)))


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


static func available(char_id: int, owned: Dictionary, level: int, solo: bool = false) -> Array:
	var out: Array = []
	for slot in SLOTS:
		if Characters.skill_unlock_level(char_id, slot) > level:
			continue
		var list: Array = slot_list(char_id, slot, solo)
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


static func next_in_slot(char_id: int, slot: String, owned: Dictionary, level: int, solo: bool = false) -> Dictionary:
	if Characters.skill_unlock_level(char_id, slot) > level:
		return {}
	var list: Array = slot_list(char_id, slot, solo)
	for i in range(list.size()):
		var e: Dictionary = list[i]
		if owned.has(str(e["id"])):
			continue
		var out: Dictionary = e.duplicate()
		out["slot"] = slot
		out["index"] = i + 1
		out["count"] = list.size()
		return out
	return {}


static func roll_offer(char_id: int, owned: Dictionary, level: int, count: int = OFFER_COUNT, solo: bool = false) -> Array:
	var pool: Array = available(char_id, owned, level, solo)
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


static func is_evolution_level(level: int) -> bool:
	return level > 0 and level % LEVEL_INTERVAL == 0


static func owned_count(char_id: int, slot: String, owned: Dictionary) -> int:
	var n: int = 0
	for e in slot_list(char_id, slot):
		if owned.has(str(e["id"])):
			n += 1
	return n


static func owned_in_slot(char_id: int, slot: String, owned: Dictionary) -> Array:
	var out: Array = []
	for e in slot_list(char_id, slot):
		if owned.has(str(e["id"])):
			out.append(e)
	return out
