class_name HeritageNotes
extends RefCounted

const FEATURES := {
	"ayasofya": "Bugünkü ana yapı, Bizans İmparatoru Justinianus döneminde 537’de tamamlandı. Merkezî kubbenin yükü pandantif denen kavisli geçiş yüzeyleriyle büyük payelere aktarılır. Daha sonraki dönemlerin ekleri, yapının yüzyıllar boyunca değişen kullanımlarını gösterir.",
	"kolezyum": "Flavius hanedanı döneminde başlayan yapı MS 80’de açıldı. Elips biçimli arenanın çevresindeki kemerler, seyirci girişlerini ve üst katları taşıyan düzenin bir parçasıdır. Arenanın altındaki geçitler, gösterilerde kullanılan düzeneklerin izlerini taşır.",
	"pisa": "Meydanın UNESCO kapsamı yalnızca eğik çan kulesini değil, katedral, vaftizhane ve Camposanto’yu da içerir. Kulenin eğilmesi, inşaat döneminde zeminin eşit biçimde oturmamasıyla başladı. Fotoğraflarda bu yapıların beyaz mermer yüzeylerini ve kemer sıralarını karşılaştır.",
	"goreme": "Tüf, volkanik küllerin zamanla sıkışmasıyla oluşur. Daha yumuşak tüf aşınırken üzerindeki sert kaya katmanı bazı sütunları korur. İnsanlar da oyulması kolay kayalarda yaşam, ibadet ve depolama mekânları oluşturdu.",
	"gobeklitepe": "Çevre duvarları ve T biçimli dikilitaşlar, günümüzden yaklaşık 11.000 yıl öncesine uzanan anıtsal yapılardır. Dikilitaşlardaki hayvan kabartmalarıyla bazı taşlarda görülen kol ve el ayrıntıları farklı türde arkeolojik kanıtlar sunar.",
	"tac_mahal": "Şah Cihan tarafından Mümtaz Mahal anısına yaptırılan türbe, bahçeler, geçitler ve yan yapılarla birlikte bir bütündür. Makro düzeyde simetri, yakından bakıldığında ise mermer içine yerleştirilen renkli taşlarla oluşturulan bezemeler dikkat çeker.",
	"pompeii": "MS 79’daki Vezüv patlamasının bıraktığı tabakalar, Roma döneminden sokakları ve evleri örttü. Zemindeki aşınma izleri, dükkân tezgâhları ve avlular kentin gündelik yaşamını anlamaya yardımcı olur.",
	"venedik": "Kent, Adriyatik lagünündeki adalara yayılır. Kanalların ulaşım, ticaret ve yerleşim üzerindeki etkisi, köprülerin ve suya açılan yapı cephelerinin biçiminde görülür.",
	"floransa": "Rönesans döneminde sanatçılar, mimarlar, atölyeler ve kentli hamiler birbirini etkiledi. Katedralin kubbesi mühendisliği, meydan ve saraylar ise kamusal yaşam ile zanaat örgütlenmesini incelemek için ipucu verir.",
	"petra": "Nebatilerin geliştirdiği su toplama ve taşıma sistemleri, kurak çevrede büyük bir yerleşimin yaşamasına yardımcı oldu. Kayaya oyulan cepheler, yerel kumtaşı ile farklı bölgelerden taşınan mimari fikirlerin bir arada okunmasını sağlar.",
	"akropolis": "Parthenon ve çevresindeki yapılar, yükseltili konumlarıyla Atina’nın kent manzarasına hâkimdir. Sütunların biçimi, giriş yolları ve yapıların tepedeki dizilimi birlikte incelendiğinde kutsal alanın nasıl kullanıldığı daha iyi anlaşılır.",
	"cin_seddi": "Çin Seddi, farklı dönemlerde inşa edilen savunma hatlarının oluşturduğu bir bütündür. Gözetleme kuleleri, dağ sırtları ve geçitlerle ilişkili konumlanır. Yapım malzemeleri de bölgeden bölgeye değişebilir.",
	"himeji": "Beyaz sıvalı duvarları ve kat kat çatılarıyla tanınan kale, aynı zamanda karmaşık bir savunma düzenine sahiptir. Ana yapıya doğrudan ulaşmayı zorlaştıran kapı ve geçitlerin yerleşimi, görünüş kadar önemlidir.",
	"unesco_1519": "Antik Afrodisias’ta yakın mermer ocakları heykel ve mimarlık üretimini destekledi. Yapı kalıntıları, heykeller ve yazıtlar bir arada değerlendirildiğinde atölyelerin kent ekonomisindeki rolü anlaşılır.",
	"unesco_485": "Sıcak kaynak sularındaki kalsiyum karbonat, su soğuyup aktıkça beyaz traverten katmanları biriktirir. Hierapolis’in kaplıca ve yerleşim kalıntıları da insanların bu doğal özellikten geçmişte nasıl yararlandığını gösterir.",
	"unesco_344": "Pont du Gard, Nîmes’e su taşıyan Roma su yolunun bir parçasıdır. Üç katlı kemer sistemi vadiyi aşarken üstteki su kanalının gereken hafif eğimini korur.",
}


static func describe(site: Dictionary) -> String:
	var id := str(site.get("id", ""))
	var start := str(site.get("kisa_bilgi", "")).strip_edges()
	var location := str(site.get("sehir", ""))
	var year := str(site.get("unesco_yili", ""))
	var kind := str(site.get("tur", ""))
	var topic := str(FEATURES.get(id, _observation(site)))
	var record := "%s · %s" % [location, kind + " miras"]
	if not year.is_empty():
		record += " · UNESCO liste yılı " + year
	return "%s\n\n%s\n\nİnceleme notu\n%s" % [record, start, topic]


static func _observation(site: Dictionary) -> String:
	var profile := str(site.get("model_profili", ""))
	if profile in ["kaya", "dag", "kiyi", "orman", "gol", "fosil"] or site.get("tur", "") == "Doğal":
		return "Yer şekillerini, suyu ve bitki örtüsünü birlikte incele. Hangi özellikler burada yaşayan canlılara uygun bir ortam sağlıyor? İnsan etkinlikleri bu dengeyi nasıl etkileyebilir?"
	if profile in ["kent", "medina", "saray", "sanayi"]:
		return "Yapıların, sokakların ve açık alanların birbirine göre konumunu incele. Bu düzen, kentte yaşayan insanların işlerini ve günlük yaşamını nasıl kolaylaştırmış olabilir?"
	if profile in ["gotik", "katedral", "kubbe", "minare", "torii", "japon", "tapinak"]:
		return "Yapıya nereden girildiğini, cephede hangi öğelerin tekrar ettiğini ve ışığın nereden geldiğini incele. Yapının kullanımı ile mimari biçimi arasında bir ilişki kur."
	if profile in ["kale", "sur", "sekizgen", "kopru", "demir"]:
		return "Yapının çevresindeki yolları ve doğal engelleri düşün. Neden bu konum seçilmiş olabilir? Günümüzde kullanılan bir yapı ile benzerliklerini karşılaştır."
	return "Önce malzemeyi, biçimi ve çevreyi ayrı ayrı gözlemle. Bu özelliklerden hangisi yapının geçmişte nasıl kullanıldığına ipucu veriyor? Gözlemini galeri fotoğrafları ve UNESCO kaydıyla karşılaştır."
