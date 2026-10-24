# DRABLO — Geliştirme durumu

24 Ekim 2026 · main · 0.3.0-dev

Ana şartnamenin tamamı için kabul verilmiş değildir. Aşağıdaki uygulanan
mekanikler, nihai görsel kalite veya kapsamlı oyuncu testiyle aynı şey değildir.

## Oyuna bağlı kapsam

- 20 seçilebilir sınıf, 60 ağaç, 480 yetenek tanımı: 366 aktif ve 114 pasif.
  Öğrenme/ön koşul, kaynak/sağlık maliyeti, gizlilik ve biçim gereksinimi,
  cooldown, pasif, aura, tuzak, alan, zincir, dönüşüm, summon ve dünya eylemleri.
- Sekiz özellik, kritik/blok/kaçınma, zırh/delme, element direnci, can/mana
  çalma; menzilli ve yakın dövüş; veriyle düzenlenen düşman evreleri ve taktikler.
- 10 bağlı bölge: Külkapı, Ashwood, Mirefen, Old Ruins, Crypt Depths,
  Cemetery, Monastery, Ruined Castle, Frost Peak, Deep Mine. Her bölgede
  gerçek geçit/çarpışma/düşman; keşif, görev, hava ve ganimet bağlantıları.
- Gündelik NPC hizmetleri, hırsızlık/uyarı, kilit ve tuzaklar; eski harita,
  tablet ve mühür kitabıyla iki aşamalı kazı/hazine zinciri; ziyaret edilmiş
  güvenli yol taşları arasında maliyetli hızlı seyahat.
- Çok hücreli çanta, kasa ve 14 ekipman yuvası; gereksinimler, affix,
  dayanıklılık, sürükleme/stack, ganimet filtresi, eşsiz instance kimlikleri.
- Üç aktif yoldaş, emir/rol, beslenme/bağ/eğitim, ekipman ve envanter,
  yaralanma/tedavi, tank desteği, healer ve menzil; dört evcil hayvan türü.
- Ceset türüne göre iskelet savaşçı/büyücü/hayvan; kalıcı ceset kullanımı
  ve yaşlanma/bozulma. Eski kayıtların cesetleri uyumlulukla korunur.
- Açlık/su/yorgunluk/ısı/ıslaklık, veriyle tanımlı hastalık aşamaları;
  ateş, yemek/çay/su arıtma, bilgi kitapları, yaralanma ve ilaç.
- Yedi hava olayı, gün/gece/mevsim; bölge iklimi, yerel hava bölgeleri,
  iç mekân etkisi, yakıtlı meşale/fener ve yağmurda sönme.
- Sekiz kayıt yuvası, hardcore ölüm kilidi, görünüm seçimi, F3 HUD düzenleme;
  canlı düşman/ganimet/bölge ve aktif efekt kaydı; V1 uyumluluğu, atomik
  doğrulama, yedek kurtarma ve ortak 8 MiB UTF-8 sınırı.
- Toolkit: Item, Skill, Enemy/Boss, Class, Loot, Survival, Weather, Map.
  Skill koşulları/DAG, asset seçimi/zamanlı önizleme; sınıf başlangıç
  özellikleri/pasifleri/eşyaları; loot simülasyonu; harita duvar/ışık/zemin/
  geçit/hizmet/hava alanları, undo/redo ve doğrulamalı yedekli yazma.
- Sekiz yönlü eklemli karakter çizimi, 12 hareket durumu, ekipmana göre
  silah; özgün üretilmiş ağaç/ev/zemin PNG'leri, rüzgâr shaderı; dört özgün
  sentezlenmiş müzik teması, çevre ve zemin adımı sesleri.
- Düşman hedef paneli, yumuşak HP değişimi, gerçek direnç/evre bilgisi,
  bölgesel dünya haritası ve keşif sisi, görev/kitap/üretim/yoldaş menüleri.

## Doğrulama politikası

Godot 4.7.1.stable.official.a13da4feb kullanılır. tests/run.ps1 tüm test_*.gd
paketlerini keşfeder; izole kullanıcı verisi, 60 saniye paket sınırı, çıkış
kodu ve stderr denetimi uygular. Görünür/manuel oyun denemesi yapılmaz.
Render gerektiren kontroller NOT TESTED olarak kalır. Güncel toplamlar
son kararlı tam koşudan sonra bu dosyaya eklenir.

## Hâlâ açık kabul kriterleri

- Nihai D2R düzeyinde özgün görsel kalite, tüm karakter/düşmanlar için
  elle incelenmiş 8 yön sprite animasyonları, normal map/ışık/gölge/VFX.
  Eklemli çizimler ve birkaç yeni PNG bu kalite hedefinin tamamı değildir.
- 480 yeteneğin her birine özgü son animasyon/ses/görsel kimlik ve uzun
  oynanışla sınıflar arası denge. Runtime matrisinin geçmesi bunları kanıtlamaz.
- Derin hikâye/diyalog, olay çeşitliliği, özel Legendary/Mythic mekanikleri,
  zombi/ruh ve süreli minion çeşitleri, düşman respawn/gündelik AI derinliği.
- Toolkit'te bütün şartname alanlarının ve görsel iş akışlarının son hali;
  örneğin düşman sprite/animasyon içe aktarımı, serbest çokgen çarpışma,
  gelişmiş sezon/olay kuralları ve iç mekân/spawn alanı araçları.
- Windows 10 gerçek oyuncu kabulü, tüm çözünürlüklerde görüntü düzeni,
  uzun oturum/performans ölçümü ve 1080p/60 FPS doğrulaması.

Bu maddeler şartnameden çıkarılmamış ve tamamlanmış olarak işaretlenmemiştir.

## Son doğrulama kaydı

- Kararlı tam headless koşu: 76 paket, 2.917 PASS, 0 test/script hatası;
  render gerektiren 8 kontrol NOT TESTED.
- Son ses kapanışı değişikliğinden sonra audio/audio_score/world_audio
  regresyonları ve ayrı shutdown kontrolü yeniden çalıştı; hata yok.
  Hızlı headless kapanışta motor iki WAV ve iki playback için ObjectDB
  çıkış uyarısı veriyor; bu uyarı gizlenmedi ve temiz kapanış kabulü verilmedi.
- Windows Desktop release export: kurulu 4.7.1 şablonlarıyla çıkış kodu 0,
  stderr boş. Üretilen EXE'nin headless başlangıcı çalıştı; görsel oyun ve
  gerçek Windows 10 oyuncu testi yapılmadı. EXE yalnızca izole, Git dışı
  test klasöründedir; kullanıcıya indirme paketi verilmedi.
- Ganimet taşması UUID/affix/nadirliği koruyan bekleme kuyruğuna gider;
  kasa menüsünden geri alınır. Kuyruk kapasitesinde ödül üretimi durdurulur;
  nadir eşya otomatik altına çevrilmez. Bölgeler arası çift UUID reddedilir.
