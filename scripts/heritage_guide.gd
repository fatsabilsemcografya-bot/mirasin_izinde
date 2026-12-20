class_name HeritageGuide
extends RefCounted

# Kurgusal anlatıcılar. Kıyafet ve portre, öğenin yapıldığı dönemi ya da zanaat geleneğini çağrıştırır.
const STYLES := {
	"roma": ["Roma dönemi taş ustası", "Kemerlerin yükü nasıl taşıdığına dikkat et.", "b98d6d", "a44d36"],
	"italya": ["İtalyan arşiv ustası", "Eski bir çizimi bugünkü yapı ile karşılaştır.", "c28f72", "6b4937"],
	"anadolu": ["Anadolu yapı ustası", "Taş işçiliğinde tekrar eden desenleri ara.", "b58360", "3c6b5d"],
	"osmanli": ["Osmanlı kitap sanatçısı", "Yazı, bezeme ve mimari ayrıntıların birlikte nasıl kullanıldığına bak.", "c29473", "754d39"],
	"misir": ["Nil vadisi zanaatkârı", "Taşa işlenen biçimler geçmişteki yaşamı anlamamıza yardım eder.", "aa7649", "d4bd8a"],
	"magrip": ["Mağrip çini ustası", "Tekrar eden desenlerin farklı parçaları nasıl birleştirdiğini incele.", "a97855", "385779"],
	"dogu_afrika": ["Doğu Afrika dokuma ustası", "Kıyı ve iç bölgeler arasındaki yolculukların izlerini ara.", "795238", "608460"],
	"etiyopya": ["Etiyopyalı yazma eser ustası", "El işi desenler, yapılar ve öyküler geçmişten bilgi taşır.", "80543b", "805d88"],
	"hindistan": ["Hint taş kakma ustası", "Mimari yüzeylerde renk ve taşın nasıl bir araya geldiğini incele.", "9c6e50", "976241"],
	"japonya": ["Japon arşiv görevlisi", "Doğal malzemelerle yapılan öğeleri ve yapının çevresini karşılaştır.", "c39172", "4e666d"],
	"cin": ["Çinli harita ustası", "Yapıların ticaret yolları ve yeryüzü şekilleriyle ilişkisini düşün.", "c3956b", "576751"],
	"iran": ["İranlı yazma eser sanatçısı", "Renklerin ve bezemelerin hangi malzemelerden elde edildiğini düşün.", "af805c", "815756"],
	"iberya": ["İberya çini ustası", "Kemer, avlu ve desende farklı kültürel etkileri ara.", "bd916d", "426d70"],
	"fransa": ["Fransız el yazması ustası", "Yapıdaki taş parçalarını ve ışık alan açıklıkları incele.", "c29977", "775744"],
	"britanya": ["Britanyalı arşiv gravürcüsü", "Kent ve peyzajın eski çizimlerle nasıl belgelendiğine dikkat et.", "c5997c", "52676d"],
	"almanya": ["Alman yapı koruma ustası", "Farklı tarihlere ait eklemeleri ve onarım izlerini karşılaştır.", "bc936e", "766239"],
	"and": ["And dokuma ustası", "Dağlık çevrenin tarımı ve yerleşimi nasıl etkilediğini düşün.", "a57653", "935741"],
	"maya": ["Yucatán gözlemcisi", "Yapılarla gökyüzü gözlemleri arasındaki bağı düşün.", "a5754f", "4e7268"],
	"gezgin": ["Saha araştırmacısı", "Mirası incelerken önce gözlemini kaydet, sonra kaynaklarla karşılaştır.", "bb8c6c", "6e6747"],
	"iskandinav": ["Kuzeyli kıyı zanaatkârı", "Kıyının insanların yaşamı ve üretimi için sunduğu olanakları ara.", "c5a077", "58675c"],
}
const BY_COUNTRY := {
	"ITA": "italya", "TUR": "anadolu", "EGY": "misir", "MAR": "magrip", "DZA": "magrip",
	"KEN": "dogu_afrika", "TZA": "dogu_afrika", "ETH": "etiyopya", "IND": "hindistan",
	"JPN": "japonya", "CHN": "cin", "IRN": "iran", "ESP": "iberya", "FRA": "fransa",
	"GBR": "britanya", "DEU": "almanya", "PER": "and", "MEX": "maya", "NOR": "iskandinav",
}
const ROMAN_SITES := ["kolezyum", "pompeii", "segovia", "unesco_164", "unesco_344", "unesco_430", "unesco_191", "unesco_193", "unesco_194", "unesco_1018", "unesco_1519"]
const FIGURES := {
	"gaudi": "gaudi",
	"suryavarman_2": "suryavarman_2",
	"ikeda_terumasa": "ikeda_terumasa",
	"qin_shi_huang": "qin_shi_huang",
	"sah_cihan": "sah_cihan",
	"haritat_4": "haritat_4",
	"aziz_aubert": "aziz_aubert",
	"perikles": "perikles",
	"halet_cambel": "halet_cambel",
	"mimar_sinan": "sinan", "evliya_celebi": "evliya_celebi", "vespasianus": "vespasianus",
	"imhotep": "imhotep", "galileo": "galileo", "genc_plinius": "genc_plinius", "pachacutec": "pachacutec",
	"maya_gokbilimci": "maya", "brunelleschi": "brunelleschi", "marco_polo": "marco_polo",
	"leonardo": "leonardo", "trullo_ustasi": "italya", "muhammed_1": "muhammed_1",
	"abdurrahman_1": "abdurrahman_1", "su_muhendisi": "roma", "haci_martin": "iberya",
	"kolomb": "kolomb", "el_greco": "el_greco", "edvard_grieg": "edvard_grieg",
	"horacio_quiroga": "horacio_quiroga", "yohani_lauwo": "yohani_lauwo", "jorn_utzon": "jorn_utzon",
}


static func style_for(site: Dictionary) -> String:
	var id := str(site.get("id", ""))
	if ROMAN_SITES.has(id):
		return "roma"
	if str(site.get("tur", "")) == "Doğal":
		return "iskandinav" if site.get("ulke_kodu", "") == "NOR" else "gezgin"
	return str(BY_COUNTRY.get(str(site.get("ulke_kodu", "")), "gezgin"))


static func fictional(site: Dictionary) -> Dictionary:
	if site.is_empty():
		return {}
	var style := style_for(site)
	var values: Array = STYLES[style]
	var introduction := "Bu durakta sana eşlik eden kurgusal anlatıcıyım. %s" % values[1]
	return {
		"id": "anlatici_" + str(site["id"]), "miras_id": site["id"], "ulke_kodu": site["ulke_kodu"],
		"ad": values[0], "tanitim": introduction, "oyku": introduction, "kisi_turu": "kurgusal",
		"gorsel": "res://assets/kisiler/portreler/" + style + ".webp", "ten": "#" + values[2],
		"kiyafet": "#" + values[3], "sac": "#423129", "uzun_giysi": "hayır" if style in ["gezgin", "iskandinav"] else "evet",
		"sapka_bicimi": "bere" if style in ["iskandinav", "dogu_afrika"] else "sarik",
		"sapka": "#cbb88a" if style in ["anadolu", "osmanli", "hindistan", "dogu_afrika", "iskandinav"] else "",
	}


static func image(person: Dictionary) -> Texture2D:
	var site := ContentDB.get_site(str(person.get("miras_id", "")))
	var style := str(FIGURES.get(str(person.get("id", "")), style_for(site)))
	return ContentDB.load_image("res://assets/kisiler/portreler/" + style + ".webp")
