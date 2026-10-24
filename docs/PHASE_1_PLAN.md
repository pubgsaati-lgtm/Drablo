# DRABLO — Phase 1 uygulama planı

**Amaç:** Windows üzerinde Savaşçı ile köye giriş, izometrik hareket/çarpışma,
savaş, düşman ölümü, yere loot düşmesi, envanter/ekipman ve kayıt/yükleme döngüsü.

**Yetki ve kapsam:** Kullanıcının 33 bölümlük ana şartnamesi ve doğrudan geliştirmeye
başlama emri esas alınır. Yalnızca `pubgsaati-lgtm/Drablo`, yalnızca `main`.
Mevcut üç dosya korunur. Yeni dal, force push veya yıkıcı Git işlemi yoktur.

**Teknoloji:** Godot 4.7.1, GDScript, Windows PC, Compatibility renderer.
Masaüstündeki motorun gerçek sürümü 4.7.1.stable.official.a13da4feb olarak doğrulandı.

## Mimari ve kararlar

- Resource tabanlı ItemDefinition ve ClassDefinition; kalıcı string ID'ler.
- RefCounted GameState: ilerleme, kaynaklar, envanter ve ekipman doğruluğu.
- SaveStore: sürümlü JSON, doğrulama, geçici dosya ve yedekli değiştirme.
- CharacterBody2D aktörler: gerçek çarpışma, zamanlamalı saldırı, ölüm sinyali.
- World: ilk bölge, düşman/loot yaşam döngüsü, Camera2D.
- UI: ana menü, isim seçimi, HUD, envanter; yalnızca çalışan seçenekler gösterilir.
- İlk görseller özgün prosedürel 2D çizimlerdir; nihai yüksek kaliteli sprite,
  sekiz yön animasyon ve ses üretiminin yerini tuttuğu iddia edilmez.

Alternatifler: Tek dosyada bütün oyun hızlıdır fakat Toolkit genişlemesini zorlaştırır.
ECS ve geniş plugin altyapısı ilk oynanışı geciktirir. Godot sahneleri + Resource
verileri + bağımsız durum modeli bu aşamada tercih edilmiştir.

## Görevler

- [ ] 1. Veri/durum/kayıt: tests/test_core.gd önce; eşya alma, 40 hücre,
  ekipman aktarımı, XP, hatalı kayıt reddi ve kayıt round-trip. Ardından
  systems/character/game_state.gd, systems/saving/save_store.gd ve data kaynakları.
- [ ] 2. Oynanış: tests/test_gameplay.gd önce; gerçek sahnede oyuncu/düşman,
  saldırı zamanlaması, ölüm/loot ve hareket. Ardından scenes/world, actors ve UI.
- [ ] 3. Godot headless import ve iki test paketini çalıştır. Windows render
  açılışı ayrıca denetlenir; manuel oynanış ve performans farklı testlerdir.
- [ ] 4. README, DEVELOPMENT_STATUS ve CHANGELOG: gerçek sonuçlar, açık eksikler,
  sonraki aşamalar. İlgili testler yeşilken küçük commitler ve normal main push.

## Doğrulama komutları

`Godot --headless --path . --editor --quit`

`Godot --headless --path . --script tests/test_core.gd`

`Godot --headless --path . --script tests/test_gameplay.gd`

## Kritik sınır durumları

Çanta doluyken loot kaybolmamalı. Kuşanılan eşya iki yerde olmamalı. Ölüm birden
fazla loot üretmemeli. Bozuk/yeni sürümlü kayıt canlı durumu değiştirmemeli.
Menü açıldığında hareket/saldırı durmalı. Kayıt testleri yalnızca test dosyası kullanmalı.

## Korunan uzun vadeli hedefler

Phase 2 RPG/stat/skill/boss; 3 survival; 4 hava/mevsim/ışık; 5 party/necro/taming;
6 20 sınıf ve 480 özgün yetenek; 7 yaşayan dünya/define/ekonomi; 8 Toolkit;
9 görsel/ses/performans; 10 kapsamlı oyuncu testi. Bunlar ilk çekirdekle
tamamlanmış sayılmaz. Toolkit aynı Resource tanımlarını kullanacaktır.
