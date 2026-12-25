# Mirasın İzinde — Godot projesi

> Bu klasördeki kod dosyalarının ilk hâli yapay zekâ (Claude, Anthropic) desteğiyle oluşturuldu.
> Her `.gd` dosyasının ilk satırında bu not yazıyor. Değiştirdiğiniz yerleri tasarım defterine yazın.

## Açmak için

1. Godot 4.7 sürümünü indirin (bu sürüm Godot 4.7.1 ile denendi): https://godotengine.org/download (Standart sürüm, .NET değil).
2. Godot'yu açın → **İçe Aktar** → bu klasördeki `project.godot` dosyasını seçin.
3. Sağ üstteki ▶ (F5) ile oyunu çalıştırın. Önce pusulalı açılış ekranı, ardından giriş ekranı açılır.

## Hızlı açılış ve hata düzeltmeleri (17 Aralık 2026)

- **Açılış ekranı (`scenes/boot/`)**: Oyun artık önce çok hafif bir ekranla açılır (dönen pusula, ilerleme çubuğu ve rastgele bir miras alanından "Biliyor muydun?" kartı). Ağır giriş sahnesi bu sırada arka planda yüklenir; pencere donmaz.
- **Sahne geçişleri (`autoload/gecis.gd`, adı `Gecis`)**: Bütün düğmeler sahneyi `Gecis.git("res://...tscn")` ile açar. Sahne ayrı bir iş parçacığında yüklenir; oyuncunun büyük olasılıkla gideceği sonraki sahneler (ör. yolculuk ekranındayken 3D keşif) önceden sessizce hazırlanır. Yeni sahne eklerseniz `gecis.gd` içindeki `SONRAKI` listesine yazın.
- **Harita önbelleği**: 2 MB'lık `world_countries.geojson` ilk açılışta çözülüp bilgisayara (`user://harita_onbellegi.bin`) kaydedilir; sonraki açılışlarda yaklaşık 8 kat hızlı okunur. GeoJSON'u değiştirirseniz önbellek kendiliğinden yenilenir.
- **8K dünya haritası** artık sahneyi bekletmez: önce küçük harita görünür, büyük resim arka planda yüklenince harita keskinleşir (`WorldMap` → `atlas_hd_path`).
- **Godot'ta ilk açılıştaki kırmızı hatalar** ("Parse Error", "Failed loading resource ... .ttf") düzeltildi: yazı tipleri artık `preload` ile değil, gerektiğinde yükleniyor (`JournalTheme.BODY / EMPHASIS / TITLE`).
- **"Yolculuğa başla" düğmesi** pasaport ekranında hiç çalışmıyordu (sahnede kalıcı olarak "kapalı" ayarlıydı). Artık her zaman tıklanır; ad/kod eksikse pencere neyin eksik olduğunu söyler. Kod kutusunda Enter da çalışır.
- Proje bir zip'ten veya yeni bir klasöre kopyalanarak **ilk kez** açıldığında Godot bütün resimleri ve 3D modelleri içe aktarır (bir kez, birkaç dakika sürebilir). Bu normaldir; ikinci açılış hızlıdır. `.godot` klasörünü silmeyin.

## Oyunun akışı (Aralık 2026 güncellemesi)

Giriş ekranı (keşif masası) → Gezgin Pasaportu → **Oda** →
duvardaki **Dünya Haritası**'ndan önce kıta, sonra ülke → **Duvar Takvimi**'nden gidiş günü ve gezi süresi →
**Dolap ve Bavul** (ızgara envanter) → "Seyahat Aracı Seç" → bavulun **mevsim puanı** →
**sıralama sorusu** → açılan **ulaşım aracı** ile **yolculuk** → varış özeti → **Birinci şahıs 3D keşif** (gidilen ülkede kendi gözünle yürürsün; geldiğin araca göre havalimanında, sınır kapısında, garda veya limanda başlarsın; Rehber Ada ülke sorularını sorar; her miras alanının 3D modeli vardır ve orada tarihî bir karşılama karakteri bekler, yaklaşınca konuşma balonunda kim olduğunu ve öyküsünü anlatır, E ile konuşunca alanı anlatıp soruları sorar; doğru cevapla sıradaki alanın kilidi açılır) → odaya dönüş.
Eski üstten bakışlı **Keşif Haritası** de duruyor: `settings.json` → `heritage_rules` → `"view": "harita"` yazılırsa o açılır.
Sağ üstteki **Para / Puan** barı oda ve sonraki bütün ekranlarda görünür.

## Şu an neler var

| Dosya | Ne işe yarar |
| --- | --- |
| `scenes/intro/` | Giriş ekranı: başlık, düğmeler, "Nasıl Oynanır?". ImageGen ile üretilen ceviz keşif masası görseli 3B sahnede sergilenir. |
| `scenes/character/` | Gezgin Pasaportu: görünüş, takma ad, katılımcı kodu |
| `scenes/home/` | **Oda**: duvarda dünya haritası ve takvim, dolap, bavul, kapı, sol üstte "Yolculuk Planı" |
| `scenes/country_select/` | **Kıta atlası** ve **ülke haritası**: 4096 × 2048 harita zemini, kıta ve ülke etiketleri, kıta içi arama |
| `scenes/calendar/` | **Duvar takvimi**: ayları çevirme, gidiş günü, gezi süresi (7/14/21 gün), dönüş tarihi |
| `scenes/wardrobe/` | **Dolap + Bavul**: kare kare ızgara envanter, ağırlık sınırı, "Seyahat Aracı Seç", mevsim puanı penceresi |
| `scenes/transport/` | **Ulaşım aracı**: coğrafya sıralama sorusu; doğru oranına göre araçların kilidi açılır, bilet parası düşer |
| `scenes/travel/` | **Yolculuk**: seçilen 3B araç işareti, haritada Türkiye'den varış noktasına ilerler. Çizgi yolculuğu şematik olarak gösterir. Varışta özet ve puanlar gösterilir |
| `scenes/explore/` | **Birinci şahıs 3D keşif** (varsayılan): WASD + fare, koşma, zıplama, pusula, hedefin üstünde ışık sütunu, T ile hızlı gidiş, miras alanı modelleri, bilgi panoları, konuşma balonları, rehber ve sorular |
| `scenes/explore/player.tscn`, `player.gd` | Birinci şahıs oyuncu (videodaki yapı: CharacterBody3D, kapsül, Head, Camera3D) |
| `scripts/landmarks.gd` | **Miras alanı 3D modelleri**: Kolezyum, Pisa, Floransa, Venedik, Pompeii, Alberobello, Milano (İtalya) ve Segovia, Toledo, Kurtuba, Sevilla, Alhambra, Sagrada Família, Santiago (İspanya); giriş yapıları (havalimanı, sınır kapısı, gar, liman). Diğer 17 alanın minyatürlerini `scripts/landmark_regions.gd` kurar. Yeni eklenen bir alan için model bulunamazsa genel anıt gösterilir |
| `scripts/speech_bubble.gd` | Karakterin başının üstündeki konuşma balonu (harf harf yazılır) |
| `scenes/heritage/` | **Keşif Haritası** (üstten bakış; `view: "harita"` ile açılır): gidilen ülkenin haritası, araca göre giriş yeri, yürüyen gezgin, fotoğraflı miras iğneleri, rehberle diyalog, ülke ve miras soruları, ödül ve kilit açma |
| `scripts/person_art.gd` | Gezgin, rehber ve tarihî kişilerin çizimi (sarık, taç, bere, miğfer, sakal, uzun giysi; yer tutucu) |
| `scripts/explore_world_3d.gd` | **3D Keşif dünyası**: ülkeleri GeoJSON'dan kabartma arazi olarak kurar, dalgalı deniz, ağaçlar, ışık, kamera, miras panoları |
| `scripts/chibi_3d.gd` | 3D karakterler: `assets/modeller/` içindeki hazır modeli (Kenney Mini Characters, KayKit Adventurers; CC0) yükler, boyunu ayarlar, durma/yürüme animasyonunu oynatır. Model yoksa Godot şekilleriyle basit karakter çizer |
| `scripts/tilted_ground.gd` | Eski 2.5D (eğik harita) görünümü; artık kullanılmıyor |
| `scripts/dialogue_box.gd` | Alttaki konuşma kutusu: harf harf yazı, cevap şıkları (1-4 tuşları da çalışır) |
| `scenes/credits/` | **Görsel Kaynakları**: oyundaki bütün fotoğraf ve simgelerin yazar/lisans listesi (giriş ekranından açılır) |
| `assets/` | Resimler: `miras/` (miras alanı fotoğrafları), `items/` (kıyafet ve eşya fotoğrafları, arka planı silinmiş), `vehicles/` (araç simgeleri), `ui/`. Lisans listesi: `KAYNAKLAR_VE_LISANSLAR.md` |
| `araclar/miras_gorselleri.py` | Commons'tan fotoğraf indirir, yazar ve lisansı CSV'ye yazar, lisans listesini yeniler |
| `autoload/hud.tscn` | Sağ üstteki para ve puan barı (her sahnenin üstünde) |
| `scripts/world_map.gd` | GeoJSON'dan ülkeleri çizen harita parçası (odada küçük, harita ekranında büyük kullanılır) |
| `scripts/inventory_grid.gd` | Dolap ve bavul ızgarası |
| `scripts/season.gd` | Enlem + ay → mevsim; bavul puanı ve yarım küre hatası |
| `scripts/room_art.gd`, `calendar_icon.gd` | Eski oda ve takvim çizimleri. Etkin 3B dekor `scripts/prop_stage.gd` içinde kurulur. |
| `autoload/game_state.gd` | Oyun boyunca hatırlanan bilgiler (ülke, tarih, bavul, para, puanlar) |
| `autoload/save_manager.gd` | "Devam Et" için kaydetme ve yükleme |
| `autoload/content_db.gd` | `data/` klasöründeki dosyaları okur ve hatalı satırları bildirir |
| `scenes/continent_select/` | Kıta seçimi. Ardından ülke haritası açılır. |
| `scenes/month_select/` | Eski ay seçimi. Güncel akış, takvimi kullanır. |

## Öğrencilerin düzenleyeceği dosyalar (`data/` klasörü)

Kod değiştirmeden içerik değiştirmek için bu dosyaları Not Defteri veya VS Code ile açın. Her dosyanın başındaki `_aciklama` satırı alanları anlatır. Virgül ve tırnakları silmemeye dikkat edin; bozuk dosyada oyun çökmez ama Godot'nun **Çıktı** panelinde hata yazar.

| Dosya | İçinde ne var |
| --- | --- |
| `items.json` | Dolaptaki eşyalar: ad, ızgarada kapladığı kare (`size`), kg, mevsim etiketleri (`tags`), renk, resim (`icon`). **Şu anki 19 eşya örnektir.** |
| `packing_rules.json` | Hangi ay hangi mevsim (kuzey yarım küre), tropikal/kutup sınırı, hangi etiket hangi mevsimde doğru, puanlar |
| `questions.json` | Sıralama soruları. Kartları **doğru sırayla** yazın, oyun karıştırır. `countries` doluysa soru yalnız o ülkelere gidilirken sorulur (ör. `["ITA"]`), boşsa kıta kuralına göre. **10 örnek soru var, ekip doğrulamalı.** |
| `vehicles.json` | Ulaşım araçları: kaç doğruda açılır (`min_ratio`), kaç gün sürer, bilet parası, ek puan, ülkede nereden girilir (`giris`: havalimani / sinir_kapisi / gar / liman) |
| `ulke_sorulari.csv` | 17 ülke için 102 soru. Her görüşmede coğrafya, tanınmış kişiler ve genel ülke bilgisi içeren dört soru seçilir. |
| `kisiler.csv` | Miras alanlarında soruları soran, ülkeyle / alanla özdeşleşmiş kişiler: ad, unvan, tanıtım cümlesi, görünüş renkleri (**18 örnek**, ekip doğrulamalı) |
| `giris_noktalari.csv` | Her ülkenin havalimanı, sınır kapısı, garı, limanı: ad, enlem, boylam (**örnek**, 55 satır) |
| `settings.json` | Başlangıç parası, seçilebilecek ülkeler (`enabled_countries`), takvim yılı, gezi süreleri, bavul ve dolap ızgara boyutu, ağırlık sınırı, harita renkleri |
| `texts.json` | Oyundaki uzun metinler (ipuçları, bavul sonucu, yarım küre uyarısı…) |
| `world_countries.geojson` | Ülke sınırları (Natural Earth 1:10m, yaklaşık 1 km sadeleştirme, kamu malı). Ülke adları Türkçe. |
| `continents.json` | Kıta adları |
| `miras_alanlari.csv` | **Miras listesi**: her satır bir miras alanı (ülke kodu, ad, şehir, **enlem/boylam**, tür, UNESCO yılı, kısa bilgi, fotoğraf ve lisansı). Excel'de açılır. Satır sırası = haritada açılma sırası. **Listede 126 alan bulunur.** `ogrenci_kaynagi` alanı Excel dosyasını, sayfasını ve satırını gösterir. |
| `miras_sorulari.csv` | **Dedektif soruları**: her satır bir soru (`miras_id`, soru, doğru cevap, 1-3 yanlış şık, açıklama). Öğrenci listesinden eklenen her yeni durakta en az bir soru bulunur. |
| `gorsel_kaynaklari.csv` | Miras fotoğrafları dışındaki resimlerin (simgeler, harita) kaynak ve lisansı |

## Coğrafi yerleşim ve 3B tasarım

- Dünya haritasındaki işaretler ile birinci şahıs keşifteki anıt merkezleri, `data/miras_alanlari.csv` içindeki aynı boylam ve enlemi kullanır. Ülkeler Natural Earth sınırlarıyla minyatür ölçekte çizilir. Boğaz, ada ve yarımada gibi küçük kıyı ayrıntılarının veri setinde eksik olduğu noktalara oyun zemini eklenir. Giriş dekoru, anıtla çakıştığında bir oyun birimi olarak yakındaki alana taşınabilir.
- UNESCO alan kayıtları CSV içindeki `unesco_no` sütunuyla eşleşir. UNESCO’nun yayımladığı yer işareti oyundaki temsil noktasıyla eşleştiğinde koordinatlar o kayıttan alınmıştır. Seri ve geniş alanlarda işaret, oyunda gösterilen yapıyı veya yerleşimi temsil eder. Örneğin İstanbul için Ayasofya, Barselona için Sagrada Família, Gize için Büyük Piramit kullanılır. Minyatürlerin biçimleri ve ölçüleri eğitim amaçlı sadeleştirilmiştir. [UNESCO Dünya Mirası Listesi](https://whc.unesco.org/en/list/)
- Modeller Godot ilkel ağlarını ve sabit çarpışma şekillerini kullanır. Ülke yüzeyi `SurfaceTool` ile, ağaçlar `MultiMesh` ile oluşturulur. Proje tarayıcıda WebGL 2 kullanılan GL Compatibility işleyicisiyle çalışır. [CollisionShape3D](https://docs.godotengine.org/en/stable/classes/class_collisionshape3d.html) · [SurfaceTool](https://docs.godotengine.org/en/stable/classes/class_surfacetool.html) · [MultiMesh](https://docs.godotengine.org/en/stable/classes/class_multimesh.html) · [Web dışa aktarma](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)

Yeni soruların konuları için alan kayıtları, ülke coğrafyası ve biyografi kaynakları kullanılır. Soruların cevap gerekçeleri ilgili CSV dosyalarında bulunur. [UNESCO Dünya Mirası](https://whc.unesco.org/en/list/) · [Britannica, Countries of the World](https://www.britannica.com/topic/list-of-countries-1993160) · [Nobel Edebiyat Ödülleri](https://www.nobelprize.org/prizes/lists/all-nobel-prizes-in-literature/) · [Olympics, Cathy Freeman](https://www.olympics.com/en/athletes/cathy-freeman)

### Öğrenci miras listeleri

Avrupa, Afrika ve Asya Excel dosyalarında 15 ülkeye ait 105 satır vardır. Kenya Dağı Millî Parkı'nın tekrarı birleştirildikten sonra 104 farklı alan kalır. Oyunda zaten bulunan dokuz alan mevcut kimlikleri, fotoğrafları ve ilerleme kayıtlarıyla eşleştirildi. Diğer 95 alan yeni durak olarak eklendi. Daha önceki duraklar mevcut gezi sırasında durur.

Yeni durakların koordinatları UNESCO kayıtlarının Haritalar bölümünden gelir. Çok bileşenli alanlarda haritaya bir temsil noktası eklenir. Yeni alanlar temsili 3B maketler kullanır. Yakın alanlarda model çakışmasını önlemek için ülke ölçeği büyüyebilir. [UNESCO Dünya Mirası Listesi](https://whc.unesco.org/en/list/)

Yeni eklenen ülkelerin havalimanı konumları OurAirports kayıtlarına dayanır. [OurAirports verisi](https://ourairports.com/data/)

### Brackeys 3B eğitiminden uygulananlar

- **Greyboxing, sahne iş akışı ve çarpışma** bölümleri Roma meydanının düzeninde kullanıldı. Meydanın ölçüleri yürüyüşle kontrol edilir. `scenes/explore/props/rome_townhouse.tscn` modeli ve statik çarpışmasıyla birlikte yeniden kullanılabilir. Hızlı geçişte oyuncu kapsülünün sığdığı kara noktası aranır. [Greyboxing, 6:13](https://www.youtube.com/watch?v=ke5KpqcoiIU&t=373s) · [Sahneler, 26:53](https://www.youtube.com/watch?v=ke5KpqcoiIU&t=1613s) · [Çarpışma, 30:53](https://www.youtube.com/watch?v=ke5KpqcoiIU&t=1853s) · [Brackeys örnek projesi](https://github.com/Brackeys/3d-game-in-godot)
- **Arazi ve bitki örtüsü** yorumları doğrultusunda ağaçlar durakların yürüyerek görülebilen çevresinde de kümelenir. Miras yapılarının alanı açık tutulur. [Arazi, 9:31](https://www.youtube.com/watch?v=ke5KpqcoiIU&t=571s) · [Arazi ve bitki örtüsü yorumu](https://www.youtube.com/watch?v=ke5KpqcoiIU&lc=UgwmMvWZDJN1QY_Jk6B4AaABAg)
- **Kamera ve oynanabilirlik.** Duraklatma menüsünden görüş açısı değişebilir. Hareket sorunu bildiren yorumlar için oyuncu kapsülü, yürüme yüzeyi ve iniş noktaları mevcut proje ayarlarında kontrol edilir. [Kamera, 47:18](https://www.youtube.com/watch?v=ke5KpqcoiIU&t=2838s) · [Hareket yorumu](https://www.youtube.com/watch?v=ke5KpqcoiIU&lc=UgyPknzPPoK27naAN294AaABAg)

## Oyunun kuralları (şimdilik; ekip değiştirebilir)

- **Ülkeler:** `settings.json` → `enabled_countries` boş olduğu için bütün ülkeler seçilebilir. Ülkeler belirlenince kodlarını yazın, ör. `["ITA", "JPN", "EGY", "PER"]`. Kodlar `world_countries.geojson` içindeki `id` alanıdır. Listede olmayan ülkeler haritada gri görünür ve seçilemez.
- **Mevsim:** Ülkenin etiket noktasının enlemine bakılır. Enlemi 23,44°'den küçükse "tropikal", 66,56°'den büyükse "kutup"; arada ise kuzey yarım kürede `northern_months` listesi, güney yarım kürede tersi kullanılır. Rusya, Brezilya, ABD gibi büyük ülkelerde iklim bölgeden bölgeye değişir; ileride ülke yerine şehir seçmek bu sorunu çözer.
- **Bavul puanı:** gidilen yerin mevsimine uyan her eşya +10, uymayan her eşya −5. En az 4 eşya varsa ve hepsi uyuyorsa +20 ek puan. Puan "Hazırlık" puanına yazılır.
- **Yarım küre hatası:** uymayan eşyaların çoğu tam ters mevsimin eşyasıysa (ör. Temmuz'da Avustralya'ya şort ve sandalet) oyuncuya uyarı çıkar ve kayda `hemisphere_error` olarak yazılır. Araştırmada ayrı değişken olarak kullanılabilir.
- **Sıralama sorusu:** doğru yerdeki kart sayısı / kart sayısı = oran. Oran araçların `min_ratio` değerine ulaşınca araç açılır. Soru her yolculukta bir kez cevaplanır; sahneden çıkıp girmek soruyu değiştirmez. Oran × 100 + aracın ek puanı "Planlama" puanına yazılır.
- **Para:** yeni oyunda 1000. Bilet parası araca göre düşer. Hiçbir açık araca para yetmezse en ucuz bilet hediye edilir.
- **Bavul:** hem yer (ızgara) hem ağırlık sınırı (10 kg) var.

## Kontroller

- **Harita:** ülkeye tıkla = seç. Fare tekerleği = yakınlaştır. Basılı tutup sürükle = kaydır. Sağ üstte +, −, ◎ düğmeleri. Alttaki kutuya ülke adı yazıp "Ara".
- **Dolap/Bavul:** eşyaya sol tık = al; boş yere sol tık = bırak (yeşil gölge sığar, kırmızı sığmaz). Taşırken sağ tık veya **R** = döndür. **Esc** veya ızgaranın dışına tıklamak = eşyayı geri koy. Eşyaya sağ tık = öbür tarafa hızlıca taşı.
- **Birinci şahıs keşif:** oyunun içine tıkla (fare oyuna bağlanır). **WASD** / ok tuşları = yürü, **fare** = etrafa bak, **Shift** = koş, **Boşluk** = zıpla, **E** = yakındaki kişiyle konuş, **T** = sıradaki hedefe hızlı git, **Esc** = duraklat menüsü (fare hassasiyeti, ters bakış, kamera sallanması, gölgeler, odaya dönüş). Tuşlar Proje Ayarları → Input Map'ten değiştirilebilir. Konuşmada tıkla veya Boşluk = devam; şıklar için tıkla veya **1-4**.
- **Logo, açılış ve yükleme şeridi**: logo `assets/ui/logo_madalyon.png`, açılış resmi `assets/ui/acilis.png`, simge `icon.png`. Yükleme çubuğu `scripts/serit_cubuk.gd` içindedir; tarayıcıda oyun inerken görünen aynı şerit `export_presets.cfg` → `html/head_include` kısmındadır. Hepsi `araclar/logo_ve_serit_uret.py` ile yeniden üretilebilir.
- **Hazırlık odası**: arka plan tek bir resimdir (`assets/ui/oda.jpg`). `oda_maske.png` hangi pikselin hangi eşya olduğunu söyler; sıradaki adımın eşyası bununla parlar (`oda_isik.gdshader`). Adımlar ve yönergeler `scenes/home/home.gd` içindeki `ADIMLAR` listesindedir.
- **Telefon ve tablet (`autoload/dokunmatik.gd`, adı `Dokunmatik`)**: aygıtın türü açılışta bir kez belirlenir. Dokunmatik düzen yalnız telefon ve tablette açılır; bilgisayarda (dokunmatik ekranlı Windows dizüstü dahil) hiç görünmez. Yazı kutusuna dokununca oyunun kendi Türkçe klavyesi açılır (`scripts/ekran_klavyesi.gd`). Keşifte sol alttaki çubuk = yürü (sonuna kadar itince koş), ekranı sürükle = etrafa bak, altın düğme = konuş / keşfet / bilet al (`scripts/dokunmatik_kumanda.gd`). Bavulda eşya parmakla sürüklenir. Yeni metin yazarken tuş adı geçiyorsa `Dokunmatik.metin("bilgisayar metni", "dokunmatik metni")` kullanın; fareyi kilitlemek için `Dokunmatik.fareyi_yakala()` çağırın.
- **Keşif Haritası (eski görünüm):** ok tuşları / WASD = yürü; haritaya tıkla = oraya yürü; fotoğraflı iğneye tıkla = oraya yürü ve konuş. **E** veya **Boşluk** = yakındaki rehberle / alanla konuş. Konuşmada tıkla veya Boşluk = devam; şıkları tıkla veya **1-4** tuşlarına bas.

## Giriş ekranında ekibin karar vereceği şeyler

Editörde `intro.tscn`'yi açın, soldaki listeden bir öğeye tıklayın, sağdaki **Inspector** panelinden değiştirin.

- [ ] **Alt başlık:** şu an "Bavulunu hazırla, dünyanın mirasını keşfet". Kendi cümlenizi yazın (`Subtitle` → Text).
- [ ] **Arka plan:** `scripts/prop_stage.gd`, `assets/ui/kesif_masasi.jpg` adlı masa görselini ve 3B ön planı oluşturur.
- [ ] **Başlık yazı tipi ve rengi:** `Title` → Theme Overrides.
- [ ] **"Nasıl Oynanır?" metni:** `HowToPanel/Margin/Box/HowToText` → Text. İçindeki maddeler yolculuk ve keşif kontrollerini açıklar.
- [ ] **Müzik veya ses:** `assets/` klasörüne koyup bir `AudioStreamPlayer` ekleyebilirsiniz (lisansını not edin).
- [ ] **Katılımcı kodu nerede girilecek?** Araştırma için her öğrencinin anonim bir kodu (ör. A07) olmalı; isim yazılmaz. Giriş ekranında mı, karakter oluşturmada mı, yoksa öğretmenin açtığı ayrı bir ekranda mı sorulacağına karar verin.

Kodu değiştirmeden ayarlanabilenler: `Intro` öğesine tıklayınca Inspector'da **New Game Scene** (Yeni Yolculuk'un açacağı sahne) ve **Fade In Seconds** (menünün belirme süresi) görünür.

## Gezgin Pasaportu'nda ekibin karar vereceği şeyler

- [ ] **Avatar çizimi:** ten, saç ve kıyafet seçimlerini canlı 3B modelde gösterir. Portre, `scripts/prop_stage.gd` içindeki 3B sahnede seçilen renkleri önizler. İsterseniz saç modeli, gözlük, şapka gibi yeni parçalar ekleyin.
- [ ] **Renk seçenekleri:** `Character` öğesine tıklayın → Inspector'da **Skin Colors**, **Hair Colors**, **Outfit Colors** listeleri. Renk ekleyip silmek için kod gerekmez.
- [ ] **Pasaport görünümü:** lacivert ve altın renkli. Rengini `Passport` → Theme Overrides → Styles → Panel içinden değiştirin. Gerçek bir ülkenin pasaportunu, armasını veya logosunu kopyalamayın; kendi tasarımınızı yapın.
- [ ] **Gezgin profili soruları:** proje dosyasında 3 "gezgin profili" sorusunun pasaporta gömülmesi (ön-tanı) önerilmişti. Soruları siz yazarsanız bu ekrana ikinci bir sayfa olarak eklenebilir.
- [ ] **Katılımcı kodu burada mı kalsın?** Şu an pasaportta soruluyor ve 2–6 büyük harf/rakam kabul ediyor (ör. A07). Kod biçimini danışman öğretmenle birlikte belirleyin.
- [ ] **Damgalar:** şu an "Henüz damga yok" yazıyor. Damga resimlerini siz çizeceksiniz; miras alanı sahneleri yapılınca burada görünecekler.

## Oda, harita, takvim ve bavulda ekibin karar vereceği şeyler

- [ ] **Oda çizimi:** `home.tscn` → `RoomArt` öğesine tıklayın → Inspector → **Background Texture**'a kendi oda resminizi sürükleyin. Dolap, bavul, kapı, harita ve takvim (`Hotspots` içindeki düğmeler) yerlerinde kalır; fareyle sürükleyip resminize göre ayarlayın. Resimli olmaları için `TextureButton` ile değiştirebilirsiniz.
- [ ] **Duvar takvimi resmi:** `calendar.tscn` → `Page/Margin/Box/Picture` (şimdilik mavi kutu). Odadaki küçük takvim için `Hotspots/Calendar/Icon` → **Page Texture**.
- [ ] **Harita renkleri:** `settings.json` → `map_colors` (7 renk). Deniz, seçili ülke, üstüne gelinen ülke renkleri: harita öğesine tıklayın → Inspector (**Ocean Color**, **Selected Color**, **Hover Color**).
- [ ] **Hangi ülkeler oyunda olacak?** `enabled_countries` listesi (yukarıda).
- [ ] **Eşya listesi ve resimleri:** `items.json`. Resimleri `assets/items/` klasörüne koyup `icon` alanına yolunu yazın, ör. `"icon": "res://assets/items/mont.png"`. Resim, eşyanın kapladığı kutuya sığdırılır.
- [ ] **Mevsim etiketleri doğru mu?** Ör. yağmurluk ilkbahar ve sonbaharda mı, tropikalde mi işe yarar? Kararınızı tasarım defterine gerekçesiyle yazın.
- [ ] **Ağırlık ve yer sınırı:** `max_weight`, `suitcase_grid`. Proje dosyasındaki "uzun gezi daha ağır bavul ister" fikri için gün sayısıyla ilişkiyi siz kurun.
- [ ] **İklim Kartı verisi:** şehirlerin aylık sıcaklık ve yağış değerleri resmî kaynaklardan (ör. meteoroloji kurumları) alınıp kaynağıyla birlikte `data/climate.json`'a yazılacak. Uydurma değer yazılmaz. Şimdilik bavul ekranında sadece "İpucu: yarım küre" düğmesi var.
- [ ] **Sorular:** `questions.json` içindeki örnek soruların bilgilerini bir kaynaktan doğrulayın; kendi sorularınızı yazın. Belli bir kıtaya özel soru için `continents` alanına kıta id'si yazın.
- [ ] **Araçlar:** gün, bilet parası, ek puan ve "kaç doğruda açılır" değerleri örnektir. Karbon ayak izi çubuğu fikri için araçlara `bonus` ve `note` alanı hazır.
- [ ] **Para nerede kazanılacak?** Şimdilik para sadece harcanıyor. Miras alanında doğru cevapla para kazanmak gibi bir kural siz belirleyin.

## Önemli: Godot editörü

Bu güncellemede `project.godot` dosyasına `Hud` (para/puan barı) eklendi ve `ContentDB` en üste alındı. Godot açıksa **Proje → Projeyi Yeniden Yükle** (Project → Reload Current Project) yapın. Yapmazsanız editör eski ayarı geri yazabilir. **Proje Ayarları → Otomatik Yükleme / Autoload** sekmesinde sırasıyla `ContentDB`, `GameState`, `SaveManager`, `Hud`, `Gecis` olmalı (sıra önemli: GameState açılırken ContentDB'den başlangıç parasını okur).

Oyunu ileride Windows için dışa aktarırken **Dışa Aktar → Kaynaklar** sekmesindeki "kaynak olmayan dosyaları dışa aktarma filtresi" kutusuna (İngilizce: *Filters to export non-resource files/folders*) `data/*.json, data/*.geojson, data/*.csv` yazın. Yoksa dışa aktarılan oyun eşyaları ve haritayı bulamaz.

## Takvimde mevsim yazılmıyor (bilerek)

Takvim ekranında ve bavul ekranında mevsim adı yazılmaz. Temmuz Türkiye'de yaz, Avustralya'da kış; bunu oyuncunun düşünmesi oyunun öğrenme hedeflerinden biri. Mevsim sadece bavul kontrolünden **sonra**, geri bildirim olarak gösterilir. Bunu değiştirmek isterseniz kararı ve gerekçesini tasarım defterine yazın.

## Görseller ve miras listesi (Aralık 2026)

Fotoğrafların ve simgelerin serbest lisans bilgileri ile ImageGen illüstrasyonunun üretim bilgisi kayıtlıdır. Yarışmada jüri sorarsa `assets/KAYNAKLAR_VE_LISANSLAR.md` dosyasını ve oyundaki **Görsel Kaynakları** ekranını gösterin.

- **Miras alanı fotoğrafları:** Wikimedia Commons'tan, 31 tane (CC0, CC BY, CC BY-SA). Her fotoğrafın altında yazar ve lisans yazar; CC BY ve CC BY-SA bunu zorunlu tutar, bu satırı silmeyin.
- **Kıyafet ve eşya fotoğrafları:** 19 eşyanın hepsi Wikimedia Commons'tan gerçek fotoğraf (CC0, kamu malı, CC BY, CC BY-SA). Arka planları silindi; bu bir "değişiklik" olarak kaynak listesine yazıldı. Dolapta fotoğraf kutuya sığmazsa 90° döndürülerek gösterilir. Kendi çektiğiniz fotoğrafı koymak için `assets/items/<id>.png` dosyasını değiştirin ve `gorsel_kaynaklari.csv`'deki satırını "yazar: Mirasın İzinde ekibi" diye güncelleyin.
- **Araç modelleri:** `scripts/travel_models.gd` feribot, yolcu uçağı, otobüs, tren ve hızlı tren modellerini üretir. Seçim, yolculuk ve varış sahneleri bu modelleri kullanır. Eski OpenMoji simgelerinin lisans bilgisi kaynak listesinde yer alır.
- **Dünya haritasında altın noktalar:** miras listesinde yer alan alanların enlem ve boylamlarını gösterir. Noktanın üstüne gelince alanın adı görünür.

### Keşif Haritası nasıl işliyor?

1. Yolculuk bitince gidilen ülkenin haritası açılır. Oyuncu, **geldiği araca göre** başlar: uçak → havalimanı, otobüs → sınır kapısı, tren / hızlı tren → gar, gemi → liman (`vehicles.json` → `giris`, yerler `giris_noktalari.csv`'de). Ülkede o türden yer yoksa (Japonya ve Avustralya'da kara sınırı yok) oyun en yakın seçeneği kullanır ve rehber nedenini söyler.
2. Giriş yerinde **Rehber Ada** bekler (adı `settings.json` → `heritage_rules` → `guide_name`). Konuşma alttaki kutuda harf harf yazılır; tıklayınca veya Boşluk'a basınca devam eder. Rehber önce **ülke sorularını** (`ulke_sorulari.csv`) sorar; cevaplar şık düğmesiyle veya 1-4 tuşlarıyla verilir.
3. Ülke soruları geçilince ilk miras alanının kilidi açılır. Gezgin **ok tuşları / WASD** ile veya haritaya tıklanarak yürütülür; fotoğraflı iğneye tıklamak oraya yürütür. Alanın yanına gelince **E** veya **Boşluk** ile konuşulur.
4. Alanda rehber fotoğrafı gösterir (sağ üstte, yazar ve lisansla) ve oradaki **kişiyi** tanıtır (`kisiler.csv`, ör. Ayasofya'da Mimar Sinan, Kolezyum'da Vespasianus). Kişi kendini tanıtır, `kisa_bilgi`'yi cümle cümle anlatır ve **dedektif sorularını** diyalogla sorar. Kişisi yazılmamış alanda soruları Rehber Ada sorar. `miras_id`'si boş bir kişi yazılırsa ülke sorularını girişte o sorar.
5. Görünüm **3D**: gidilen ülke yeşil kabartma arazi, komşular alçak ve bej, deniz dalgalı; ülkeye ağaçlar serpiştirilir. Kamera gezgini izler, **fare tekerleği** yakınlaştırır/uzaklaştırır. Miras alanları direk üstünde fotoğraf panosu olarak durur, yanında o alanın kişisi bekler (kilit açılınca görünür). Ayarlar `heritage.tscn` → `MapFrame/View3D/Viewport3D/World` (yükseklik, renkler, ağaç sayısı, kamera uzaklığı/eğimi, `use_shadows`).

Kurallar:

- Sorular `miras_sorulari.csv`'den gelir; şıklar her seferinde karışır. Cevaptan sonra rehber açıklamayı söyler.
- Doğru oranı `settings.json` → `heritage_rules` → `pass_ratio` (şimdilik 0.5) değerine ulaşırsa alan çözülür (yeşil ✓): doğru başına `points_per_correct` puan (`score_key`, şimdilik Bilgi) ve `money_per_correct` para, pasaport damgası (`completed_sites` kayıtta), sıradaki alanın kilidi. Ulaşmazsa rehber, hazır olunca yeniden denemeyi önerir.
- `unlock_in_order: false` yapılırsa bütün alanlar baştan açık olur. Sorusu yazılmamış alan, rehber anlatınca çözülür.

### Birinci şahıs 3D keşif (Aralık 2026)

Omogonix'in **"How to Make a Basic Horror Game in Godot - Part 1"** videosundaki yapıyla kuruldu, ama **korku öğesi yoktur**; çocuklara uygun, aydınlık bir gezi oyunudur. Videoyu izleyen öğrenci aynı parçaları bizim projede bulur:

| Videoda | Bizim projede |
| --- | --- |
| Player sahnesi: CharacterBody3D + kapsül CollisionShape3D | `scenes/explore/player.tscn` |
| Head (Node3D) + Camera3D; fare sağa-sola gövdeyi, yukarı-aşağı Head'i döndürür, sınırlı | `scenes/explore/player.gd` (±85°) |
| `Input.MOUSE_MODE_CAPTURED` ile fareyi oyuna kilitleme | Oyuna tıklayınca kilitlenir, **Esc** menüyü açar ve fareyi bırakır (yorumlarda en çok sorulan "oyundan çıkamıyorum" sorunu) |
| Input Map: forward, backward, left, right, jump | Proje Ayarları → Input Map: `ileri, geri, sola, saga, zipla, kos, konus, hizli_git, duraklat` |
| SPEED, JUMP_VELOCITY sabitleri, yerçekimi proje ayarından | `player.gd` başındaki sabitler |
| StaticBody3D zemin, duvarlar | Ülke zemini ve yapılardaki çarpışma kutuları (`landmarks.gd`) |
| DirectionalLight3D + WorldEnvironment (gökyüzü, ton eşleme) | `explore_world_3d.gd` (güneş, gökyüzü, sis); gölgeler Esc menüsünden açılır |
| Compatibility renderer: zayıf ve eski bilgisayarlar için | Projemiz Compatibility kullanır (okul bilgisayarları) |

Yorumlardan gelen düzeltmeler: fare hassasiyeti ayarı, "yukarı-aşağı ters" seçeneği, zeminden düşen oyuncuyu geri koyma, Esc menüsü, kısa ve net tuş yardımı. Ayrıntı: proje klasöründeki `video_ve_yorum_analizi.md`.

1. Ülke, küçültülmüş bir **minyatür park** gibidir: kıyı çizgisi gerçek haritadan, alanlar gerçek yerlerindedir. Giriş dekoru bir anıtla çakışırsa yakındaki boş zemine taşınır. Ülke sahnesi, enlem derecesi başına en az 490 Godot birimi kullanır. Yakın alanların arasındaki mesafe bu ölçekle büyür. Pusula, sağ üstteki kuzey yönlü mini harita ve T tuşu uzun mesafelerde yol gösterir.
2. Oyuncu giriş yerinde başlar; **Rehber Ada** önce kim olduğunu konuşma balonunda söyler, E ile konuşunca ülke sorularını sorar.
3. Sıradaki hedefin üstünde **altın ışık sütunu** yanar; üstteki **pusula** yönü ve uzaklığı gösterir. Ülke büyük olduğu için **T** tuşu hedefin önüne götürür. Alanlar arasında patika vardır.
4. Her alanda: alanın **3D modeli** (`scripts/landmarks.gd`), fotoğraflı **bilgi panosu** (fotoğrafın yazarı ve lisansı konuşmada sağ üstte görünür) ve **karşılama karakteri**. Karaktere yaklaşınca başının üstünde **konuşma balonu** çıkar: adı, unvanı, yaşadığı yıllar ve kısa öyküsü (`kisiler.csv` → `oyku`). E ile konuşunca kendini tanıtır, alanı anlatır ve soruları sorar.
5. Kilitli alanların karakteri görünmez, panoda "Kilitli" yazar. Soldaki listede ✓ çözüldü, ● açık, ○ kilitli.

**İtalya ve İspanya'da 7'şer alan** (sıra = kilit açılma sırası):
İtalya: Kolezyum (Vespasianus), Pisa (Galileo), Floransa (Brunelleschi), Venedik (Marco Polo), Pompeii (Genç Plinius), Alberobello (trullo ustası, kurgusal), Milano Santa Maria delle Grazie (Leonardo da Vinci).
İspanya: Segovia (Romalı su mühendisi, kurgusal), Toledo (El Greco), Kurtuba (I. Abdurrahman), Sevilla (Kristof Kolomb), Alhambra (I. Muhammed), Sagrada Família (Antoni Gaudí), Santiago de Compostela (hacı Martín, kurgusal).
Bu satırların hepsi **ÖRNEK**tir: öykü, bilgi ve soruları ekip kaynaktan kontrol edip kendi cümleleriyle yeniden yazmalıdır. Kurgusal karakterler balonda "(kurgusal karakter)" diye görünür.

**Model geliştirme:** `landmarks.gd` içinde her alanın `_m_<id>()` fonksiyonu var. Örn. `box(boyut, yer, renk)`, `cyl(alt yarıçap, üst yarıçap, yükseklik, yer, renk)`, `cone(...)`, `dome(...)`, `arcade(...)` (kemer dizisi). Yeni bir ülkenin alanına model eklemek için aynı biçimde `_m_<alan id>()` yazın. Modeller gerçeğin sadeleştirilmiş, küçültülmüş hâlidir.

**Ayrıntılar:** her alanın `_m_<id>()` ana gövdesinden sonra `_d_<id>()` süslemeleri gelir (yarım sütunlar, kornişler, pencere sıraları, gül pencere, mazgallar, vaftizhaneler, Venedik evleri vb.). Yardımcılar: `cornice`, `window_row`, `pilasters`, `crenels`, `rose`. Süsleme istemiyorsanız ilgili `_d_` fonksiyonunu boşaltın.

**Karakterlerin elindeki objeler:** KayKit modellerindeki kılıç, kalkan, asa, büyü kitabı, arbalet, bıçak vb. oyunda gizlenir (`scripts/chibi_3d.gd` → `_hide_props`). Yeniden göstermek için `show_props = true`.

**Gezi paraları ve sürpriz sorular:** haritada alanların çevresine ve patikaların kenarına altın **gezi paraları** saklanır; üstünden geçince toplanır. Turuncu **"?" kutuları** sürpriz sorudur: yaklaşınca Rehber Ada ülkenin ya da alanların soru listesinden rastgele bir soru sorar; doğru cevap ek puan ve para verir, yanlışta kutu yerinde kalır, sonra yeniden denenebilir. Toplananlar kayda geçer. Sayılar ve ödüller `data/settings.json` → `heritage_rules`: `coin_count` (20), `coin_value` (20), `surprise_count` (6), `surprise_points` (15), `surprise_money` (40). Yerler her ülke için sabittir (aynı ülkede hep aynı yerde).

**Gerçekçi dokular:** yapılara taş, tuğla, kiremit, sıva, mermer, ahşap; zemine çimen, patikalara toprak, meydanlara taş döşeme dokusu giydirilir (`scripts/dokular.gd`). Dokular Poly Haven fotoğraflarından (CC0) `araclar/arayuz_dokusu_uret.py` ile hazırlandı; aynı adda `.jpg` yoksa `.png` kullanılır. Hangi rengin hangi dokuyu alacağına `Dokular.kind_for()` karar verir; ör. `Landmarks.TUGLA` rengi tuğla, çatıdaki kırmızı kiremit, açık bej taş olur. Taş/tuğla büyüklüğü `Dokular.SCALE` ile değişir. Yavaş bilgisayarda `settings.json` → `heritage_rules` → `"realistic_textures": false`.

**Eski kitap görünümü (25 Aralık 2026):** bütün pencere ve düğmelere parşömen lekesi, deri, ahşap ve yaldız `scripts/suslu_panel.gd` ile kendiliğinden eklenir; bir pencerede istenmezse `set_meta("sussuz", true)` yazılır. Haritaların denizi, gemileri, pusulası ve kâğıt lekesi `scripts/world_map.gd` içindedir (`SUSLER` listesi süslerin yerini tutar); kıta renkleri `data/settings.json` içindeki harita renkleridir.

**Bilgi panoları:** taş kaide, oymalı ahşap direkler, küçük kiremit çatı, eski parşömen üstüne iğnelenmiş fotoğraf, mürekkeple alanın adı ve "şehir · Dünya Mirası yılı". Alan çözülünce panoya kırmızı **pasaport damgası** basılır; kilitliyken önüne **KİLİTLİ** levhası asılır (`explore.gd` → `_add_board`).

**Arayüz renkleri ve yazı tipleri.** `ui/atlas_theme.tres` ortak düğmeleri, form alanlarını ve klavye odağını tanımlar. Başlıklarda Instrument Serif, kontrollerde Instrument Sans kullanılır. Keşif bilgi panellerinin renkleri `scripts/journal_theme.gd` içinde tanımlanır.

**Görünüm:** kenar yumuşatma (MSAA 2×, Proje Ayarları → Rendering → Anti Aliasing), yuvarlak yumuşak ağaç tepeleri, mat malzemeler.

**Bilgisayar yavaşsa:** `explore.gd`'de `tree_count` (ağaç sayısı) ve `fog_density` değerlerini düşürün.

### Öğrencilerin Excel listesini oyuna aktarmak

1. Proje klasöründeki **`Miras_Listesi_Sablonu.xlsx`** dosyasını açın. Sütun başlıklarının üstüne gelince her sütunun açıklaması çıkar; ikinci sayfada ("Nasıl Doldurulur") adım adım anlatım var.
2. Her miras alanı bir satır. `ulke_kodu` 3 harfli kod olmalı (TUR, ITA, JPN …). `enlem`/`boylam`: Google Haritalar'da yere sağ tıklayınca çıkan iki sayı. `kisa_bilgi`'yi öğrenciler **kendi cümleleriyle** yazar. Soruları **Sorular** sayfasına yazarlar.
3. Fotoğraf için Commons sayfasının bağlantısını `gorsel_kaynak` sütununa yapıştırın, `gorsel`'i boş bırakın.
4. Her iki sayfayı ayrı ayrı: sayfayı açıp **Dosya → Farklı Kaydet → "CSV UTF-8 (Virgülle ayrılmış)"**. "Miras Listesi" → `data/miras_alanlari.csv`, "Sorular" → `data/miras_sorulari.csv`, "Ülke Soruları" → `data/ulke_sorulari.csv`, "Giriş Noktaları" → `data/giris_noktalari.csv`, "Kişiler" → `data/kisiler.csv`. (UTF-8 seçilmezse Türkçe harfler bozulur. Türkçe Excel'in noktalı virgül kullanması sorun değil; oyun ikisini de okur.)
5. Fotoğrafları indirmek için (internet gerekir) oyun klasöründe komut satırında: `python araclar/miras_gorselleri.py`. Araç her fotoğrafın lisansını Commons'tan kontrol eder, serbest olmayanı **indirmez**, yazar ve lisansı CSV'ye yazar, `KAYNAKLAR_VE_LISANSLAR.md`'yi yeniler. Excel'de CSV açıkken çalıştırmayın.
6. Godot'yu açın (yeni resimler içe aktarılır) ve oyunu çalıştırın. Hatalı satırlar **Çıktı** panelinde satır numarasıyla yazar.

**3D modeller:** gezgin ve rehber `settings.json` → `heritage_rules` → `player_model` / `guide_model`; tarihî kişiler `kisiler.csv` → `model` sütunu. Değer olarak dosya adını yazın (ör. `character-female-a`, `Mage`, `Knight`); oyun `assets/modeller/kenney_mini_characters/Models/GLB format/` ve `assets/modeller/kaykit_adventurers/Characters/gltf/` klasörlerinde arar. KayKit modelleri fantastik karakterlerdir (şövalye, büyücü); tarihî kişiler için **yer tutucudur**, ekip daha uygun modeller bulursa değiştirebilir.

**Kişi seçimi:** tercihen yaşamını yitirmiş, ülke ya da alanla özdeşleşmiş tarihî kişiler; tanıtım cümlesini öğrenciler kaynağa bakarak yazar. Portre resmi isteğe bağlıdır (`assets/kisiler/`, aynı lisans kuralı); yoksa oyun çizim karakter kullanır.

**Lisans kuralı:** sadece CC0, kamu malı, CC BY, CC BY-SA. NC (ticari olmayan) ve ND (türetilemez) lisanslı veya lisansı belirsiz (Google Görseller, haber siteleri, sosyal medya) resimler oyunda **kullanılmaz**; oyun lisansı izinli listede olmayan fotoğrafı göstermez ve uyarı yazar.

Dışa aktarırken (Windows .exe) filtre kutusuna `data/*.json, data/*.geojson, data/*.csv` yazın.

## Sıradaki adımlar

Ekip ileride: pasaport ekranında `completed_sites`'tan damgaları göstermek, "koruma" puanı veren görevler (ör. alanı tehdit eden sorunlar), soru türlerini çeşitlendirmek (fotoğraftan alanı bulma, haritada yer gösterme). Yolculuk sahnesi varınca `scenes/explore/explore.tscn`'yi açar (`view: "harita"` ise `scenes/heritage/heritage.tscn`). Ses (adım, kuş, rüzgâr) ve alanların içine girilebilen bölümler sonraki adım olabilir.

## r/godot tartışmalarından uygulanan düzenlemeler

- Tarih simülasyonu başlığında çok sayıda nesneyi aynı anda güncellemenin maliyeti ve veriyi Godot sahnesinden ayırmak tartışılıyor. Keşif artık bütün durakların koordinatlarını, adlarını ve görev durumunu hazır tutuyor. Modeller, tabelalar, kişiler ve tezgâhlar 340 birim içinde kuruluyor, 460 birim dışında kaldırılıyor. İki farklı eşik, sınırda gidip gelirken yeniden yüklemeyi azaltıyor. [Godot for History Simulation?](https://www.reddit.com/r/godot/comments/1jb0rf2/godot_for_history_simulation/)
- GDScript simülasyon tartışmasındaki ihtiyaç anında iş yapma önerisi, görev arayüzüne de uygulandı. Durak satırları bir kez kuruluyor. Görev değiştiğinde satırların durumu ve pusula hedefi güncelleniyor. Birinci şahıs keşifte **L** ile listeyi aç, erişilebilir bir durağa tıklayarak onu hedefle ve **T** ile hızlı git. Aynı durağa tekrar tıklamak otomatik hedefe döndürür. [Simulation depth vs. performance](https://www.reddit.com/r/godot/comments/1xto3zk/how_do_you_balance_simulation_depth_vs/)
- Editörün dışında ölçüm yapılması önerisini izleyerek Godot’u terminalden çalıştırdık. Aynı İtalya girişinde 3B dünya altındaki düğüm sayısı 2.625’ten 1.063’e indi. Bu sayı sahne yükünü gösterir. Tarayıcı FPS’ini ölçmek için cihaz üzerinde ayrı bir ölçüm gerekir. [Measuring performance outside the editor](https://www.reddit.com/r/godot/comments/1xykjbp/you_might_consider_measuring_performance_outside/)
