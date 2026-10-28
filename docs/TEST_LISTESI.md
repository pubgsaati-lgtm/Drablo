# DRABLO V0.1 — İlk oynanabilir test

- [ ] Godot 4.7.1 projeyi içe aktarıyor ve F5 başlatıyor.
- [ ] Demo salon/mutfak haritası görünür.
- [ ] WASD, Shift, Space, mouse FPS kontrolleri çalışır.
- [ ] Duvarlara çarpılıyor, giriş kapısındaki boşluktan eve girilebiliyor.
- [ ] F el feneri; L mutfak ışığı; N gündüz/gece; R geçici çatı çalışır.
- [ ] Blender'dan gerçek house.glb aktarıldığında demo yerine gerçek ev görünür.
- [ ] Materyallerin renkleri, UV, gölge ve ışıkları kontrol edildi.
- [ ] Eve girişte oyuncunun spawn konumu ve zemin çarpışması doğru.

## Bir sonraki geliştirme

Etkileşimli kapı ve ışık anahtarları, EMF cihazı, termometre, hayalet yapay zekâsı,
evin elektrik sigortası, ses sistemi, optimize Godot collision, görev/kanıt toplama.

## Hava testi
- [ ] 0 açık hava moduna dönüyor ve parçacıklar duruyor.
- [ ] 1 yağmur damlaları, yağmur sesi ve sis var.
- [ ] 2 kar parçacıkları yavaş düşüyor.
- [ ] 3 yoğun rüzgârla savrulan tipi ve görüş kısılması var.
- [ ] 4 şimşekler çakıyor, gök gürültüsü gecikmeli duyuluyor.
- [ ] Oyuncu yürüdüğünde hava efekti onu takip ediyor.
- [ ] Çatılı eve girince yakın yağış azalıyor.
- [ ] Gece/gündüz N tuşu hava durumuna rağmen çalışıyor.

## Kapı ve pencere GLB testleri
- [ ] Gerçek Blender house.glb ile kapı kanadına yaklaşınca E yardım metni belirir.
- [ ] E: Kapı kanadı dönerek açılır; ikinci E ile kapanır; yalnız kasa yerinde kalır.
- [ ] Açık kapıdan geçilebilir; kapalı kapı çarpışması çalışır.
- [ ] Pencere camlarının ardından ev içi görünür; duvarlar/cam çerçeveleri opak kalır.
- [ ] Godot Output'ta DRABLO Home Builder kaç kanat/cam buldu yazıyor.
- [ ] R ve 0–4 hava sistemi; F el feneri hâlâ çalışıyor.

## GLB otomatik açıklık testi (deneysel V0.4)
- [ ] Üstte "GLB KAPI / CAM" sayaçları sıfır değil.
- [ ] "GLB: Duvar ... Delik ... Duvar onarim ..." sayacı yer alıyor.
- [ ] Pencere arkasında artık gerçek iç mekân görülüyor.
- [ ] E basınca yalnız kapı kanadı yaklaşık 84 derece döner, içeri girilebilir.
- [ ] Başarısız CSG işlemi orijinal duvarları ortadan kaldırmıyor.
- [ ] Büyük GLB sahnesinde FPS düşüşü kontrol edildi.

Not: Godot CSG işlemi kaynak mesh manifold olduğunda çalışır ve prototip düzeyindedir.
Üstte GLB DELIK BULUNAMADI veya Delik 0 yazarsa house.glb yüklenerek
Blender export geometrisi üzerinde kesin düzeltme yapılmalı.

## V0.5 kapı kanadı / gereksiz beyaz plaka
- [ ] "GERCEK KAPI" > 0; "PARCA" değeri tanınan kanatların sayısını gösteriyor.
- [ ] E basınca "KAPI ACILIYOR (N PARCA)" yazıyor; beyaz plaka değil **6 panelli gerçek kapı** dönüyor.
- [ ] Aynı kapıya ait çoklu kapı kanadı ve kolu birlikte dönüyor.
- [ ] İkinci E kapıyı kapatıyor, geçiş collision kontrol ediliyor.
- [ ] Farklı kapılar ayrı ayrı açılıyor.
- [ ] Bazı camlarda açıklık hâlâ kapalıysa `house.glb` yüklenerek model geometrisi inceleniyor.

## Toolkit V0.1 ilk Windows testi
- [ ] Godot F5 başlatıyor; **T** ile panel açılıyor, mouse serbest kalıyor; tekrar T ile FPS kontrollerine dönülüyor.
- [ ] Gerçek house.glb içindeki bütün mesh'ler listede aranabiliyor; `Door Slab` ve `Sash` ayrılıyor.
- [ ] Listeden seçilen nesnenin sarı sınır çizgisi görünür.
- [ ] Renk, Roughness, Metallic sürgüleri oyunda canlı güncelleniyor.
- [ ] Mevcut mesh'in farklı material surface'leri ayrı değiştirilebiliyor.
- [ ] ambientCG **StoneWall04_MR_2K.zip** veya **DarkWoodenParquetFlooring02_MR_2K.zip** seçildiğinde Color/NormalGL/Roughness/AO haritalarından bulunanlar uygulanıyor.
- [ ] Materyalin UV repeat ve Triplanar ayarı çalışıyor; dokular projeye kopyalanıyor.
- [ ] Kaydet butonu `assets/toolkit_materials.json` üretiyor ve F5 yeniden başlatınca materyaller geri geliyor.
- [ ] Üstüne CSG açıklığı açılmış duvarda canlı değişiklik mümkün.
- [ ] Godot Output'ta GDScript parse/runtime errors yok.
- [ ] Ağır ZIP'ler FPS/VRAM kullanımını kontrol ederek deneniyor.
