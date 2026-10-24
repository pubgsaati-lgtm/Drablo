# DRABLO — FIX-001…017 / Windows Kabul Testi
**Hedef:** Godot 4.7.1, Windows 10, 1280×720 ve 1920×1080.
**Dal:** main. **Kural:** oyun kayıtlarını ve var olan haritaları koru; testsiz PASS yok.

## İlk otomatik test
1. Godot'u ve oyunu kapat, GitHub Desktop üzerinden **Pull origin**.
2. Gerekirse .gd.uid gibi yerel dosyaları silmeden önce klasörü yedekle.
3. `project.godot` dosyasını Godot 4.7.1 ile aç; import bittikten sonra hata panelini kontrol et.
4. PowerShell'i DRABLO kök klasöründe aç ve `./tests/run.ps1` çalıştır.
5. İsteğe bağlı görünür UI testleri: `./tests/run.ps1 -Render`.
6. `F5` ile yeni ve mevcut kaydı ayrı ayrı dene.

## Gerçek oyuncu kabul tablosu
| Kayıt | Adım | PASS koşulu | Başlangıç durumu |
| --- | --- | --- | --- |
| FIX-001 | 20 sınıf arasında geçiş yap | Her sınıf ayırt edilsin; hiçbirinde poz/parça taşması yok | NOT TESTED; nihai sprite setleri eksik |
| FIX-002 | Oyun HUD'unu aç | HP/MP, XP ve 1–9 slotları görünür; Q/TAB/F5 dev butonlar yok | NOT TESTED |
| FIX-003 | Başlangıç haritasında yürü ve M'ye bas | Minimap çevreyi takip eder; yollar/yapılar keşifle belirir | NOT TESTED |
| FIX-004 | Şifacı Selin ve tüccara yaklaş | Etkileşim yazıları HUD'u kapatmaz ve ekrana sığar | NOT TESTED |
| FIX-005 | Külkapı/orman zemininde yürü | Kopuk, her yeri kaplayan kare desen görülmez; çarpışma korunur | NOT TESTED |
| FIX-006 | TAB ile envanteri aç | Eşya ikonları, rarity rengi, 14 ekipman yuvası düzgün görünür | NOT TESTED |
| FIX-007 | Rare/Epic eşyaya tıkla | Ayrıntılar ayrı panelde doğru isim ve nadirlikle görünür; taşma yok | NOT TESTED |
| FIX-008 | P ile 3 iskelet panelini aç | Türkçe tür adları, HP ve komutlar anlaşılır ve tıklanabilir | NOT TESTED |
| FIX-009 | Soğukta/yağmurda bekle | 0 hasar spam'i veya saniyede sürekli hurt animasyonu yok; HP matematiği doğru | NOT TESTED |
| FIX-010 | E ile barınağa gir/çık | Karakter görünür, oda döşemesi ve dönüş noktası doğru | NOT TESTED |
| FIX-011 | Sis hava olayında dolaş | Dev oval lekeler yerine yumuşak atmosfer | NOT TESTED |
| FIX-012 | B ile ateş yak | Alev/kıvılcım hareket ediyor; yakıt/ısınma korunuyor | NOT TESTED |
| FIX-013 | Karakter/görev/kamp/ticaret/parti arayüzlerini aç | Yazılar taşmaz, ESC/geri işlemleri doğru çalışır | NOT TESTED |
| FIX-014 | K ile Necromancer ağacını aç | 24 yetenek, açıklama paneli, ikonlar ve atama okunabilir | NOT TESTED |
| FIX-015 | Kemik Kıymığı büyüsünü kullan | Atış ve çarpma efektleri görünür; görsel gürültü yok | NOT TESTED; nihai özgün VFX eksik |
| FIX-016 | Kül Ormanı'nda kurtları izle | Kurt yerde batmaz; tüm yön ve animasyonlarda hizalanır | NOT TESTED |
| FIX-017 | Kemik Kıymığı ile 10 kez atış yap | Net görünür hedefe atışlar isabet eder; duvardan geçmez | NOT TESTED |

## Yeni test dosyaları
- `tests/test_hotfix_visual_safety.gd`: küçük çevresel hasar yazıları ve efekt kaynakları.
- `tests/test_icon_factory.gd`: item/skill görselleri ve önbellek.
- `tests/test_projectile_hit_assist.gd`: görsel hedef toleransı ve duvar engeli.
- Mevcut `tests/test_projectile.gd`, `tests/test_grid_ui.gd`, `tests/test_hud_composer.gd` çalışmaya devam etmeli.

## Henüz eksik kalan final kalite
- 20 sınıfın her hareket/yön için profesyonel animasyon sprite setleri.
- Tüm mob ve bossların kaliteli özgün atlasları.
- 480 yeteneğin tek tek özgün ikon, cast, impact ve SFX sanat üretimi.
- Bütün UI çözünürlüklerinde oyuncu onayı ve gerçek 1080p/60 FPS stres testi.

**Not:** Kod güncellemesi, görsel kabul veya Windows PASS demek değildir.
