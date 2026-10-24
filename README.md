# DRABLO

Godot 4.7.1 ile geliştirilen, Windows PC hedefli karanlık fantastik ARPG.
Külkapı geliştirme sürümü: birbirine bağlı savaş, RPG, survival, hava, yoldaş,
ganimet ve editör sistemleri. Ana şartnamenin tamamı henüz bitmiş değildir.

## Çalıştırma

Godot 4.7.1 ile project.godot açıp F5 kullanın veya play.bat çalıştırın.
Başlatıcı GODOT_EXE değişkenini, masaüstündeki Godot_v4.7.1-stable_win64.exe
ve PATH üzerindeki godot komutunu sırayla dener. Motor projeye dahil değildir.

Yeni Oyun ile Savaşçı, Necromancer veya Avcı seçin. Her sınıfta üç ağaçta
24 yetenek bulunur; K ile ilk yeteneğinizi öğrenip 1–9 tuşlarına atayın.
Mezarlığı temizleyin, barınakta dinlenin, kripta muhafızını yenip sandığı açın.
Tüccar, kasa ve Mara köydedir. Avcı batıdaki kurdu üç çiğ etle evcilleştirir;
Necromancer uygun cesetlerden ekip kurar. Ekip kapasitesi üçtür.

| Tuş | İşlem |
|---|---|
| WASD | Hareket |
| Sol fare / Boşluk | Sınıfın temel saldırısı |
| Q | Geniş yakın dövüş saldırısı |
| 1–9 | Atanmış öğrenilen yetenek |
| E | Ganimet, hizmet, geçit, yemleme |
| R | Necromancer için yakındaki uygun cesedi dirilt |
| TAB / U | Envanter / karakter özellikleri |
| K / B / P | Yetenek / kamp / ekip |
| M / F4 | Dünya haritası / görevler |
| H | Güvenli barınak veya ateşte dinlen |
| O / Fare tekerleği | Can göstergeleri / yakınlaştırma |
| F5 / ESC | Kaydet / menü |

Menüler simülasyonu duraklatır. Eşyalar çantada sürüklenebilir; sağ tıkla
kullanılır/kuşanılır. Kilitleme, ayırma, birleştirme, kasa ve 14 ekipman yuvası
vardır. Ganimet tabloları beş nadirlikte eşya üretir; kuşanılan affixler
istatistiklere etki eder. Açlık, susuzluk, yorgunluk, ıslaklık ve soğuk takip
edilir; ateş odun tüketir, yemek ve tedavi malzemeleri gerçekten harcanır.

## Kayıt

Normal kayıt: %APPDATA%\Godot\app_userdata\DRABLO\character_01.json.
Tek kayıt slotu vardır. F5 kayıt yapar; yeni oyun mevcut kaydı otomatik silmez.
Sürüm 2; grid/ekipman/kasa, stat/yetenek/cooldown, survival/hava, yoldaş,
ceset kullanımı, görev, kamp, harita keşfi ve yerdeki item instance verilerini
saklar. Eski v1 kayıtları dönüştürür. Geçersiz veri canlı karakteri değiştirmez.
Bozuk birincil dosyada yedeği dener; bozuk birincil sağlam yedeği ezmez.
Canlı düşmanların kısmi HP/konumu ve geçici savaş efektleri kaydedilmez.

## DRABLO Toolkit

Godot editöründeki DRABLO dock'unda eşya, düşman, harita, hava ve yetenek
inceleme araçları bulunur. Harita editörü seçme, yerleştirme, sürükleme,
silme, undo/redo ve doğrulamalı yedekli kayıt sağlar. Aynı map JSON ve düşman
Resource dosyalarını oyun doğrudan kullanır. Bütün ana şartname editörleri
henüz mevcut değildir; yetenek inceleyicisi tam yetenek oluşturucu değildir.

## Doğrulama

PowerShell: .\tests\run.ps1

Varsayılan tüm paketler headless çalışır ve izole .test-output klasörünü
kullanır. Oyuncu kayıtlarına dokunmaz. Son geliştirme turunda kullanıcı
isteğiyle görünür/manuel oynanış testi yapılmadı. Otomatik kontroller,
oyuncu kabulü, görsel kalite, Windows 10 export veya 60 FPS kanıtı sayılmaz.

Tam hedef: [ana şartname](docs/MASTER_REQUIREMENTS.md).
Uygulanan kapsam ve açık işler: [geliştirme durumu](DEVELOPMENT_STATUS.md).
