# 🔥 DRABLO — ULTIMATE MASTER DEVELOPMENT PROMPT V1.0
## DARK FANTASY · ISOMETRIC ARPG · HARDCORE SURVIVAL · OPEN WORLD
### GODOT 4.7.1 — WINDOWS PC — COMPLETE GAME DEVELOPMENT

# 0. GÖREVİN VE PROJE KURALLARI

Sen profesyonel bir AAA RPG oyun geliştirme ekibisin.

Aynı anda şu görevleri üstlen:

- Game Director
- Senior Godot Developer
- RPG Systems Architect
- Combat Designer
- Survival Systems Designer
- AI & Navigation Programmer
- VFX & Lighting Artist
- UI/UX Designer
- Animation Programmer
- World & Dungeon Designer
- Loot & Economy Designer
- Tools Programmer
- QA & Automated Testing Engineer

**AMACIN:** Diablo II: Resurrected'in karanlık atmosferinden, savaş hissinden, loot düzeninden, karakter gelişiminden ve kullanıcı arayüzünden güçlü biçimde ilham alan; bunun üzerine gerçekçi survival, dinamik hava koşulları, yaşayan açık dünya, necromancy, hayvan evcilleştirme, party, define avcılığı ve gelişmiş RPG sistemleri eklenmiş özgün, kapsamlı ve oynanabilir bir PC oyunu geliştirmek.

Bu oyun bir prototip, HTML arayüzü, konsept çizim veya çalışmayan menülerden ibaret olmayacak.

**OYUN ADI: DRABLO**

## GITHUB — KESİN ÇALIŞMA ALANI

Repository:
https://github.com/pubgsaati-lgtm/Drablo

Repository ID:
`pubgsaati-lgtm/Drablo`

Çalışılacak dal:
`main`

Motor:
**Godot 4.7.1**

Hedef:
**Windows 10 PC**

Grafik:
**2D izometrik, karanlık fantastik, yüksek kaliteli, çok katmanlı ışıklandırma ve animasyon.**

Bu repository doğrudan geliştirme alanındır.

**GIT KURALLARI:**

1. Yalnızca DRABLO repository'sinde çalış.
2. Yalnızca `main` dalını kullan.
3. Başka oyun projelerine, repository'lere veya dallara dokunma.
4. Önce repository içeriğini ve Git durumunu incele.
5. Mevcut içerikleri ve kayıtları koru.
6. `git reset --hard`, `git clean`, force push ve veri kaybına neden olabilecek işlemleri uygulama.
7. Küçük, güvenli, açıklamalı commitler kullan.
8. Her commit öncesinde ilgili oyun testlerini çalıştır.
9. Gerçekte test edilmeyen özelliklere PASS yazma.
10. Kurulu olmayan yazılımı, üretilmemiş asseti veya çalışmayan mekaniği tamamlanmış gösterme.

---

# 1. OYUNUN TEMEL VİZYONU

DRABLO aşağıdaki oyun sistemlerinin birleşimidir:

**DIABLO II + OPEN WORLD + SURVIVAL + NECROMANCY + TAMING + PARTY + TREASURE HUNTING + DYNAMIC WEATHER + LIVING WORLD.**

Oyuncu yalnızca yaratık kesip eşya toplamamalı.

Oyuncu aynı zamanda:

- Açlık ve susuzlukla mücadele etmeli.
- Soğuktan korunmalı.
- Uyumalı, dinlenmeli, hastalıkları tedavi etmeli.
- Yaralanabilmeli ve sakatlanabilmeli.
- Ateş yakabilmeli, yemek pişirebilmeli.
- Terk edilmiş evlerde barınabilmeli.
- Geceleri fener, meşale veya büyü kullanabilmeli.
- Hayvanları evcilleştirebilmeli.
- Ölü yaratıkları ve düşmanları diriltebilmeli.
- Yoldaşlardan bir ekip kurabilmeli.
- Zindanlarda nadir hazineler aramalı.
- Eski haritalardan gizli bölgeler keşfetmeli.
- Lanetli eşyalar bulabilmeli.
- Kasa ve kilit açabilmeli.
- Hırsızlık, gizlilik ve tuzak etkisizleştirme yapabilmeli.
- Giydiği kıyafetlerin sıcaklık ve savunma etkisini hissetmeli.
- Büyü yaparken çevreyi ve hava olaylarını etkileyebilmeli.
- Zaman geçtikçe güçlenen, genişleyen ve değişen bir karakter geliştirebilmeli.

Her sistem diğer sistemlerle etkileşime girmeli.

**Temel tasarım ilkesi:** Birbirinden bağımsız görünen 100 menü değil, birbirine bağlanan ve gerçekten çalışan 100 oyun mekaniği.

---

# 2. ANA OYUN EKRANI VE GÖRSEL ATMOSFER

Görsel ilham: Diablo II: Resurrected.

Fakat bütün grafikler, arayüz tasarımları, ikonlar, karakterler ve sesler DRABLO'ya özgün olacak. Telifli varlıklar kopyalanmayacak.

## Atmosfer

- Gotik ortaçağ mimarisi.
- Yağmur altındaki karanlık köyler.
- Sisli mezarlıklar.
- Devasa ormanlar.
- Kanlı zindanlar.
- Lanetli manastırlar.
- Harabe şatolar.
- Buz tutmuş mağaralar.
- Bataklıklar.
- Ölü ormanlar.
- Derin madenler.
- Terk edilmiş savaş alanları.
- Yeraltı tapınakları.
- Saklı mezarlar ve kriptalar.

## Rendering sistemi

Godot 2D özelliklerinden yararlan:

- Normal map destekli ışıklandırma.
- 2D dinamik ışık ve gölgeler.
- HDR benzeri kontrollü tonlama ve post-process yaklaşımı.
- Islak zemin ve yansıma efektleri.
- Yağmur damlası ve sıçrama efektleri.
- Yerde biriken kar görselleri.
- Sis ve görüş mesafesi.
- Kan izleri ve parçacık efektleri.
- Büyü ışıkları.
- Meşale aydınlatması.
- Ateşin çevresini aydınlatması.
- Ay ışığı.
- Şimşekle anlık çevresel aydınlanma.
- Çatı ve yüksek nesne görünürlük yönetimi.

Sistemler yalnızca ayar ekranında yer almayacak. Oyunda gerçekten görsel sonuç üretecek.

## Kamera

- İzometrik görünüm.
- WASD ile hareket.
- Yakınlaştırma ve uzaklaştırma.
- Kamera takip sistemi.
- İç mekânlarda uygun yakın kamera.
- Engellerin arkasındaki karakteri görünür tutan fade.
- Yüksek nesnelerin karakteri tamamen kapatmaması.
- Akıcı kamera hareketi.
- Kamera sarsıntısı ve vurma geri bildirimi.
- Ayarlanabilir efekt yoğunluğu.

---

# 3. OYUNA GİRİŞ, ANA MENÜ VE KARAKTER OLUŞTURMA

Oyunu açınca etkileyici bir açılış ekranı göster.

## Açılış görseli

Karanlık, yağmurlu bir gece.

Uzakta devasa bir harabe kale, mezarlık, yanan meşaleler ve sisin içinde beliren korkutucu yaratıklar.

Ortada özgün gotik logo:

**DRABLO**

Hareketli arka plan, yıldırım efektleri, ortam sesleri ve karanlık orkestral müzik.

Ana menü:

- Yeni Oyun
- Oyuna Devam Et
- Oyun Yükle
- Karakterlerim
- Ayarlar
- Jenerik
- Çıkış

## Karakter seçim ekranı

20 farklı karakter sınıfı görsel olarak seçilebilir olacak.

Her sınıfın:

- Kendine ait karakter tasarımı.
- Başlangıç kıyafeti.
- Başlangıç silahı.
- Başlangıç özellikleri.
- Kısa hikâyesi.
- Kendine özel savaş animasyonları.
- Özgün skill ağaçları.
- Güçlü ve zayıf yönleri.

Karakter adı seçimi, görünüm seçenekleri ve kayıt slotları bulunacak.

Sınıf seçildiğinde karakterin duruşu, ekipmanı ve kısa bir yetenek tanıtımı gösterilecek.

---

# 4. YİRMİ FARKLI KARAKTER SINIFI

Oyunda tam **20 oynanabilir sınıf** bulunacak.

| No | Sınıf | Uzmanlık |
|---|---|---|
| 1 | Savaşçı | Kılıç, kalkan, dayanıklılık |
| 2 | Barbar | Çift silah, öfke, ezme |
| 3 | Paladin | Kutsal güç, aura, savunma |
| 4 | Kara Şövalye | Lanet, karanlık güç, yaşam emme |
| 5 | Suikastçı | Gizlilik, zehir, kritik vuruş |
| 6 | Haydut | Hırsızlık, kilit açma, tuzak |
| 7 | Okçu | Yay, nişancılık, özel oklar |
| 8 | Avcı | Evcilleştirme, iz sürme, kapan |
| 9 | Büyücü | Ateş, buz, yıldırım |
| 10 | Elementalist | Fırtına, toprak, element kontrolü |
| 11 | Necromancer | İskelet, ölü diriltme, lanet |
| 12 | Şaman | Totem, ruh çağırma, doğa |
| 13 | Druid | Hayvan dönüşümü, bitki, doğa |
| 14 | Rahip | Şifa, arındırma, kutsama |
| 15 | Veba Doktoru | Hastalık, zehir, simya |
| 16 | Kan Büyücüsü | Kan ritüelleri, fedakârlık, yaşam |
| 17 | Savaş Keşişi | Yakın dövüş, meditasyon, ruh |
| 18 | Cadı | Lanet, iksir, karanlık büyü |
| 19 | Muhafız | Ağır zırh, savunma, koruma |
| 20 | Ruh Çağırıcı | Hayaletler, ruh bağları, astral güç |

## Sınıf geliştirme standardı

Her sınıfta:

- 3 farklı uzmanlık ağacı.
- Her uzmanlık ağacında en az 8 anlamlı yetenek.
- Aktif ve pasif yetenekler.
- Yetenek ön koşulları.
- Seviye gereksinimleri.
- Skill puanı harcama.
- Hasar, süre, alan ve maliyet geliştirmeleri.
- Gerçek animasyon ve VFX.
- Yeniden yetenek dağıtma.
- Sınıfa özgü savaş tarzı.

**Hedef içerik: 20 sınıf × 3 ağaç × 8 yetenek = 480 yetenek.**

Yetenekleri kopyala-yapıştır farklı isimlerle çoğaltma. Her sınıfın gerçekten farklı oynanışı olsun.

İçerik üretimini aşamalı tamamla. Bir sınıfın becerilerini sadece veri tablosunda göstermek o sınıfın tamamlandığı anlamına gelmez.

---

# 5. KARAKTER SEVİYESİ, XP VE ATTRIBUTES

## Level sistemi

- Başlangıç seviye 1.
- İlk hedef maksimum seviye 100.
- XP sistemi.
- Seviye arttıkça XP gereksinimi.
- Stat puanları.
- Skill puanları.
- Düşman seviyeleri.
- Bölge seviyeleri.
- Zorluk ölçeklendirme.
- Ölüm cezası.
- İsteğe bağlı hardcore karakter modu.

## Temel özellikler

- Strength
- Dexterity
- Vitality
- Intelligence
- Wisdom
- Willpower
- Endurance
- Luck

## Türetilen özellikler

- Maximum HP
- Maximum Mana
- Stamina
- Physical Damage
- Magical Damage
- Armor
- Block Chance
- Critical Chance
- Critical Damage
- Attack Speed
- Casting Speed
- Movement Speed
- Dodge
- Fire Resistance
- Cold Resistance
- Lightning Resistance
- Poison Resistance
- Curse Resistance
- Disease Resistance

Bütün hesaplamalar merkezî, test edilebilir ve dengelenebilir olmalı.

Ekipman, buff, debuff, çevresel etkiler ve yetenekler aynı stat hesaplama sistemiyle çalışmalı.

---

# 6. DIABLO TARZI ANA HUD

Oyuncunun ana HUD'u Diablo II'nin klasik karanlık gotik hissinden ilham alacak.

## Alt HUD

- Sol tarafta büyük kırmızı HP küresi.
- Sağ tarafta büyük mavi Mana küresi.
- Ortada ana Skill Bar.
- Sağ ve sol aktif yetenek göstergeleri.
- XP barı.
- Hızlı iksir slotları.
- Özel yetenek slotları.
- Cooldown görselleri.
- Saydam yetenek menzili ve hedefleme göstergeleri.

## Üst HUD

- Minimap.
- Aktif görev.
- Status efektleri.
- Hava durumu.
- Oyun saati.
- Mevsim.
- Karakter seviyesi.
- Buff ve Debuff ikonları.

## HUD COMPOSER

Bütün HUD bileşenleri:

- Taşınabilir.
- Ölçeklenebilir.
- Gösterilip gizlenebilir.
- Kişisel yerleşimi kaydedilebilir.
- Farklı ekran çözünürlüklerine uyarlanabilir.

HUD'un tasarımı kaliteli, okunabilir ve karakterin görüşünü kapatmayacak şekilde olmalı.

## Kontroller

- WASD: Hareket.
- TAB: Envanter.
- K: Skill ağacı.
- U: Karakter.
- M: Harita.
- F4: Görevler.
- O: Düşman isim/can göstergesi.
- ESC: Menü.
- E: Etkileşim.
- 1–9: Skill kullanımı.

Tuşlar ayarlardan değiştirilebilir olmalı.

---

# 7. DIABLO TARZI ENVANTER SİSTEMİ

Oyunda gerçek grid tabanlı, karanlık gotik tasarımlı bir envanter olacak.

## Envanter

- 40 veya daha fazla slotluk temel grid.
- Eşyaların farklı alan kaplaması.
- 1×1, 1×2, 2×2, 2×3 ve benzeri boyutlar.
- Sürükle ve bırak.
- İtem karşılaştırması.
- Tooltip.
- Ekipman gereksinimleri.
- Sağ tıkla kullan/kuşan.
- Stacklenebilir eşyalar.
- Kasa ve depo sistemi.
- Eşya ayırma ve birleştirme.
- Otomatik sıralama.
- Eşya kilitleme.
- Çöp ve değerli eşya koruması.

## Ekipman slotları

- Head
- Chest
- Shoulders
- Gloves
- Belt
- Legs
- Boots
- Main Hand
- Off Hand
- Amulet
- Ring 1
- Ring 2
- Cloak
- Relic

Kuşanılan item, normal çanta gridinden çıkıp ilgili ekipman slotuna geçecek.

Karakterin elindeki silah, giydiği zırh, pelerin ve mümkün olan diğer ekipmanlar karakter görseline yansıyacak.

## ITEM RARITY — 5 KADEME

| Kademe | Renk | Özellik |
|---|---|---|
| Common | Gri / beyaz | Temel eşya |
| Rare | Mavi | Rastgele güçlendirmeler |
| Epic | Mor | Güçlü bonuslar |
| Legendary | Altın | Benzersiz özellikler |
| Mythic | Kızıl / özel parıltı | Çok nadir, sıra dışı güç |

Her eşyanın rarity seviyesine göre:

- Arka planı değişsin.
- Çerçevesi değişsin.
- Işık/parıltı efekti değişsin.
- Yere düşünce renkli loot ışığı çıksın.
- Tooltip tasarımı değişsin.
- Gerekirse özel ses efekti çalsın.

Legendary ve Mythic eşyalar görsel ve mekanik olarak özel hissettirmeli.

## Genişletilmiş item özellikleri

- Random affix.
- Prefix / suffix.
- Set item.
- Unique item.
- Socket.
- Rune.
- Gem.
- Enchant.
- Upgrade.
- Durability.
- Repair.
- Item level.
- Minimum level.
- Sınıf gereksinimi.
- Elemental damage.
- Resistance bonusları.
- Skill bonusları.
- Lanetli item.
- Kırık item.
- Tamir edilebilir antika ekipman.

Bütün item tanımları veri dosyaları veya Godot Resource sistemi üzerinden yönetilsin.

---

# 8. LOOT VE DROP SİSTEMİ

Loot sistemi Diablo tarzında olacak.

Düşman öldüğünde:

- Eşyalar fiziksel olarak yere düşecek.
- Altın düşebilecek.
- Silah ve zırh düşebilecek.
- İksir düşebilecek.
- Rune, parşömen, kitap düşebilecek.
- Define haritası düşebilecek.
- Nadir crafting materyalleri bulunabilecek.

## Drop kuralları

- Düşman türü.
- Düşman seviyesi.
- Bölge seviyesi.
- Boss niteliği.
- Oyuncunun luck/magic find değeri.
- Loot tablosu.
- Zorluk seviyesi.
- Nadirlik ağırlıkları.

Bütün bunlar gerçek drop olasılıklarını etkilesin.

## Loot filtre sistemi

Oyuncu:

- Common gizle.
- Rare ve üzerini göster.
- Sadece Legendary göster.
- Sadece kendi sınıfına ait itemleri vurgula.
- Değerli malzemeleri işaretle.

gibi filtreler ayarlayabilsin.

Drop edilen itemin adı ve renkli göstergesi yerde görünür olsun.

Aynı itemin farklı statlara sahip varyantları üretilebilsin.

---

# 9. GERÇEK ZAMANLI SAVAŞ SİSTEMİ

Hedef, Diablo II'nin akıcı ve sert savaş hissinden ilham alan modern bir ARPG sistemi.

## Combat özellikleri

- Yakın dövüş.
- Uzak menzil.
- Büyü.
- AoE.
- Projectile.
- Melee hitbox.
- Kritik hasar.
- Block.
- Dodge.
- Stagger.
- Knockback.
- Stun.
- Poison.
- Bleed.
- Burn.
- Freeze.
- Shock.
- Curse.
- Lifesteal.
- Manasteal.
- Damage over Time.
- Resistance.
- Armor penetration.
- Elemental interactions.

Vuruşlar gerçek animasyon, ses, etki ve hasar bildirimiyle desteklensin.

Bir yaratığın saldırması sadece HP düşürmesin; gerçek saldırı animasyonu ve isabet algılama gerçekleşsin.

## Düşman HP barı

Diablo II tarzında:

- Üstte düşman adı.
- Altında belirgin HP barı.
- Elite/Boss farkı.
- Element direnci simgeleri.
- Boss phase bilgisi.
- Hasar alırken HP değişim animasyonu.

Düşman adı ve HP görünürlüğü ayarlanabilir.

---

# 10. MOB, ELITE VE BOSS SİSTEMİ

Oyunda farklı düşman sınıfları olacak:

- Normal mob.
- Champion.
- Elite.
- Unique.
- Mini Boss.
- World Boss.
- Dungeon Boss.

## AI

- Görüş ve duyma.
- Algılama mesafesi.
- Devriye.
- Oyuncuyu takip etme.
- Saldırı menzili.
- Geri çekilme.
- Grup saldırısı.
- Kuşatma.
- Yardım çağırma.
- Kaçma.
- Ev ve mağara alanlarında davranış.
- Gece ve gündüz davranış farkları.
- Saldırı animasyonuyla senkronize damage.
- Ölüm animasyonu.
- Ceset oluşturma.
- Loot bırakma.
- Respawn süresi.

Moblar birbirlerinin içine girip üst üste binmemeli. Kontrolsüz şekilde birbirlerini itmemeli.

Yol bulma, yerel kaçınma, spawn aralığı ve çarpışma katmanları düzgün düzenlenmeli.

## Boss mekanikleri

- Birden fazla phase.
- Phase geçiş animasyonları.
- Özel yetenekler.
- Çağırdığı minionlar.
- Alan saldırıları.
- Zayıf noktalar.
- Enrage.
- Özel loot.
- Hikâye bağlantısı.

---

# 11. PARTY VE COMPANION SİSTEMİ

DRABLO'nun en önemli sistemlerinden biri.

Oyuncu bir ekip kurabilecek.

## Party özellikleri

- Oyuncu + başlangıçta en fazla 3 aktif companion.
- Daha fazla yoldaş kapasitesi için genişletilebilir tasarım.
- Takip etme.
- Bekleme.
- Savunma.
- Saldırma.
- Hedef seçme.
- Pozisyon alma.
- Uzakta kalınca güvenli toparlanma.
- Formation.
- Party HP göstergeleri.
- Companion ekipmanı.
- Companion level.
- Companion skill.
- Companion envanteri.
- Yaralanma ve iyileştirme.
- Ölüm ve diriltme.
- Sadakat ve moral.

Companion AI oyuncuya engel olmamalı, dar kapılarda kilitlenmemeli.

## Emir sistemi

- Beni takip et.
- Burada bekle.
- Bu hedefe saldır.
- Beni koru.
- Geri çekil.
- Pasif kal.
- Alanı araştır.

Partide farklı sınıflar kendi rollerini uygulayabilsin.

Örneğin Muhafız tanklık, Rahip şifa, Okçu uzak menzil desteği yapabilsin.

---

# 12. NECROMANCY — ÖLÜ DİRİLTME

Necromancer gerçekten ölülerden ordu kurabilecek.

## Mekanikler

- Ceset seçme.
- İskelet diriltme.
- Zombi diriltme.
- Ölü savaşçı diriltme.
- Ruh çağırma.
- Lanetli ceset patlatma.
- Cesetten kaynak toplama.
- Minion geliştirme.
- Minionlara emir verme.
- Minion HP.
- Minion süresi.
- Diriltme maliyeti.
- Özel elite ceset etkileşimleri.

Her ceset her büyüye uygun olmayabilir.

Cesedin türü, bozulma durumu ve büyücünün yeteneği sonucu etkileyebilmeli.

Diriltilen varlık gerçek sprite, animasyon, çarpışma, hareket, AI ve hasar sistemine sahip olacak.

**Ölü diriltme kesinlikle görsel numaradan ibaret olmayacak.**

---

# 13. HAYVAN EVCİLLEŞTİRME VE TAMING

Avcı, Şaman ve Druid gibi sınıflar doğadaki canlılarla etkileşime geçebilecek.

Örnek:

- Kurt.
- Ayı.
- Domuz.
- Dev örümcek.
- Yırtıcı kuş.
- Karanlık kurt.
- Fantastik yaratıklar.

## Taming sistemi

- Hayvanı sakinleştirme.
- Yem verme.
- Güven kazanma.
- Skill gereksinimi.
- Başarı olasılığı.
- Evcilleştirme ilerlemesi.
- Başarısızlık riski.
- Sadakat.
- Açlık.
- Sağlık.
- Hayvanın savaşta gelişmesi.
- Hayvana komut verme.
- Aktif pet slotu.
- Pet depolama/çağırma.

Hayvanların animasyonları ve davranışları türlerine göre farklı olsun.

Pet ve Necromancer minionları aynı genel summon/companion altyapısını kullanabilsin ama ayrı kurallara sahip olsun.

---

# 14. HARDCORE SURVIVAL — TEMEL HAYATTA KALMA

**Bu bölüm oyun için kritik.**

Survival göstergeleri dekoratif değil, doğrudan oynanışı etkileyen gerçek sistemler olmalı.

## Temel ihtiyaçlar

| Durum | Oynanışa etkisi |
|---|---|
| Açlık | Stamina yenilenmesi düşer; ilerlerse HP kaybı |
| Susuzluk | Dayanıklılık ve hareket hızı düşer |
| Dehidrasyon | Ağır stat kaybı, bilinç kaybı ve ölüm riski |
| Uykusuzluk | Konsantrasyon, büyü gücü ve isabet düşer |
| Yorgunluk | Saldırı ve hareket performansı düşer |
| Üşüme | Hareket ve saldırı hızı azalır |
| Hipotermi | Ağır yavaşlama, HP kaybı, ölüm |
| Aşırı sıcak | Su tüketimi ve stamina kaybı artar |
| Hipertermi | Bayılma ve ölüm riski |
| Hastalık | Türüne göre farklı kalıcı/geçici etkiler |
| Zehirlenme | Zaman içinde hasar ve performans kaybı |
| Kanama | Tedavi edilene kadar HP kaybı |
| Enfeksiyon | Tedavi edilmezse ağırlaşır |
| Kırık kemik | Hareket ve saldırı kısıtlaması |
| Burkulma | Hareket hızı ve dodge düşer |
| Yanık | Hasar, ağrı ve hassasiyet |
| Donma yarası | Uzuv performansı bozulur |
| Psikolojik korku | İsabet, mana ve algı etkilenebilir |
| Lanet | Büyüsel ve fiziksel olumsuzluklar |

Bunların bütün eşiklerini ve etkilerini veri odaklı yap.

İhtiyaçların artış hızı dengeli olmalı. Oyuncu her dakika yemek yemek zorunda kalmamalı; fakat tehlikeyi önemsemeli.

## Hastalık ilerleme sistemi

Hastalıklar aşamalı olsun.

Örnek:

**Islak Kıyafet + Soğuk Hava + Uzun Süre Maruz Kalma**

1. Vücut ısısı düşer.
2. Üşüme başlar.
3. Hareket hızı azalır.
4. Hipotermi riski yükselir.
5. Barınma ve ısınma olmazsa hayati tehlike ortaya çıkar.

Hastalık tetikleme sistemi yalnızca rastgele zar atma olmasın; maruziyet ve bağışıklık gibi değerlerle ilişkili olsun.

## Tedavi sistemi

- Bandaj.
- Merhem.
- İlaç.
- Şifalı bitki.
- İksir.
- Büyüyle tedavi.
- Uyku.
- Dinlenme.
- Yiyecek.
- Isınma.
- Hastalık türüne özel tedaviler.

Bazı hastalıklar yalnızca uygun bilgi, reçete veya skill ile tedavi edilsin.

---

# 15. GERÇEKÇİ HAVA OLAYLARI VE MEVSİMLER

Oyunda dört mevsim ve dinamik hava motoru olacak.

## Hava olayları

- Hafif yağmur.
- Şiddetli yağmur.
- Gök gürültüsü.
- Yıldırım.
- Elektrik fırtınası.
- Yoğun sis.
- Hafif kar.
- Kar fırtınası.
- Tipi.
- Sert rüzgâr.
- Sıcak hava dalgası.
- Soğuk hava dalgası.
- Dolu.
- Buzlanma.
- Çamurlanma.

## MEVSİM KURALLARI

Mevsim ve biyom birbirine uyumlu olacak.

Örneğin normal ılıman bölgede yaz ortasında rastgele tipi başlamayacak.

Yüksek dağlarda mevsim dışında kar olabilir.

Hava durumu:

- Bölge sıcaklığı.
- Mevsim.
- Günün saati.
- Rakım.
- Biyom.
- Önceki hava koşulları.

ile hesaplanmalı.

## Oyuna doğrudan etkiler

### YAĞMUR

- Oyuncu ıslanır.
- Kıyafetlerin ıslaklık değeri artar.
- Zemin görünümü değişir.
- Ateş yakmak zorlaşır.
- Görüş etkilenebilir.
- Su birikintileri oluşur.
- Yıldırım büyüsüyle özel etkileşim gerçekleşebilir.

### KAR

- Soğuk maruziyeti artar.
- Zeminde kar görünür.
- Ayak izleri oluşabilir.
- Hareket zorlaşabilir.
- Uygun kıyafet daha önemli hale gelir.

### TİPİ

- Görüş ciddi azalır.
- Rüzgâr ve soğuk artar.
- Açık alanda hayatta kalmak zorlaşır.
- Düşman algılama davranışları etkilenir.
- Oyuncu sığınak aramaya ihtiyaç duyar.

### FIRTINA

- Rüzgâr efekti.
- Ağaç ve çevre animasyonları.
- Uçuşan yaprak ve toz.
- Şiddetli yağmur.
- Gök gürültüsü.
- Yıldırım düşmesi.

### YILDIRIM

Gerçek çevresel olay olarak tasarla:

- Dünya üzerindeki uygun bölgelere düşebilir.
- Anlık güçlü ışık üretir.
- Ses mesafeye bağlı gecikmeli duyulabilir.
- Yakındaki canlılara tehlike oluşturabilir.
- Çok nadiren çevresel yangın başlatabilir.
- Oyuncunun yıldırım direnci hasarı etkiler.

Oyuncuya düşen yıldırım aşırı rastgele, kaçınılmaz ve adaletsiz ölüm sistemine dönüşmesin.

Çevresel tehlike önceden anlaşılabilir ve yönetilebilir olmalı.

## İç ve dış mekân farkı

İç mekâna girildiğinde:

- Doğrudan yağmur/kar maruziyeti kalkar.
- İç sıcaklık hesaplanır.
- Şömine ve soba ısınma sağlar.
- Islak kıyafet zamanla kuruyabilir.
- Ortam sesleri değişir.
- Dış hava pencerelerden veya girişlerden görsel olarak algılanabilir.

---

# 16. KAMP, BARINMA, UYKU VE YEMEK

Oyuncu doğada hayatta kalabilmeli.

## Kamp sistemi

- Kamp ateşi kurma.
- Yakacak toplama.
- Çadır.
- Basit yatak.
- Uyku tulumu.
- Meşale.
- Sığınak.
- Kamp ekipmanı.
- Ekipman tamiri.
- Yemek pişirme.

## Etkileşimler

- Otur.
- Yat.
- Uyu.
- Dinlen.
- Ye.
- İç.
- Yak.
- Söndür.
- Tamir et.
- Pişir.
- İncele.
- Topla.

## Uyku

Uyku:

- Yorgunluğu giderir.
- Bazı iyileşmeleri hızlandırır.
- Zamanı ilerletir.
- Güvensiz bölgelerde risk oluşturabilir.

## Yiyecek sistemi

- Et.
- Balık.
- Meyve.
- Sebze.
- Ekmek.
- Çorba.
- Şifalı yemek.
- Bozulabilir gıda.
- Kirli su.
- Temiz su.

Yiyeceklerin açlık, susuzluk, sıcaklık ve hastalıkla ilişkili etkileri olsun.

---

# 17. GİZLİLİK, HIRSIZLIK, KİLİT AÇMA VE GÖRÜNMEZLİK

Oyunda sadece dövüş değil, alternatif oyun yolları da bulunacak.

## Stealth

- Çömelme.
- Sessiz hareket.
- Görüş konisi.
- Düşman duyma sistemi.
- Karanlıkta saklanma.
- Gürültü.
- Arkadan yaklaşma.
- Gizli saldırı.
- Görünmezlik büyüsü.
- Görünmezliği bozan durumlar.

## Hırsızlık

- NPC cebinden eşya çalma.
- Sandık açma.
- Kilitli kapı açma.
- Kilit kırma.
- Maymuncuk.
- Tuzak fark etme.
- Tuzak etkisizleştirme.
- Gizli kasa açma.

## Beceri sistemi

Hırsızlık ve kilit açma:

- Karakter statı.
- Skill seviyesi.
- Kullanılan araç.
- Hedef zorluğu.
- Görüş ve güvenlik koşulları.

ile ilişkili olmalı.

NPC hırsızlığı fark ederse tepki vermeli.

---

# 18. BÜYÜ VE SKILL ANİMASYON MOTORU

Büyüler yalnızca HP azaltan görünmez hesaplamalar olmayacak.

Her aktif skill şu bileşenleri desteklesin:

- Cast animation.
- Cast time.
- Projectile.
- VFX.
- Impact VFX.
- SFX.
- Hitbox.
- AoE.
- Damage calculation.
- Cooldown.
- Status effect.
- Resource cost.
- Interrupt.
- Resistance interaction.

Örnek büyüler:

- Fireball.
- Blizzard.
- Chain Lightning.
- Meteor.
- Frost Nova.
- Poison Cloud.
- Bone Spear.
- Raise Dead.
- Blood Explosion.
- Summon Wolf.
- Shadow Step.
- Invisibility.
- Holy Shield.
- Healing Circle.
- Earthquake.
- Lightning Storm.

Bütün bu büyüler ortak bir yetenek motoruyla geliştirilebilir olsun.

Yeni büyü oluşturulurken motorun ana kodu yeniden yazılmasın.

---

# 19. DEFINE, ANTİK HARİTA VE KEŞİF SİSTEMİ

Oyuna gerçek bir define avcılığı sistemi ekle.

## Define unsurları

- Eski haritalar.
- Parşömenler.
- Şifreli belgeler.
- Kırık tabletler.
- Gizli ipuçları.
- Kayıp günlükler.
- Antik semboller.
- Gömülü sandıklar.
- Gizli mezarlar.
- Lanetli defineler.
- Zindan anahtarları.
- Saklı geçitler.
- Gizli odalar.

## Define keşif döngüsü

1. Oyuncu bir harita veya parşömen bulur.
2. Haritadaki ipucunu inceler.
3. Gerçek oyun dünyasında ilgili konumu arar.
4. Çevresel ipuçları ve keşif becerilerini kullanır.
5. Gerekirse kazı veya mekanizma etkileşimi yapar.
6. Define sandığına ulaşır.
7. Tuzak, düşman veya lanetle karşılaşabilir.
8. Gerçek loot kazanır.

## Define kalitesi

- Basit define.
- Nadir define.
- Kraliyet hazinesi.
- Lanetli hazine.
- Efsanevi hazine.
- Mythic hazine.

Define sistemi farklı haritalara ve yeni bölgelere kolayca genişletilebilir olacak.

---

# 20. AÇIK DÜNYA, HARİTALAR VE ZİNDANLAR

Oyunda keşfedilebilir, birbirine bağlı bölgeler bulunsun.

## Başlangıç bölge hedefleri

1. Karanlık başlangıç köyü.
2. Lanetli orman.
3. Eski mezarlık.
4. Terk edilmiş manastır.
5. Bataklık.
6. Harabe kale.
7. Karlı dağ.
8. Yeraltı kriptası.
9. Maden ve mağara ağı.
10. Büyük boss zindanı.

Bölgeler arasında yolculuk yapılabilecek.

## Dünya özellikleri

- Bölge seviyeleri.
- Biyomlar.
- Mevsimler.
- Rastgele karşılaşmalar.
- Dünya bossları.
- Gizli alanlar.
- Yol kenarı olayları.
- NPC kampları.
- Gündüz/gece farklılıkları.
- İç ve dış mekân geçişleri.
- Hızlı seyahat noktaları.
- Harita keşif sistemi.
- Minimap.
- Dünya haritası.
- Fog of War.

## Zindan özellikleri

- Kapılar.
- Kilitler.
- Anahtarlar.
- Sandıklar.
- Tuzaklar.
- Boss odaları.
- Gizli odalar.
- Ayrı katlar.
- Çıkış ve giriş bağlantıları.
- Özel loot.
- Zindan sıfırlama/yenilenme kuralları.

Zindandan çıkan oyuncu doğru giriş kapısının önüne dönmeli, rastgele başlangıç noktasına gönderilmemeli.

---

# 21. YAŞAYAN DÜNYA VE NPC SİSTEMİ

NPC'ler yalnızca sabit duran mağaza tabelaları olmayacak.

## NPC davranışları

- Günlük rutin.
- Ev ve iş alanı.
- Uyku.
- Ticaret.
- Konuşma.
- Görev verme.
- Tehlikeden kaçma.
- Saldırıya tepki.
- Hırsızlık fark etme.
- Hava koşullarına tepki.
- Barınak arama.
- Akşam evine dönme.

## Diyalog

- Dallanan konuşmalar.
- Görev bağlantıları.
- Oyuncu seçimleri.
- Sınıfa özel konuşma seçenekleri.
- İtibar ve ilişki etkileri.
- Ticaret.
- Özel bilgi veya define ipuçları.

## Ticaret

- Satın al.
- Sat.
- Tamir.
- Craft.
- İksir.
- Rune.
- Malzeme.
- Depo.
- Özel tüccarlar.

Ekonomi dengeli ve kayıt sistemiyle uyumlu olmalı.

---

# 22. CRAFTING, SİMYA, TAMİR VE BİLGİ ÖĞRENME

## Crafting

- Silah yapımı.
- Zırh yapımı.
- İksir yapımı.
- Bandaj.
- Kamp eşyası.
- Rune birleştirme.
- Gem kullanma.
- Enchant.
- Repair.
- Upgrade.

## Bilgi sistemi

Oyuncu kitap ve parşömenlerden bilgi öğrenebilsin.

Örnek:

Bir tıp kitabı okunur.

Yeni bilgi açılır:

**Yara Pansumanı**

Gerekli materyaller:

- Temiz kumaş.
- Şifalı bitki.
- Temiz su.

Oyuncu artık uygun koşullarda pansuman üretebilir.

Başka bir kitap:

**Donma Yaraları Tedavisi**

Başka bir kitap:

**Antik Mühür Kırma**

Bu bilgiler character progression sistemine kaydedilsin.

Kitaplar gerçek okunabilir sayfalardan oluşsun.

---

# 23. ANİMASYON VE EKİPMAN GÖRSELLERİ

Karakterler yalnızca sabit PNG olmayacak.

## Sekiz yön

- North.
- Northeast.
- East.
- Southeast.
- South.
- Southwest.
- West.
- Northwest.

## Temel animasyonlar

- Idle.
- Walk.
- Run.
- Attack.
- Cast.
- Hurt.
- Death.
- Block.
- Dodge.
- Interact.
- Sit.
- Sleep.

Gereken karakter ve yaratık türlerinde farklı animasyon setleri uygulanabilsin.

## Ekipman görünürlüğü

Oyuncunun:

- Kılıcı.
- Baltası.
- Asası.
- Yay ve oku.
- Kalkanı.
- Miğferi.
- Zırhı.
- Cübbesi.
- Pelerini.

oyun görünümünde uygun şekilde yer alsın.

Ekipman değişince karakterin dış görünüşü de değişebilmeli.

Katmanlı sprite veya uygun görsel ekipman sistemi kullan.

Animasyonların her yönde doğru çalışması sağlansın.

---

# 24. DRABLO TOOLKIT — EN ÖNEMLİ GELİŞTİRME ARACI

**Bu oyunla birlikte oyunun içeriğini büyütebileceğimiz profesyonel bir geliştirme Toolkit'i de oluştur.**

Godot Editor içine entegre plugin/dock sistemi veya ayrı editör sahnesi kullanılabilir.

Ancak Toolkit gerçek oyun verileriyle aynı kaynağı kullanmalı.

## 24.1 ITEM MAKER

- Item oluştur.
- İsim ver.
- Görsel ekle.
- Rarity seç.
- Stat ekle.
- Ekipman slotu seç.
- Kullanım şartı belirle.
- Fiyat belirle.
- Drop tablosuna bağla.
- Önizleme.
- Kaydet.
- Düzenle.
- Kopyala.
- Güvenli sil.
- Oyunda test et.

## 24.2 SKILL MAKER

- Yeni yetenek oluştur.
- Sınıf seç.
- Skill ağacı seç.
- Icon ekle.
- Animasyon ekle.
- Projectile seç.
- AoE ayarla.
- Mana maliyeti.
- Cooldown.
- Damage.
- Buff/Debuff.
- Status effect.
- Level scaling.
- Ön koşul.
- Önizleme.
- Play/Pause.
- Animasyon hız kontrolü.
- Oyunda test.

## 24.3 MOB/BOSS MAKER

- Yeni yaratık ekle.
- Sprite import.
- 8 yön desteği.
- Idle/Walk/Attack/Hurt/Death önizlemesi.
- HP, damage, speed.
- AI tipi.
- Aggro mesafesi.
- Skill ekleme.
- Loot tablosu.
- Respawn süresi.
- Boss phase oluşturma.
- Animasyon önizlemesi.
- Play/Pause.
- Hız değiştirme.
- Spawn noktasına yerleştirme.
- Haritada canlı test.

## 24.4 CLASS MAKER

- Yeni sınıf oluştur.
- Sınıf ikonları.
- Başlangıç statları.
- Başlangıç ekipmanı.
- Skill ağaçları.
- Uzmanlıklar.
- Sınıf pasifleri.
- Sınıf açıklaması.
- Karakter seçim ekranına otomatik kaydet.

## 24.5 SURVIVAL EFFECT MAKER

- Yeni status effect oluştur.
- Açlık, hastalık, üşüme, zehir vb.
- Süre.
- Etki şiddeti.
- Stat modifier.
- Başlangıç koşulu.
- İlerleme.
- Tedavi koşulu.
- UI ikonu.
- VFX.
- Test.

## 24.6 WEATHER MAKER

- Yeni hava olayı oluştur.
- Yağış yoğunluğu.
- Rüzgâr.
- Sıcaklık.
- Sis.
- Yıldırım sıklığı.
- Mevsim koşulları.
- Bölge koşulları.
- Survival etkisi.
- Görsel önizleme.
- Canlı hava testi.

## 24.7 LOOT MAKER

- Loot tablosu.
- Rarity oranları.
- Drop ağırlıkları.
- Bölge seviyesi.
- Mob bağlantısı.
- Boss bağlantısı.
- Item pool.
- Olasılık önizlemesi.
- Binlerce simülasyonla drop dağılımı testi.

## 24.8 MAP & DUNGEON MAKER

- Harita oluştur.
- Terrain çiz.
- Zemin kapla.
- Duvar çiz.
- Asset yerleştir.
- Ölçekle.
- Döndür.
- Katman ayarla.
- Çarpışma alanı.
- Kapı bağlantısı.
- İç mekân oluştur.
- Spawn alanı.
- Mob yerleştir.
- Sandık yerleştir.
- Define konumu.
- Işık ayarı.
- Hava bölgesi.
- Playtest.
- Undo/Redo.

Asset yerleştirirken dosyaların gerçek görsel önizlemeleri bulunmalı.

Toolkit'in her bölümü sonradan yeni içerik eklemeyi kolaylaştırmalı.

---

# 25. MODÜLER KOD MİMARİSİ

Oyunun bütün çekirdek sistemlerini ayrıştır.

Önerilen proje organizasyonu:

```text
Drablo/
├── project.godot
├── README.md
├── play.bat
├── DEVELOPMENT_STATUS.md
├── CHANGELOG.md
├── docs/
├── assets/
│   ├── characters/
│   ├── monsters/
│   ├── bosses/
│   ├── equipment/
│   ├── items/
│   ├── icons/
│   ├── terrain/
│   ├── buildings/
│   ├── interiors/
│   ├── vfx/
│   ├── ui/
│   ├── music/
│   └── sfx/
├── scenes/
│   ├── menus/
│   ├── characters/
│   ├── world/
│   ├── interiors/
│   ├── dungeons/
│   ├── enemies/
│   └── ui/
├── systems/
│   ├── character/
│   ├── attributes/
│   ├── combat/
│   ├── skills/
│   ├── inventory/
│   ├── equipment/
│   ├── loot/
│   ├── party/
│   ├── necromancy/
│   ├── taming/
│   ├── survival/
│   ├── weather/
│   ├── day_night/
│   ├── quests/
│   ├── treasure/
│   ├── crafting/
│   ├── economy/
│   ├── ai/
│   └── saving/
├── data/
│   ├── classes/
│   ├── skills/
│   ├── items/
│   ├── loot_tables/
│   ├── enemies/
│   ├── statuses/
│   ├── weather/
│   ├── recipes/
│   ├── quests/
│   └── maps/
├── addons/
│   └── drablo_toolkit/
└── tests/
```

Bu yapı örnektir. Daha iyi bir Godot mimarisi uygunsa iyileştir, fakat modülerlikten vazgeçme.

## Temel mühendislik kuralları

- Data-driven yapı.
- Godot Resource kullanımı.
- Unique ID sistemi.
- Event/signal tabanlı iletişim.
- Gereksiz singleton kullanımından kaçınma.
- Modüller arası düşük bağımlılık.
- Veri doğrulama.
- Test edilebilir formüller.
- Save migration.
- Resource caching.
- Object pooling.
- Bölgesel AI optimizasyonu.
- Animasyon ve VFX performans yönetimi.

---

# 26. KAYDETME VE YÜKLEME

Oyun aşağıdaki verileri korusun:

- Karakter.
- Sınıf.
- Level.
- XP.
- Stat puanları.
- Skill ağaçları.
- Envanter.
- Kuşanılan ekipman.
- Eşya özellikleri.
- Kasa.
- Altın.
- Craft bilgileri.
- Hastalıklar.
- Açlık.
- Susuzluk.
- Yorgunluk.
- Aktif status effectler.
- Party üyeleri.
- Companion gelişimi.
- Evcilleştirilmiş hayvanlar.
- Aktif summonlar için uygun kayıt kuralları.
- Harita konumu.
- Açılmış kapılar.
- Tamamlanan görevler.
- Define keşifleri.
- Oyun saati.
- Mevsim ve hava durumu.
- Dünya ilerlemesi.

Kayıtlar bozulmaya karşı doğrulansın.

Atomik yazma, yedekleme ve sürüm geçişi uygulanmalı.

Yeni sürümler eski kayıtları mümkün olduğunca açabilmeli.

---

# 27. SES VE MÜZİK

Atmosferi güçlendirecek özgün veya uygun lisanslı sesler kullan.

- Karanlık orkestral müzik.
- Köy atmosferi.
- Zindan ambiyansı.
- Yağmur sesi.
- Rüzgâr.
- Uzak gök gürültüsü.
- Yakın yıldırım.
- Kar fırtınası.
- Orman sesleri.
- Ayak sesleri.
- Metal zırh.
- Silah çarpışması.
- Büyü sesleri.
- Yaratık sesleri.
- Loot düşme.
- Legendary drop sesi.
- Menü ve UI sesleri.

SFX, müzik ve ambiyans ses seviyeleri ayrı ayarlanabilsin.

---

# 28. PERFORMANS VE KALİTE

Oyunu gereksiz görsel efektlerle çalışamaz hale getirme.

Hedef:

- Windows 10 üzerinde oynanabilir performans.
- 1080p için 60 FPS hedefi.
- Büyük haritalarda makul bellek kullanımı.
- Çok sayıda düşmanda kontrollü AI.
- Particle optimizasyonu.
- Object pooling.
- Texture yönetimi.
- Görünmeyen varlıkları uygun şekilde uyutma.
- Profiling.
- Gereksiz işlem tekrarlarını azaltma.

## Grafik ayarları

- Düşük.
- Orta.
- Yüksek.
- Ultra.

Ayrıca:

- Resolution.
- Fullscreen.
- VSync.
- Shadow quality.
- Particle density.
- Weather intensity.
- Post-processing.
- Camera effects.
- UI Scale.
- Audio.
- Keybinds.

---

# 29. GERÇEK OYUN TESTLERİ VE KABUL KRİTERLERİ

Aşağıdaki işlemler yalnızca menüde görünmekle değil, oyun içinde çalışmakla doğrulanacak.

## Karakter

- Yeni karakter oluştur.
- Sınıf seç.
- Oyuna başla.
- Yürü.
- Saldır.
- Level atla.
- Stat artır.
- Skill aç.
- Skill kullan.
- Oyunu kaydet/yükle.

## Envanter

- Item düşür.
- Item al.
- Kuşan.
- Karakter görüntüsünün değişimini kontrol et.
- Çıkar.
- Kasa içine koy.
- Tekrar al.
- Rarity rengini kontrol et.

## Savaş

- Mob saldırısı.
- Oyuncu saldırısı.
- Hasar.
- HP düşmesi.
- Mob ölümü.
- Loot oluşması.
- Boss phase.
- Skill animasyonu.
- Status effect.

## Survival

- Aç kal.
- Susuz kal.
- Yorul.
- Uyuma.
- Soğukta bekle.
- Hipotermi oluşumunu kontrol et.
- Ateş yak.
- Isın.
- Hastalan.
- Tedavi ol.

## Hava

- Yağmur başlat.
- Islanma değerini kontrol et.
- Fırtına başlat.
- Şimşek oluştur.
- Kar başlat.
- Tipi oluştur.
- Görüş etkisini kontrol et.
- İç mekâna gir.
- Dış maruziyetin durduğunu doğrula.

## Party

- Companion al.
- Takip ettir.
- Beklet.
- Savaştır.
- İyileştir.
- Öldür.
- Uygun yöntemle dirilt.

## Necromancy

- Düşman öldür.
- Cesedi seç.
- Raise Dead kullan.
- Minion oluştur.
- Miniona saldırı emri ver.
- Minionun gerçek hasar verdiğini doğrula.

## Taming

- Vahşi hayvan bul.
- Evcilleştir.
- Takip ettir.
- Savaştır.
- Kaydet/yükle sonrası korunduğunu doğrula.

## Define

- Harita bul.
- İpucu oku.
- Konumu keşfet.
- Sandık aç.
- Define lootunu al.
- Kayıt sonrası keşif ilerlemesini doğrula.

## Toolkit

- Yeni skill oluştur.
- Karaktere bağla.
- Oyunda kullan.
- Yeni item oluştur.
- Loot tablosuna ekle.
- Yeni mob oluştur.
- Haritaya ekle.
- Oyunu çalıştır.
- Oluşturulan içeriklerin kaydedildiğini doğrula.

Her testin sonucu:

**PASS / FAIL / NOT TESTED / BLOCKED**

olarak raporlansın.

Gerçek Windows üzerinde deneme yapılmadıysa Windows PASS denilmesin.

---

# 30. GELİŞTİRME AŞAMALARI

Bu büyüklükteki oyunu tek hamlede çalışıyormuş gibi gösterme.

Ancak bütün ana hedefleri koru ve planlı şekilde uygula.

## PHASE 1 — OYNANABİLİR ÇEKİRDEK

- Godot projesi.
- Ana menü.
- Karakter seçimi altyapısı.
- İlk oynanabilir sınıf.
- İlk harita.
- Hareket ve çarpışma.
- Kamera.
- Combat.
- İlk düşmanlar.
- HP/Mana HUD.
- Envanter.
- Loot.
- Kaydet/yükle.

**Kabul:** Oyuncu oyuna girip dolaşabilmeli, savaşabilmeli, loot alabilmeli ve ilerlemesini kaydedebilmeli.

## PHASE 2 — RPG MOTORU

- Level.
- Stat.
- Skill engine.
- Skill tree.
- Item rarity.
- Equipment.
- Affix.
- Boss.
- Status effects.
- RPG dengesi.

## PHASE 3 — SURVIVAL MOTORU

- Açlık.
- Susuzluk.
- Uyku.
- Yorgunluk.
- Sıcaklık.
- Hastalık.
- Yaralanma.
- Kamp.
- Yemek.
- Tedavi.

## PHASE 4 — ÇEVRE VE ATMOSFER

- Day/night.
- Seasons.
- Weather.
- Dynamic lighting.
- Rain.
- Snow.
- Blizzard.
- Lightning.
- Environmental interaction.
- Indoor/outdoor climate.

## PHASE 5 — PARTY VE SUMMON

- Companion AI.
- Party commands.
- Necromancy.
- Taming.
- Summon management.
- Formation.

## PHASE 6 — İÇERİK GENİŞLETME

- 20 sınıf.
- 60 uzmanlık ağacı.
- 480 hedef yetenek.
- Farklı düşmanlar.
- Bosslar.
- Farklı biyomlar.
- Zindanlar.
- Ekipman çeşitleri.

## PHASE 7 — KEŞİF VE DÜNYA

- Define.
- Eski haritalar.
- NPC.
- Görevler.
- Hırsızlık.
- Gizlilik.
- Ticaret.
- Crafting.
- Living World.

## PHASE 8 — DRABLO TOOLKIT

- Item Maker.
- Skill Maker.
- Mob/Boss Maker.
- Class Maker.
- Loot Maker.
- Survival Maker.
- Weather Maker.
- Map/Dungeon Maker.

Toolkit için gerekli veri mimarisini Phase 1'den itibaren kur. Editör arayüzlerini daha sonra tamamlayabilirsin.

## PHASE 9 — POLISH VE OPTİMİZASYON

- Animasyon kalitesi.
- Combat feedback.
- VFX.
- HUD polish.
- Atmosfer.
- Ses tasarımı.
- Grafik ayarları.
- Performans.
- Bug fixing.
- Save compatibility.

## PHASE 10 — KAPSAMLI OYUNCU TESTLERİ

Oyunu yeni karakterle sıfırdan aç.

Gerçek oyuncu gibi oyna.

Her sistemi tek tek dene.

Bug, eksik, dengesizlik, görsel problem, gereksiz menü, mantık hatası ve performans sorunlarını raporla.

Bulunan sorunları güvenli şekilde düzelt ve regresyon testlerini tekrarla.

---

# 31. HER AŞAMADA RAPORLAMA

Her geliştirme aşamasında şu bilgileri bildir:

1. Tamamlanan sistemler.
2. Değiştirilen dosyalar.
3. Eklenen assetler.
4. Yapılan commitler.
5. Çalıştırılan testler.
6. PASS sonuçları.
7. FAIL sonuçları.
8. Henüz tamamlanmayan işler.
9. Gerçek oynanışta test edilmesi gerekenler.
10. Bir sonraki geliştirme aşaması.

Ayrıca `DEVELOPMENT_STATUS.md` güncel tutulacak.

Sahte ilerleme raporu hazırlama.

Büyük hedefler için yeterli süre, çalışma veya varlık gerekliyse açıkça belirt.

**Hiçbir özellik sadece menüsü veya isim etiketi oluşturuldu diye tamamlandı sayılmayacak.**

---

# 32. NİHAİ KALİTE STANDARDI

DRABLO yalnızca Diablo II benzeri bir oyun olmayacak.

Bizim hedefimiz şu:

Oyuncu karanlık ormana girsin.

Gökyüzünde şimşekler çaksın.

Yağmur yağsın.

Karakter ıslansın ve üşüsün.

Bir mağaraya sığınsın.

Ateş yaksın.

Yarasını sarsın.

Çantasından eski bir define haritası çıkarsın.

Haritanın gösterdiği antik mezarı bulsun.

Mezarın kapağını açsın.

İçinden iskeletler çıksın.

Savaşsın.

Necromancer ise öldürdüğü iskeletlerin uygun olanlarını kendi ordusuna katabilsin.

Avcı ise dışarıda karşılaştığı kurdu evcilleştirip yanında taşıyabilsin.

Sonra zindanın en dibinde bir Legendary veya Mythic eşya bulsun.

Bu eşyanın özel ışığı, özel gücü, özel animasyonu olsun.

Kuşandığında karakterin görünümü değişsin.

Elde ettiği yeni becerilerle savaş tarzı değişsin.

Oyuncu gerçekten başka bir dünyada yaşadığını hissetsin.

**DRABLO'NUN HEDEFİ BUDUR.**

---

# 33. BAŞLAMA EMRİ

Şimdi aşağıdaki sırayla harekete geç:

1. GitHub repository'sine erişimini doğrula.
2. Mevcut repository yapısını incele.
3. Godot 4.7.1 uyumlu temel projeyi oluştur.
4. Modüler veri mimarisini ve genişletilebilir sistem tasarımını kur.
5. Teknik geliştirme planını repository içine kaydet.
6. İlk oynanabilir çekirdeği geliştir.
7. Gerçek testleri çalıştır.
8. Çalışan parçaları güvenli commitlerle `main` dalına gönder.
9. Sonraki geliştirme aşamalarına geç.
10. Eksik kalan özellikleri görünür ve takip edilebilir tut.

**TEMEL EMİR:**

Önce çalışan sistem üret, sonra sistemi büyüt.

Yüzlerce içerik eklemek için oyunun motorunu yeniden yazmak zorunda kalmayalım.

20 sınıfı, bütün skillleri, tüm eşyaları, yaratıkları, hava olaylarını ve survival etkilerini sonradan kolayca çoğaltabilelim.

Görsel ve mekanik kalite hedefini koru.

**PROJECT: DRABLO**

**REPOSITORY: https://github.com/pubgsaati-lgtm/Drablo**

**BRANCH: main**

**ENGINE: GODOT 4.7.1**

**PLATFORM: WINDOWS PC**

**MISSION: BUILD AN ORIGINAL, DARK, MODULAR, EXPANDABLE, FULLY PLAYABLE RPG + SURVIVAL WORLD.**

🔥 **DRABLO — LET THE DARKNESS BEGIN.**