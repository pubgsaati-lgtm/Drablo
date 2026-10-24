# DRABLO canlı test hotfix özeti — 24 Ekim 2026

## Kapsam
Kullanıcı tarafından bildirilen FIX-001–FIX-017 listesinden kodla ele alınabilen maddelere müdahale edildi.
Bu doküman bir PASS belgesi değildir; Windows 10/Godot 4.7.1 üzerinde yeni sürümün açılışı ve görsel testi henüz yapılmadı.

### Kod seviyesinde düzenlenen
- FIX-001: yirmi sınıf için farklı prosedürel renk, kıyafet ve başlık silüetleri. Nihai sprite atlasları değil.
- FIX-002/013: ortak gotik UI teması, daha okunur HUD ve hotbar/HP/MP.
- FIX-003: oyuncu merkezli kompakt mini harita, genişletilmiş yakın alan keşfi.
- FIX-004: yakın NPC etkileşim yazılarını kısaltma ve uzak etiketleri gizleme.
- FIX-005: zemin üzerindeki kopuk kare yol desenini kaldırma ve bütünleşik patika.
- FIX-006/007: envanter kartları, özel eşya açıklama alanı, taşan native tooltip'i kaldırma.
- FIX-008: parti arayüzünde anlaşılır Türkçe minion sınıf etiketleri ve ayrı üye başlıkları.
- FIX-009: küçük sürekli hasar için 0 spam ve hurt animasyonunu engelleme.
- FIX-010: dekorasyon katmanını geriye alma, oda zemin çizimine detay.
- FIX-011: yapay dev sis halkalarını kaldırma.
- FIX-012: kamp ateşine alev/kıvılcım/odun çizimleri.
- FIX-014: üç sütunlu düzenlenmiş skill ağacı ve sabit açıklama alanı.
- FIX-015: prosedürel yeni büyü/mermi/impact efektleri; 480 özgün nihai VFX değil.
- FIX-016: kurt sprite'ın dikey hizalama ve boyut ayarı.
- FIX-017: hedefin görsel gövdesine yönelik tolerans ve duvar kontrolü.

## Açık görsel kabul kriterleri
- 20 sınıf için farklı profesyonel 8 yönlü Idle/Walk/Attack/Cast/Hurt/Death sprite setleri.
- Tüm yaratıklar ve bosslar için final 8 yön animasyonları.
- 480 yetenek için özel ikon, ses, cast, projectile ve impact sanat varlıkları.
- Tüm ekranlar için 720p/1080p, HUD Composer, tooltip, mouse input kabulü.
- Gerçek Windows oyuncu oturumu; melee/projectile ve fizik üzerinden isabet testleri.
- Son sürümün performans, çıkış, kayıt ve scene import testleri.

## Güvenlik
Var olan oyuncu kayıtları, veri ve haritalar silinmedi. Git history force-reset yapılmadı.

## Test sonucu
STATİK KOD DENETİMİ yapılabilir, ancak bu çalışma ortamında Godot 4.7.1 ikilisi bulunmadığından headless/UI/Windows testleri koşulmadı. Bu nedenle hiçbir yeni oyun testi PASS sayılmamalı.

## Yerel test
Godot'u kapat → GitHub Desktop Pull origin → Godot 4.7.1 ile project.godot aç → F5.
Önce ana menü, sınıf seçimi, skill ekranı, envanter, party, sis, kamp ateşi ve büyü isabetini test et.
