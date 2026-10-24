# DRABLO geliştirme durumu — 0.4.0-dev

24 Ekim 2026. Master promptun tamamı tamamlanmış değildir.
Kullanıcının talebiyle yeni geliştirme durdurulup mevcut sürüm gönderilmektedir.
Ayrıntılı Türkçe işlev/eksik listesi: [Durum raporu](docs/DRABLO_DURUM_RAPORU.txt).

## Uygulanan ana sistemler

20 sınıf / 60 ağaç / 480 yetenek; on bağlı bölge; gerçek savaş ve sınıf mekanikleri;
NPC diyalogları ve üç hikâye görevi; kalıcı respawn/devriye; yoldaş ekipmanı,
süreli necromancy ve taming; çanta/kasa/affix/set/unique/soket/efsun/üretim;
survival, kamp/barınak/uyku ve bozulabilir yiyecek; 18 hava tanımı;
sekiz kayıt yuvası, hardcore, atomik doğrulama ve UUID koruması.

Toolkit: Item/Skill/Enemy/Class/Loot/Survival/Weather/Map, çokgenler,
iç mekân/spawn alanları, atlas/ses dosyası, önizleme, izole Playtest.
Grafik profilleri/dinamik gölgeler, uzak AI uyutma, hasar yazısı havuzu ve F4 ölçümleri.

## Açık kabul kriterleri

- Tüm sınıf/düşmanlarda nihai sekiz yön ve bütün hareket sprite setleri.
- D2R düzeyinde bütüncül sanat/normal map/ışık/çevre kalitesi.
- 480 ayrı nihai ses/animasyon paketi; prosedürel kimlikler bunların yerine sayılmaz.
- Uzun kampanya, yan görev/dinamik olay/zindan/son oyun ve geniş unique/set içeriği.
- Uzun oynanışla sınıf/build/ekonomi dengesi.
- Tüm ekran/ölçeklerde görsel UI ve Toolkit kullanılabilirlik kabulü.
- Gerçek Windows 10/1080p60 FPS, uzun oturum/stres ve oyuncu kabulü.
- Bütün nesneler için pooling ve tüm kapanış senaryolarında ses kaynaklarının temizliği.

## Test sınırı

Kontroller Godot 4.7.1 ile headless yürütülür; kullanıcı talebi gereği görünür veya
manuel oyun testi yapılmamıştır. Render gerektiren kontroller NOT TESTED kalır.
Son tam koşu ve push bilgileri durum raporuna yazılır. Önceki 0.3 export başarılıydı;
yeni 0.4 sürümü için ayrıca export yapılmadıkça önceki sonuç devralınmaz.

Son tam headless koşu: 97 paket, 3171 PASS, 9 NOT TESTED, 0 test/script hatası; çıkış 0.
