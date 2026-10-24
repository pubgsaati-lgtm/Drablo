# DRABLO — Geliştirme durumu

Tarih: 24 Ekim 2026. Dal: `main`. Aşama: **Phase 1 kısmen uygulanmış ilk çekirdek**.

## Bu teslimde çalışan parçalar

- Ana menü, isim girişi ve bir Savaşçı sınıfı; çalışan kayıt yükleme.
- Külkapı köyü/mezarlık karşılaşması, WASD, fizik çarpışması, takip kamerası/zoom.
- Dokuz düşman; yaklaşma, yerel ayrışma, ön uyarılı/zamanlamalı saldırı,
  HP, ölüm, ceset çizimi. Oyuncu kılıç ve mana harcayan geniş saldırı.
- Gerçek yere düşen ve E ile alınan loot; dolu çantada reddetme.
- 40 tek hücreli eşya kapasitesi; silah takası, görünür kılıç rengi, iksir kullanımı.
- HP/mana küreleri, XP, seviye, güç puanı dağıtma ve hasara etkisi.
- Tek slot kayıt, doğrulama, geçici dosya yazımı, yedek, yedekten kurtarma.
- Ölüm ve altın cezalı dirilme; menülerde simülasyon durur.

## Doğrulama — gerçek sonuçlar

Motor: `4.7.1.stable.official.a13da4feb`. Host: Windows; GPU render:
AMD Radeon RX 9070 XT, OpenGL 3.3 Compatibility. Windows 10 sürümüne özel
uyumluluk testi yapılmadı; host üzerindeki başarı Windows 10 sertifikasyonu değildir.

| Test | Sonuç | Kanıt/kapsam |
|---|---|---|
| GitHub erişimi ve main incelemesi | PASS | Repo klonlandı; başlangıç 2299652; mevcut üç dosya korundu |
| test_core.gd | PASS | 20 kontrol: envanter/ekipman, iksir, XP/stat, doğrulama, disk ve yedek |
| test_gameplay.gd | PASS | 10 kontrol: sahne, zamanlamalı isabet, ölüm, loot, XP/altın, mana |
| test_ui.gd | PASS | 10 kontrol: menü/HUD, fizik hareketi, pause, HUD fare etkileşimi, save/load, ölüm regresyonu |
| Windows GPU açılış/render | PASS | Aynı UI testi headless olmadan çalıştı; ekran görüntüsü incelendi |
| Manuel tüm karşılaşmayı oynama | NOT TESTED | Otomatik test manuel oyuncu testi sayılmaz |
| Düşman saldırısının oyuncuya isabeti/dodge dengesi | NOT TESTED | Kod mevcut; ayrı kabul testi gerekli |
| Bütün engellerde yol bulma / dar kapılar | NOT TESTED | Basit takip var; NavigationAgent pathfinding yok |
| 1080p/60 FPS ve uzun oturum | NOT TESTED | Profil ölçümü yapılmadı |
| Windows 10'a export edilmiş bağımsız EXE | NOT TESTED | Motorla proje çalıştırıldı; export dağıtımı üretilmedi |
| Phase 2–10 tam kabul testleri | NOT TESTED | Bu sistemlerin tamamı mevcut değil |

Güncel toplam: **40 otomatik kontrol, 0 başarısız**. `tests/run.ps1 -Render`
üç paketi çalıştırır, hata çıktısı ve sıfır olmayan exit code durumunda başarısız olur.

İlk ortam denemesinde sandbox içindeki standart APPDATA erişimi Godot log yazımını
engelledi; test APPDATA'sı proje içine alındı. İlk editör importunda güvenli dosya
yazma uyarısı görüldü; bu editör testi PASS olarak raporlanmıyor. Son oyun/test
çalıştırmaları temiz tamamlandı. İlk eksik implementasyon testleri RED idi.

## İnceleme ve düzeltmeler

Bağımsız kod incelemesinde iki bulgu: ölüm → ana menü → devam kilitlenmesi ve
HUD tıklamasının normal saldırı başlatması. İkisi düzeltildi; regresyon
kontrolleri test_ui.gd içinde. Bozuk JSON yükleme motor hata logu oluşturmadan
doğrulanıp yedeğe geçer.

## Asset durumu

Raster/ses paketi eklenmedi. Ağaç, bina, mezar, aktör, kılıç, loot ve küreler
özgün Godot draw çağrılarıdır. Meşalelerde gerçek PointLight2D bulunur.
Nihai sprite animasyonu, normal map, gölge, yağmur, orkestral müzik ve SFX yoktur.
Bu çizimler hedeflenen Diablo II: Resurrected seviyesindeki kalite değildir.

## Açık işler — tamamlandı sayılmayanlar

- Phase 1: kapsamlı oyuncu testi, gezinme AI, daha iyi ilk bölge/görseller/sesler,
  gerçek sınıf önizlemesi, giriş/çıkış ve kayıt kenar durumlarının geniş testleri.
- Envanter: değişken boyutlu grid, drag-drop, stack, kasa, 14 ekipman slotu,
  gereksinimler, tooltip karşılaştırması, rarity filtreleri henüz yok.
- Phase 2: tam stat motoru, skill engine/ağaçları, affix, boss, status effect.
- Phase 3–5: survival, hava/mevsim, party, necromancy, taming uygulanmadı.
- Phase 6: 19 sınıf ve 480 özgün yetenek hedefi bekliyor; veri satırıyla tamamlanmış sayılmayacak.
- Phase 7–8: dünya/define/NPC/crafting ve Toolkit editörleri uygulanmadı.
- Phase 9–10: nihai görsel/ses/performans ve kapsamlı oyuncu kabul testleri bekliyor.
- Ayarlar, keybind, HUD composer, minimap, çoklu kayıt slotu ve hardcore henüz yok.

Sonraki geliştirme: Phase 1 kabul boşluklarını kapat, sanat/animasyon temeli
oluştur, sonra ortak stat/skill motorunu kur. Veri kaynakları Toolkit'in ileride
aynı kaynakları düzenlemesine uygun ayrıldı; Toolkit kendisi yapılmış değildir.

## Değişiklik ve commit kaydı

`6a2bbd1`: Resource veri/durum/kayıt temeli, core test ve teknik plan.
Sonraki oynanış commit'i: scenes/, combat/, loot/, UI testleri, başlatıcı,
test runner, ana şartname ve durum dokümanları. Kesin SHA için `git log --oneline`.
