# DRABLO — Geliştirme durumu

24 Ekim 2026 · main · 0.2.0-dev

Bu sürüm ana şartnamedeki tüm oyunun tamamlandığı anlamına gelmez.
20 sınıf / 480 özgün yetenek ve nihai görsel dünya hedefi korunmaktadır.

## Uygulanan ve oyuna bağlanan kapsam

- Savaşçı, Necromancer, Avcı: sınıf başına üç ağaç / 24 yetenek; öğrenme,
  ön koşul, puan, hotbar, cooldown, pasifler ve gerçek efekt yürütücüsü.
- Sekiz özellik ve ortak ekipman/pasif/buff formülleri; seviye ve XP; gerçek kritik, kaçınma, blok, zırh ve element direnci hesaplaması.
- Zamanlamalı saldırılar, fizik mermileri, alan etkileri, DOT, kalkan,
  zayıflatma, korku, tuzak, dash, stun, nekromansi ve yoldaş buffları.
- Çok hücreli grid, drag/drop, stack, kasa, 14 slot, kilit/sort,
  UUID/affix/dayanıklılık koruyan yerde ganimet ve kayıt.
- Veri tabanlı ganimet tabloları; beş nadirlik ve 12 ölçeklenen affix.
  Legendary/Mythic için benzersiz özel mekanikler henüz yoktur.
- Açlık, susuzluk, yorgunluk, ıslaklık, vücut ısısı, hastalık, yaralanma;
  kamp ateşi/yakıt, güvenli dinlenme, yemek, su, bandaj ve ilaç.
- Yedi hava durumu, zaman/mevsim modeli, yağış/fog/storm efektleri,
  iç mekân maruziyeti, gündüz/gece ışığı ve yıldırım.
- Üç yoldaş kapasitesi, yedi emir, gerçek AI savaş/heal, XP, ölüm/diriltme;
  tek kullanımlık cesetler ve kurt evcilleştirme güveninin kaydı.
- Engelleri dolaşan rota sistemi, ayrı barınak/kripta, iki aşamalı boss;
  authored map JSON ve EnemyDefinition doğrudan runtime tarafından okunur.
- Tüccar, onarım, crafting, görev ilerlemesi/ödülü, ipucu ve kripta sandığı.
- Minimap, keşif sisi/dünya haritası, ayarlar, keybind ve ses kanalları.
- Özgün prosedürel PCM sesleri ve ortam sesi. Nihai müzik/varlık paketi değildir.
- Toolkit eşya/düşman oluşturma-düzenleme, harita canvas/undo-redo,
  hava JSON doğrulaması ve yetenek/rank incelemesi; yedekli dosya yazımı.
- V2 atomik kayıt, V1 geçişi, nested doğrulama ve sağlam yedekten kurtarma.

## Doğrulama sınırları

Motor: Godot 4.7.1.stable.official.a13da4feb. Windows üzerinde headless
otomatik paketler kullanıldı. tests/run.ps1 paketleri tek tek çalıştırır,
60 saniye timeout ve stderr/çıkış kodu denetimi uygular. Render gerektiren
kontroller açıkça NOT TESTED olarak atlanır. Son turda görünür/manuel PC
denemesi kullanıcının talebi doğrultusunda yapılmadı.

Son tam headless koşu: **32 paket, 708 PASS, 0 hata**. Render gerektiren 8 kontrol NOT TESTED olarak atlandı.

Test kapsamı: model ve bozuk kayıt matrisleri; gerçek world savaş/loot,
barınma, corpse/taming ve boss; menü bağlantıları; actual grid input;
mermi çarpışması; sınıf efektleri; cooldown persistence; map/editor;
settings/audio ve affixli item drop/pickup/save/load.

İncelemede düzeltilenler: bozuk primary'nin sağlam yedeği ezmesi,
resource artıran ekipman çıkarılınca aşırı HP/mana/stamina kalması,
corpse_kind none düşmanlarının öğrenilmiş nekromansi ile diriltilmesi,
süresi dolan tuzağın tetiklenmesi ve oyuncu status süresinin bitmemesi.

## Tamamlanmayan ana şartname kapsamı

- Diğer 17 sınıf ve kalan 408 özgün yetenek; mevcut sınıfların nihai denge/
  animasyon/oyuncu kabulü. Veri tablosu eklemek tamamlanma sayılmaz.
- Çok bölgeli yaşayan açık dünya, tam hikâye/görev zincirleri, çoklu zindan,
  geniş düşman/boss çeşitliliği ve kalıcı NPC gündelik yaşamı.
- Geniş taming/necromancy çeşitliliği, sadakat/eğitim/rol derinliği.
- Kilit açma, hırsızlık, gizlilik, tuzak etkisizleştirme ve geniş define sistemi.
- Çoklu karakter kayıt slotları, hardcore, görünüm özelleştirmesi.
- Nihai 8 yön sprite animasyonları, normal map/gölge/VFX/orkestral müzik;
  mevcut özgün çizimler hedeflenen D2R görsel kalite düzeyi değildir.
- Kapsamlı item/skill/NPC/quest/UI/weather/loot authoring araçlarının tamamı.
- 1080p/60 FPS ölçümü, uzun oturum, tüm çözünürlüklerde kabul, Windows 10
  bağımsız EXE/export doğrulaması. İndirme paketi hazırlanmadı.

Canlı düşmanın anlık HP/konumu ve geçici aktif efektler kaydedilmez.
Mevcut tek slot, v1/v2 uyumluluğu ile korunur. Tamamlanmayan kriterler
ana şartnameden çıkarılmamış, PASS olarak işaretlenmemiştir.
