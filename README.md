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
