# DRABLO

Godot 4.7.1 ile geliştirilen, Windows PC hedefli özgün karanlık fantastik ARPG.
**Erken Phase 1 çekirdeği; nihai oyun veya tamamlanmış Phase 1 değildir.**

## Çalıştırma

Godot 4.7.1 ile `project.godot` dosyasını açıp F6 değil **F5** kullanın veya
Windows'ta `play.bat` çalıştırın. Başlatıcı önce `GODOT_EXE` değişkenini,
sonra masaüstündeki `Godot_v4.7.1-stable_win64.exe` dosyasını, ardından PATH'teki
`godot` komutunu dener. Motor projeye dahil değildir.

Ana menü → Yeni Oyun → karakter adı → Külkapı'ya Gir. İlk sınıf Savaşçı.
Doğudaki mezarlıkta dokuz muhafız bulunur. E ile loot toplayın; üçüncü ve
altıncı muhafızdan Rare, dokuzuncudan Epic silah düşer. Bu ilk karşılaşmanın
drop düzeni deterministiktir; nihai olasılıklı loot motoru değildir.

| Tuş | İşlem |
|---|---|
| WASD | Hareket |
| Sol fare | Fare yönüne kılıç saldırısı; basılı tutulabilir |
| 1 | 18 mana harcayan geniş saldırı |
| E | Yakındaki loot'u al; başlangıç sunağında iyileş |
| TAB | 40 hücreli envanter; eşyaya tıkla ve kuşan/kullan |
| U | Karakter ve güç puanı dağıtımı |
| O | Düşman can göstergelerini aç/kapat |
| Fare tekerleği | Kamera yakınlığı |
| F5 | Karakteri kaydet |
| ESC | Menü / devam |

Envanter ve menü oyunu duraklatır. Ölümde sunakta dirilme altının %10'unu
götürür. Otomatik kayıt yoktur. Yeni oyun eski kaydı kendiliğinden silmez;
F5 aynı tek kayıt slotunu günceller ve önceki sürümü `.bak` olarak korur.

## Kayıt

Normal çalıştırmada `%APPDATA%\Godot\app_userdata\DRABLO\character_01.json`.
Sürüm 1 JSON: isim/sınıf, seviye/XP/stat, HP/mana, altın, envanter/ekipman,
konum, yenilen düşmanlar ve yerdeki loot. Bozuk birincil dosyada yedek denenir.
Gelecek sürüm reddedilir. Eski sürüm migrasyonu henüz gerekli değildir/uygulanmadı.
Canlı düşmanların kısmi HP/konumu kaydedilmez; yüklemede doğuş durumuna dönerler.

## Test

```powershell
.\tests\run.ps1
.\tests\run.ps1 -Render
.\tests\run.ps1 -Godot 'D:\Tools\Godot_v4.7.1-stable_win64.exe'
```

Testler kendi `.test-output/` klasöründe kayıt/log üretir, oyuncunun kayıtlarına
dokunmaz. `-Render`, UI testini gerçek GPU ile çalıştırır ve ekran görüntüsü
oluşturur. Otomatik test, manuel oynanış onayı veya 60 FPS ölçümü değildir.

## Mimari ve kapsam

- `data/`: Godot Resource sınıf/eşya verileri.
- `systems/character/`: bağımsız karakter ve envanter durumu.
- `systems/saving/`: doğrulamalı, yedekli kayıt.
- `systems/combat/`: fiziksel aktör, AI, saldırı zamanlaması.
- `systems/loot/`: dünyadaki etkileşimli eşya.
- `scenes/`: ana arayüz, Külkapı haritası ve özgün prosedürel çizimler.
- `tests/`: durum, oynanış, UI regresyon testleri.

Tam hedefler [ana şartnamede](docs/MASTER_REQUIREMENTS.md), ilk uygulama planı
[Phase 1 planında](docs/PHASE_1_PLAN.md), açık işler ve kanıtlar
[geliştirme durumunda](DEVELOPMENT_STATUS.md) tutulur.

