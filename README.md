# DRABLO — Yeni boş ev

Açılış sahnesi `scenes/empty_house.tscn`. İki katlı ev ve garaj, mobilyasız olarak dolaşmaya hazırdır. Eski `scenes/main.tscn` korunmuştur.

## Açılış ve kontroller

Godot 4.7.1 ile `project.godot` dosyasını açıp F5'e basın.

- WASD: yürüme; fare: bakış; Space: zıplama.
- E: yakından bakılan kapıyı aç/kapat (1,2 metre).
- F: el feneri. N: gece/gündüz. L: oda ışıkları.
- T veya F6: materyal paneli. Esc: fareyi bırak; sol tık: tekrar yakala.

Ev gündüz ve oda ışıkları açık başlar. Bu sürümde mevcut yavaş yürüyüş ve nabız/nefes sistemi kullanılır. Koşu etkin değildir.

## Yeni ev

- 9 normal kapı: menteşe etrafında açılır, kollar ve çarpışmalar birlikte hareket eder.
- Garaj kapısı: oyunda üst kenarından içeri/yukarı döner; çatıdan dışarı çıkmaz.
- 18 sabit şeffaf cam yüzeyi ve pencere çarpışmaları.
- Merdiven için görünmez ince rampa ve üst sahanlık bağlantısı; zıplamadan çıkış/iniş.
- Mimari, kapılar ve camlar: `assets/houses/drablo_empty_house.glb`.
- Blender düzenleme dosyası: `source_assets/Drablo_Bos_Ev.blend`. Mobilyalar `04_Mobilyalar_Arsiv` koleksiyonunda gizli tutulur; oyun GLB'sine dahil değildir. `.gdignore` Blender dosyasının Godot tarafından otomatik içe aktarılmasını önler.

Kaynak: **Azazel750**, [Low poly suburban house with interior](https://sketchfab.com/3d-models/low-poly-suburban-house-with-interior-6c6f1bff32064cd2ae8f58f751b76e70), CC Attribution. Model düzenlendi: mobilyalar ayrıldı, kapılar/menteşeler ve camlar hazırlandı. Ayrıntılı atıf ve model notları: `docs/EMPTY_HOUSE_ASSET.txt`.

## Kontrolleri çalıştırma

```text
python tests/verify_structure.py
python tests/test_toolkit_structure.py
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/test_empty_house.gd
```

Godot testi tüm kapıları gerçek E giriş yoluyla açmayı, açık/kapalı çarpışmaları, erişim mesafesini, aynı anda açık komşu kapılardan oyuncu geçişini, garaj panelinin tavan altında kalmasını, camları, merdiven çıkış/inişini ve başlangıç noktasını kontrol eder.

## Önceki prototip notları

Aşağıdaki notlar eski `scenes/main.tscn` sürümüne aittir.

# DRABLO — Paranormal House (Godot 4)

Yeni 3D korku oyunumuzun ilk oynanabilir test sürümü. Eski Drablo oyununun kodu, sistemi ve assetleri bu yeni main dosya ağacında kullanılmıyor.

## Başlangıç

1. Godot 4.7.1'i açıp bu klasördeki project.godot dosyasını Import et.
2. F5 ile oyunu çalıştır.
3. Blender modeli yokken geçici salon / mutfak test evi oluşturulur; kapı açıklığından içeri gir.
4. Blender'daki gerçek evimizi eklemek için Blender'dan GLB dışa aktar ve assets/house.glb olarak bu repoya koy. Godot projeyi tarayınca otomatik yüklenir.

## Kontroller

- WASD: yürüyüş, Shift: koşu, Space: zıpla, fare: FPS bakış
- F: el feneri
- L: iç ışık
- N: gece / gündüz
- R: geçici çatı göster / gizle (ilk açılışta gizli)
- Esc: fareyi serbest bırak, sol tık: geri yakala

## Blender Home Builder 5 → Godot

1. Orijinal BLEND dosyasını ayrı yerde koru. Home Builder'ın Prepare for Export işlemini yalnız düzenleme kopyasında çalıştır.
2. Blender: File > Export > glTF 2.0; Format = glTF Binary (.glb).
3. Üretilen dosyayı assets/house.glb olarak kaydet ve GitHub Desktop ile commit/push yap.
4. Godot'ta yeniden içe aktarım bittikten sonra F5 ile çalıştır.
5. Ölçek, konum, materyal, collision ve ışık/gölgeyi test et.

Not: Her içe aktarılan mesh'e şu an geçici statik üçgen collision eklenir. Büyük evlerde optimize edilmiş fizik ağlarına geçeceğiz. Gerçek evin başlangıç konumu Godot'a aktarılırken değişirse scripts/house_test.gd içindeki spawn hesabını düzenleyebiliriz.

## V0.1 kapsamı ve sınırlar

- Geçici ev, iki eğimli çatı, FPS kontrolleri, el feneri, sıcak iç ışık ve gece/gündüz testi mevcut.
- Blender house.glb henüz eklenmedi; senin dışa aktardığın dosyaya ihtiyaç var.
- Hayalet, EMF, kapı etkileşimi, envanter, ses ve çok oyunculu henüz yok.
- Bu ilk commit gerçek Windows Godot ortamında henüz oynanarak QA PASS almadı. docs/TEST_LISTESI.md ile test et.

Geliştirme dalı: main. GitHub Desktop'ta Fetch origin / Pull origin ile güncelleyebilirsin.

## Hava efektleri (v0.2)
- **0:** Açık hava (hava efektlerini kapat)
- **1:** Yağmur — düşen yağmur çizgileri, yağmur sesi, nemli sis
- **2:** Kar — ağır ağır süzülen kar taneleri ve hafif rüzgâr
- **3:** Tipi — sert yatay rüzgârla savrulan yoğun kar, görüşü azaltan sis
- **4:** Fırtına — yoğun ve rüzgârlı yağmur, rastgele şimşek ışığı ve gecikmeli gök gürültüsü
- Hava parçacıkları oyuncuyu takip eder, zemin/duvar modeli değişmez.
- Çatı/üst örtü algılandığında oyuncunun yanındaki yağış büyük ölçüde bastırılır.
- Sesler geçici sentezlenmiş atmosfer örnekleridir; sonraki sürümde gerçek alan kayıtlarıyla değiştirilebilir.

**Bilinen sınırlar:** Yağmur damlası çarpma/sıçrama, biriken kar, PBR ıslaklık ve duvara/zemine yapışan su yüzeyleri henüz yok. Etkileşimler test prototipi niteliğindedir. Çatı olmayan Blender modeli iç mekânı yağıştan korumaz.

## Home Builder kapı / cam prototipi
- Blender GLB'den gelen `Door Slab` / `Door Leaf` adlı hareketli kapı kanatlarına otomatik E tuşu aç/kapat etkileşimi bağlanır.
- Kapı kasaları sabit kalır; kanatlar yaklaşık 84 derece menteşe dönüşü yapar, çarpışmalarıyla birlikte hareket eder.
- `Door Window Glass` malzemesini kullanan pencere camları Godot'ta şeffaf yapılır; kasalar ve duvarlar aynı kalır.
- Kapı kanadı adlandırması veya cam malzeme isimleri farklıysa Godot Output'ta bulunamayan yüzey uyarısı gösterilir; gerekirse gerçek house.glb dosyasına göre uyarlanır.
- Basit otomatik menteşe kenarı şimdilik yatay AABB'den hesaplanır; karmaşık/döndürülmüş kapılar için Blender özel hinge metadata ileride eklenecek.
- **Kapı açılmıyorsa** Import edilen GLB'nin mesh ağaç isimlerini kontrol et. **Cam hâlâ kapalıysa** Blender'da duvarın pencere arkasında kalmadığından ve cam yüzeyinin ayrı olduğundan emin ol.

## V0.4 - Katı duvarların arkasındaki kapı/pencere açıklıkları
- Bazı Home Builder exportlarında kapı ve pencere kasası var ancak duvarın kendisi delinmemiş. Bu nedenle camı şeffaflaştırmak tek başına çözmüyordu.
- `scripts/house_portals.gd`, duvarları ve kapı/pencere parçalarını isimlerinden bulup yalnız uyumlu (manifold) duvarlarda geçici CSG boşluğu açar; sonucunu kontrol edemezse orijinal duvarı korur.
- Godot ekranında `GLB KAPI / CAM` ve `GLB Duvar / Delik / Duvar onarim` sayacı görüntülenir.
- E ile kapı menzili artırıldı (5.6m); kapı mesh adı veya cam yüzeyleri farklıysa sayaç 0 olabilir.
- **Uyarı:** Bu sadece ilk oynanabilir model testi için çözüm. Nihai oyunda delikleri Blender'da düzgün uygulanmış mesh olarak export etmek daha hızlı ve güvenilirdir.
- Modelin gerçek mesh hiyerarşisini görebilmek için `house.glb` dosyası konuşmaya yüklenebilir.

## V0.5 - Gerçek kapı kanadı gruplama
- Önceki algoritma içinde `door` geçen her uygun objeyi hareketli kabul ediyordu; kapının önündeki boş plaka yerine gerçek kanat açılmayabiliyordu.
- Artık yalnız Home Builder'ın **Door Slab / Door Leaf** türündeki gerçek kanat parçaları tanınır.
- Aynı yerdeki kapı parçaları tek kapı grubuna alınır, hepsi aynı menteşeden döner. Kapı kolu da yakınsa beraber hareket eder.
- Tanı göstergesi: **GERCEK KAPI: N | PARCA: N | CAM: N**. `E` basınca **KAPI ACILIYOR (N PARCA)** görülür.
- Cam ve duvar açıklıkları ayrı sorundur: `GLB Duvar / Delik / Duvar onarim` sayacı ile kontrol edilmelidir.
- Bu prototip kapı yönü/menteşeyi modelin dünya sınırlarından tahmin eder. Özel menteşe exportu henüz yoktur.
- Bu sürüm gerçek `house.glb` ile yerel QA PASS almamıştır. Hâlâ kapı hareket etmiyorsa modeli paylaşmak gerekir.

## DRABLO 3D Ev & Asset Toolkit V0.1

**Oyunda `T` veya `F6` ile aç/kapat.** Modelin parçalarını ayrı ayrı görebilmek ve PBR denemelerini hızlandırmak için eklendi.

- Sol taraftaki 3D dünyada nesneye tıkla veya sağ taraftaki **arama / parça listesi**nden seç.
- **Color** (renk), **Roughness**, **Metallic**, **UV repeat**, **Triplanar** ve **Görünürlük** canlı değişir.
- **Malzeme yüzeyi** seçerek aynı mesh'in birden fazla yüzeyini bağımsız düzenle.
- **ambientCG PBR ZIP Yükle**: ZIP'deki Color/Albedo, NormalGL, Roughness, Ambient Occlusion (AO), Metalness haritalarını tanır. JPG, PNG, WebP haritaları desteklenir. NormalDX otomatik atlanır.
- İndirilen ZIP bilgisayarından seçilir. Bulunan haritalar `assets/toolkit_pbr/<paket>/` altına kopyalanır; materyal anında seçili nesneye uygulanır. UV eksikse Triplanar seçeneğini kullan.
- **Kaydet**: Nesne başına yüzey ayarlarını `assets/toolkit_materials.json` dosyasına yazar; bir sonraki çalıştırmada otomatik yüklenir. Dosyaları GitHub Desktop'tan **Commit / Push** yaparsan diğer bilgisayarda da korunur.
- Kapı araması için **Door Slab**, kasa için **Door Frame**, pencere için **Sash**, duvar için **Wall** yaz.
- Seçim sarı kenar çizgisiyle gösterilir. Godot FPS kontrolü toolkit açıkken duraklatılır, kapatınca devam eder.

**Sınırlar:** Bu ilk sürüm kapı menteşesini veya penceredeki yanlış geometriyi kendiliğinden onarmaz; **görsel teşhis ve malzeme düzenleme** sunar. ZIP yükleme büyük 4K/8K paketlerde ağır olabilir; 2K tercih et. Asset listesi GLB'deki tek tek mesh'leri içerir (birleştirilmiş mesh'i yeniden parçalara ayıramaz). Kaydedilen JSON yol eşleşmesi için GLB'nin nesne isim/hiyerarşisi değiştirilmemeli. Godot Windows'ta gerçek QA henüz yapılmadı.

**Önemli:** `assets/house.glb` GitHub'a ayrıca commit edilmediyse bu repo tek başına gerçek evi içermez; toolkit demo evde de açılır.

## Trellis prop hattı

1. Trellis GLB'sini `source_assets/trellis_raw/<ad>.glb` olarak kaydet (ad `assets/props/prop_specs.json` anahtarlarından biri; yeni objeyse oraya boy + üçgen hedefi ekle).
2. `tools/process_props.bat` çift tık → decimate, gerçek boy, taban-orta pivot, 1K texture → `assets/props/<ad>.glb`.
3. Yerleşim: `assets/props/props_layout.json` (`prop`, `pos`, `rot_y`, `collide`). Oyun açılınca `scripts/props_placer.gd` yükler, kutu çarpışması ekler.
4. Test: `python tests/test_props_pipeline.py`
