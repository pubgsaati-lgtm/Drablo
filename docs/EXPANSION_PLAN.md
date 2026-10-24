# DRABLO — Devam eden uygulama planı

Kullanıcı tüm ana şartnamenin uygulanmasını, indirme paketi/ara teslim/onay
beklenmeden çalışmaya devam edilmesini istedi. Tek çalışma dalı main.

## Bağımsız altyapılar

1. Survival ve hava modeli: testlerle maruziyet, üşüme, ıslanma, ateş,
   beslenme, hastalık, kayıt. Ardından gerçek dünyaya bağlanacak.
2. RPG motoru: merkezi stat formülleri, Resource skill tanımı, ön koşullar,
   skill point ve cooldown. Gerçek efekt entegrasyonu ayrı doğrulanacak.
3. Grid envanteri: çok hücreli öğeler, stack, ekipman, kasa, transactional
   transfer, kayıt doğrulaması. Mevcut kayıtlara migration uygulanacak.
4. Dünya: engelden dolaşma, summon/companion, gerçek ceset tüketimi, taming,
   kamp/barınak ve çevre görünümü. Her özellik gerçek oyuna bağlanacak.

## Entegrasyon

GameState sürümlü alt modelleri saklar. Eski v1 kayıtlar migrate edilir;
bozuk veriler canlı karaktere uygulanmaz. UI çalışan sistemleri kontrol eder.
Tüm eski testler ve yeni sistem/entegrasyon testleri her commit öncesi çalışır.
Yeni modeller tek başına oyunda tamamlanmış özellik sayılmaz.

## Kabul

Yeni karakter -> savaş -> loot -> gelişim -> çevresel maruziyet -> barınma/
iyileşme -> summon/taming -> kaydet/yükle döngüsünü gerçek sahnede test et.
Sanat, 20 sınıf/480 yetenek, dünyalar ve Toolkit kapsamı ana şartnameden
çıkarılmayacak; tamamlanmayan her alt kriter açık kalacak.

## 24 Ekim entegrasyon sonucu

Yukarıdaki dört altyapı gerçek world/UI ile birleştirildi. Üç sınıfın 72
skill kaydı efekt yürütücüsüne bağlandı. Harita/düşman Toolkit çıktıları
runtime tarafından okunuyor; affixli ganimet eşya kimliğini koruyor.
Kullanıcının son yönlendirmesi gereği görünür/manuel PC testi yapılmadı;
yalnız headless otomatik regresyon kontrolleri kullanıldı. Bütün ana
şartname bitti sayılmaz; güncel açık kriterler DEVELOPMENT_STATUS.md içinde.
