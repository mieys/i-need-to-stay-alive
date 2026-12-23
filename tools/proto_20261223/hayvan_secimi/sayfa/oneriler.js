const STATLAR = [
 ["hiz", "hareket hızı", "%"], ["hasar", "hasar", "%"], ["silah_hizi", "silah hızı", "%"], ["kritik", "kritik şansı", "%"],
 ["kritik_hasar", "kritik hasar", "%"], ["bekleme", "bekleme süresi azalması", "%"], ["azami_can", "azami can", "%"],
 ["can_yenilenme", "can yenilenmesi", ""], ["azami_kalkan", "azami mana kalkanı", "%"], ["kalkan_yenilenme", "mana kalkanı yenilenmesi", "%"],
 ["kalkan_delme", "kalkan delme", "%"], ["can_emme", "can emme", "%"], ["sivisma", "sıvışma", "%"], ["xp", "XP kazancı", "%"],
 ["altin", "fazladan altın ihtimali", "%"], ["sans", "şans", ""], ["toplama", "toplama mesafesi", "%"],
 ["iyilestirme", "iyileştirme ve kalkan gücü", "%"], ["yiyecek", "yiyecek ve iksir etkisi", "%"], ["yok", "pasif olmasın", ""]];
/* yetenek: [ad, bekleme sn (0 = sürekli), metin]; {40} = değiştirilebilir sayı */
const EVCILLER = [
 ["penguen_yavrusu", "Penguen yavrusu", "kalkan_yenilenme", 15, [
  ["Buz kayağı", 10, "Kalabalığın içinden karnının üstünde kayar. Çarptıklarına gücünün % {40} kadarı vurur ve {1} sn dondurur."],
  ["Kartopu", 0, "{2} sn'de bir en yakın kalabalığa kartopu atar. Küçük alanda gücünün % {30} kadarı vurur, {2} sn % {25} yavaşlatır."],
  ["Buz izi", 0, "Yürüdüğü yerde {4} sn kalan buzlu iz bırakır. Basanlar % {30} yavaşlar, saniyede gücünün % {10} kadarı hasar alır."]]],
 ["fok", "Fok", "hasar", 5, [
  ["Top", 0, "{4} sn'de bir burnundaki topu atar. Top {8} yaratık arasında sekip geri döner, her vuruşu gücünün % {25} kadarı."],
  ["Alkış", 20, "Yüzgeçlerini çırpar: {6} sn boyunca silah hızın % {20} artar."],
  ["Dalga", 15, "Kalabalığa doğru dalga gönderir. Yaratıkları geri iter, gücünün % {60} kadarı vurur."]]],
 ["kaplumbaga", "Kaplumbağa", "azami_kalkan", 15, [
  ["Kabuk", 60, "Mana kalkanın bitince seni kabuk kaplar. {5} sn % {50} az hasar alırsın, hasarın % {50} kadarı saldırana döner."],
  ["Dönen kabuk", 12, "Kabuğuna girip etrafında {3} sn döner. Değdiklerine saniyede gücünün % {50} kadarı vurur ve iter."],
  ["Siper", 0, "{8} sn'de bir sana gelen {1} vuruşu tamamen karşılar."]]],
 ["yengec", "Yengeç", "kalkan_delme", 8, [
  ["Kıskaç", 0, "{3} sn'de bir yakındaki {5} yaratığı kıstırır. Kıstırılan {5} sn % {15} fazla hasar alır (boss % {5})."],
  ["Yan koşu", 12, "Kalabalığın içinden yan yan koşar. Değdiklerine gücünün % {30} kadarı vurur ve {4} sn kanatır."],
  ["Kum tuzağı", 14, "Yere gömülüp en kalabalık yerden çıkar. Çevresindekileri {1.5} sn yerinde tutar, gücünün % {70} kadarı vurur."]]],
 ["ari", "Arı", "bekleme", 6, [
  ["Zehirli iğne", 0, "{1} sn'de bir yaratık sokar: {4} sn boyunca saniyede gücünün % {15} kadarı zehir. Zehirli yaratık ölünce zehir yanındaki {3} yaratığa geçer."],
  ["Bal", 30, "Sana bal getirir. {5} sn boyunca saniyede canının % {1} kadarı yenilenir ve % {10} hızlanırsın."],
  ["Kovan", 25, "{6} sn boyunca arı sürüsü çağırır. Sürü çevrendeki {12} yaratığa saniyede gücünün % {20} kadarı vurur."]]],
 ["baykus", "Baykuş", "xp", 10, [
  ["Av işareti", 12, "Çevredeki en güçlü yaratığı işaretler. {6} sn boyunca ona kritik hasarın % {25} artar."],
  ["Pike", 8, "En kalabalık hat boyunca süzülüp pençeler. Üstünden geçtiği herkese gücünün % {70} kadarı vurur."],
  ["Keskin göz", 20, "{6} sn boyunca kritik şansın % {15} artar."]]],
 ["papagan", "Papağan", "altin", 10, [
  ["Taklit", 0, "Her {4}. silah vuruşunu tekrarlar: hedefe ve çevresine o vuruşun % {50} kadarı hasar verir."],
  ["Çığlık", 16, "Çığlık atar. Yakındaki {10} yaratık {2} sn korkup kaçar."],
  ["Hazine", 0, "Öldürdüğün her {60} yaratıkta bir gidip sana {10} altın getirir."]]],
 ["goril", "Goril", "azami_can", 8, [
  ["Yere çakma", 8, "En kalabalık yere atlar. Alandakilere gücünün % {120} kadarı vurur ve {1} sn sersemletir."],
  ["Göğüs yumruğu", 20, "Göğsünü yumruklar. {6} sn boyunca sen ve takımın % {12} fazla hasar verirsiniz."],
  ["Kaya", 6, "Kalabalığa kaya fırlatır. Düştüğü yerde gücünün % {90} kadarı vurur, {1} sn sersemletir."]]],
 ["kanguru", "Kanguru", "hiz", 8, [
  ["Çifte tekme", 12, "Etrafın sarılınca zıplayıp yaratıkları uzağa savurur, gücünün % {80} kadarı vurur."],
  ["Kese", 25, "Canın % {40} altına inince seni kesesinde taşır: {3} sn hızın % {40} artar, yaratıkların içinden geçersin."],
  ["Hoplama", 0, "{1.5} sn'de bir yaratıkların üstüne hoplar. İndiği yerdekilere gücünün % {25} kadarı vurur."]]],
];
