# DRABLO

Godot 4.7.1 / Windows PC için karanlık fantastik ARPG geliştirme sürümü.
20 sınıf, 60 yetenek ağacı, 480 yetenek; on bağlı bölge, survival, hava,
parti, ganimet ve oyun içeriğini düzenleyen DRABLO Toolkit.
Ana şartnamenin bütün kabul kriterleri henüz karşılanmış değildir.

## Çalıştırma

Godot 4.7.1 ile project.godot açıp F5 veya play.bat kullanın. Motor projeye
 dahil değildir. Yeni oyunda sınıf, görünüm, hardcore ve boş kayıt yuvası
seçilir. K ile yetenek öğrenip 1–9 yuvalarına atayın. E ile hizmetleri,
ganimeti ve geçitleri kullanın. Bölge adları ve geçitler M haritasındadır.

| Tuş | İşlem |
|---|---|
| WASD / Shift / Ctrl | Hareket / koşma / gizlice ilerleme |
| Sol fare veya Boşluk / Q | Temel saldırı / güçlü saldırı |
| 1–9 | Öğrenilmiş atanmış yetenek |
| E / Shift+E | Etkileşim / uygun NPC-kapta hırsızlık veya tuzak |
| R | Necromancer için uygun yakındaki ceset |
| TAB / U / K | Çanta / özellikler / yetenekler |
| B / H / P | Kamp ve ışık / güvenli dinlenme / ekip |
| M / F4 | Bölge haritası ve hızlı seyahat / görevler |
| F3 / O | HUD yerleşimi / düşman bilgileri |
| Alt / Fare tekerleği | Filtreli ganimeti göster / yakınlaştır |
| F5 / ESC | Kaydet / menü |

Çantadaki kitapları sağ tıkla okuyun; bilgi tarifleri veya define ipuçlarını
açar. Yoldaş menüsünden eşya aktarın ve kuşandırın. Meşale/feneri B içindeki
ışık menüsünden doldurun; yağmur açık meşaleyi söndürür. Menüler oyunu duraklatır.

## Kayıt ve araçlar

Sekiz kayıt yuvası %APPDATA%\Godot\app_userdata\DRABLO altında tutulur.
Dolu yuvanın üzerine yeni karakter kurulmaz. Hardcore ölüm kilidi kalıcıdır.
V2 kayıtlar V1 geçişini, ekipman/UUID, sınıf/efekt, bölge/düşman/ganimet,
yoldaş, görev ve iklim durumunu saklar; bozuk primary için sağlam yedek denenir.

Godot editöründeki DRABLO dock'unda Item, Skill, Enemy, Class, Loot,
Survival, Weather ve Map araçları bulunur. Değişiklikler doğrudan oyunun
okuduğu Resource/JSON dosyalarına yazılır; doğrulama ve yedekleme uygulanır.

## Otomatik kontroller

PowerShell: .\tests\run.ps1

Varsayılan headless çalışır ve .test-output altında izole kayıtlar kullanır.
Görsel/oyuncu kabulü, uzun oturum veya 60 FPS bu testlerle kanıtlanmış sayılmaz.
Windows export preset kaynakta bulunur; test çıktıları Git'e eklenmez.

Tam hedef: [ana şartname](docs/MASTER_REQUIREMENTS.md).
Uygulananlar ve açık kriterler: [geliştirme durumu](DEVELOPMENT_STATUS.md).
