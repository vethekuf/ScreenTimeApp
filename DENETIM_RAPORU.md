# ScreenTime Analiz — Bağımsız Denetim Raporu

**Tarih:** 11 Aralık 2026
**İncelenen sürüm:** 1af052c (bulutta hatasız derlenen son sürüm)
**Yöntem:** 10 ayrı inceleme görevlisi, uygulamanın her bölümünü kod üzerinden satır satır inceledi. En ağır bulgular proje lideri tarafından ayrıca koda bakılarak doğrulandı.
**Kapsam:** Tüm butonlar, kısayollar, çocuk ekleme sayfası, sayfalar arası geçişler, bildirimler, veri saklama, bilimsel içerik, dil, erişilebilirlik ve kodun genel yapısı.
**Önemli:** Bu çalışmada **hiçbir düzeltme yapılmadı**, hiçbir dosya değiştirilmedi.

---

## 1. Genel Hüküm

Uygulamanın **ön yüzü düzgün, arka yüzü büyük ölçüde boş.**

- Ekranlar açılıyor, butonların çoğu bir yere gidiyor, kayıt eklenebiliyor, rapor üretilebiliyor, dışa aktarma çalışıyor.
- Ancak kullanıcıya "çalışıyor" izlenimi veren pek çok özelliğin **arkasında hiçbir şey yok**: ayarlardaki altı anahtardan beşi hiçbir şeyi değiştirmiyor, otomatik rapor hiç üretilmiyor, bildirimlere dokununca bir şey olmuyor, "içerik analizi" sonucu hiçbir ekranda gösterilmiyor, "uyku korelasyonu" hesaplanmıyor.
- **Yanlış girilen bir izleme kaydı silinemiyor veya düzeltilemiyor.** Bu, günlük kullanımı doğrudan bozan en büyük eksik.
- Çok çocuklu ailelerde ana sayfadaki kısayollar **yanlış çocuğun** verisini açıyor.
- Kodun yaklaşık beşte biri hiç kullanılmayan ya da yarım kalmış parçalardan oluşuyor; tek bir otomatik test yok.

**Olgunluk notu:** Prototip / erken deneme sürümü. Aile içi kullanım için idare eder; başkalarına dağıtım veya mağaza için hazır değil.

### Bulgu sayıları (tekrarlar ayıklandıktan sonra)

| Önem | Adet | Anlamı |
|---|---|---|
| Kritik | 7 | Veri kaybı, çökme riski veya uygulamanın ana vaadini boşa çıkaran durum |
| Yüksek | 19 | Kullanıcıyı yanıltan, yanlış sonuç gösteren veya çalışmayan özellik |
| Orta | 30+ | Tutarsızlık, eksik kontrol, yanıltıcı metin |
| Düşük | 40+ | Görsel, dil, düzen ve küçük kusurlar |

---

## 2. En Ciddi 12 Sorun (önem sırasıyla)

| # | Sorun | Kullanıcı ne yaşıyor | Önem |
|---|---|---|---|
| 1 | **İzleme kaydı silinemiyor, düzenlenemiyor** | 60 yerine 600 dakika yazdınız; halka, raporlar, uyarılar kalıcı olarak bozuk. Tek çare çocuğu ve tüm verisini silmek. | Kritik |
| 2 | **Raporun Uyarılar, Öneriler ve Bulgular sekmeleri boş görünebilir** | Bu üç sekme, ekranın kayan bölümünün içine yanlış bir yöntemle yerleştirilmiş. Uyarı varken bile boş alan görünme olasılığı çok yüksek. Raporun asıl değeri okunamıyor. *(Telefonda bir kez bakılarak teyit edilmeli.)* | Kritik |
| 3 | **Bildirime dokununca hiçbir şey olmuyor** | "Günlük rapor hazır" bildirimine dokunursunuz, rapor açılmaz. "15 dk sonra hatırlat", "Programı Gör" düğmeleri görünür ama hiçbir şey yapmaz. Uygulama açıkken gelen bildirim hiç görünmez. | Kritik |
| 4 | **Otomatik (arka plan) rapor hiç üretilmiyor** | Arka plan görevi tanımlanmış ama hiç başlatılmıyor. 21:00'deki "özet hazır" bildirimi gerçek bir rapora karşılık gelmiyor. | Kritik |
| 5 | **Güncellemede veri kaybı riski** | Veri yapısında ileride yapılacak küçük bir değişiklik, uygulamanın her açılışta çökmesine yol açabilir. Kurtarma yolu yok; tek çare uygulamayı silmek (bütün veriler gider). | Kritik |
| 6 | **Kayıtlı veriler ekranda görünen Türkçe yazılarla saklanıyor** | "Kendi Mola/Descanso" gibi hatalı yazılar artık düzeltilemiyor; düzeltilirse eski kayıtlar okunamaz hale gelir ve uygulama çöker. | Kritik |
| 7 | **Çocuk silinince açık ekranlarda çökme riski** | Çocuk detay sayfasında "Profili Sil" dendiğinde, sayfa kapanırken silinmiş bilgiyi okumaya çalışıyor. Ayrıca İzleme Ekle sekmesi silinen çocuğu seçili tutmaya devam ediyor; kaydedince ya çöker ya da kayıt hiçbir çocukta görünmez. *(Telefonda teyit edilmeli.)* | Kritik |
| 8 | **Ana sayfa kısayolları yanlış çocuğu açıyor** | 2. çocuk seçiliyken "Haftalık Rapor", "İçerik Analizi", rapor kartları veya "İzleme Ekle"ye basınca 1. çocuğun ekranı açılıyor. Kayıt yanlış çocuğa yazılıyor (ve 1. madde yüzünden geri alınamıyor). | Yüksek |
| 9 | **Ayarlardaki 5 anahtar sahte** | Otomatik Analiz, Birlikte İzleme Hatırlatmaları, Uyku Uyarıları, Ebeveyn Meşgulken Uyarıları, Kardeş Programı Çakışma Uyarıları: açıp kapatmak hiçbir şeyi değiştirmiyor. | Yüksek |
| 10 | **2 yaş altı çocuğa hiç süre uyarısı verilmiyor** | Kılavuzların "hiç ekran önerilmez" dediği yaş grubunda, hesap hatası yüzünden uyarı tamamen kapalı. Çocuğa girilen günlük limit de analizde hiç kullanılmıyor. Doğum tarihi varsayılan olarak "bugün" geldiği için, tarihi değiştirmeyi unutan ebeveynin çocuğu bu gruba düşüyor. | Yüksek |
| 11 | **Rapordaki "Oturumlar" sayısı yanlış** | 25 izleme yapılmış olsa bile "2" yazabilir; çünkü oturum sayısı yerine içerik türü sayısı gösteriliyor. | Yüksek |
| 12 | **"Uyku Korelasyonu" uydurma bir istatistik** | Hiçbir hesap yapılmıyor. Kayıt yoksa "Pozitif – uyku hijyeni iyi" diye övüyor. "Ortalama yatış" diye gösterilen, profilde girdiğiniz sabit saat. "%85 melatonin baskılama" sayısı bir laboratuvar deneyinden alınıp her duruma genellenmiş. Bu metin "Paylaş" ile dışarı da gidiyor. | Yüksek |

---

## 3. Sayfa Sayfa Bulgular

### 3.1 Ana Sayfa

**Çalışmayan veya yanlış çalışanlar**
- Bugünkü izleme listesindeki satırlar tıklanamıyor; silme/düzenleme yok (bkz. Sorun 1).
- Hızlı İşlemler ve rapor kartları seçili çocuğu dikkate almıyor (bkz. Sorun 8).
- **"İçerik Analizi"** gerçek bir içerik analizi göstermiyor; yalnızca haftalık raporun "kategori başına dakika" listesini açıyor. Kayıt sırasında hesaplanan uygunluk puanı, yaş aralığı, eğitsel değer hiçbir ekranda yok. Veri yoksa sayfa bomboş.
- **"15 Günlük Eğilim"** kartı eğilim göstermiyor; açılan raporda grafik veya gün gün karşılaştırma yok.
- **"Günlük Özet · Bugün"** aslında son 24 saati gösteriyor; sabah açıldığında dünün akşamı da giriyor. Halkadaki dakika ile rapordaki dakika tutmuyor.
- Rapor kartlarının altındaki "hatırlatma: 21:00 / Pazar 20:00" yazısı, bildirimler kapalıyken veya izin verilmemişken de aynen görünüyor.
- Halka, limit aşılınca **%100'de duruyor**; 150/60 dakikada bile "100%" yazıyor. Yüzde işareti Türkçeye uygun değil ("75%" yerine "%75" olmalı).
- Gece yarısını geçen izlemelerin tamamı başladığı güne yazılıyor. İleri saatli kayıt halkaya hemen ekleniyor ama raporda sayılmıyor; iki ekran farklı sayı gösteriyor.
- "Risk" kartı, günün tek bir riskli kaydı yüzünden bütün günü "Yüksek" gösteriyor; bunu açıklamıyor.
- Çocuk yokken halka 60 dakika limit gösteriyor; yeni çocuğun varsayılan limiti ise 30.
- Ana sayfadan açılan raporlar kaydedilmiyor; kapatınca kayboluyor. Rapor hazırlanırken ikinci dokunuş sessizce yok sayılıyor.
- Kayıt yokken art arda iki ayrı "kayıt yok" yazısı çıkıyor; birlikte izlenen kayıtta göz simgesi iki kez çiziliyor.

**Çalışanlar:** Hoş geldiniz kartı, "…" menüsünden Çocuk Ekle ve Ayarlar, çocuk kartları ve seçim, halka renkleri, ortalama süre ve birlikte izleme kutuları, İzleme Ekle penceresi, Cihaz Güvenliği rehberi, çocuk yokken uyarı.

### 3.2 İzleme Ekle

**Çalışmayan veya yanlış çalışanlar**
- Ana sayfadan açılınca seçili çocuk aktarılmıyor; çocuk listesi sırasız olduğu için hangi çocuğun seçileceği bile belli değil.
- Silinen çocuk bu sekmede seçili kalıyor (bkz. Sorun 7).
- **Gelecek tarih ve sınırsız süre girilebiliyor.** "60 dk" hızlı düğmesi bitişi 30 dakika ileriye atıyor. Saatli şablonlar (ör. "Akşam Çizgi Filmi 17:45") sabah uygulanınca kayıt akşama yazılıyor. Bir kayıt aylarca sürebilir.
- **Kayıt başarısız olsa bile "Kaydedildi" deniyor.**
- Pencere modunda kayıt sürerken "İptal" hâlâ basılabiliyor; iptal edilse de kayıt ekleniyor.
- Ekranda gösterilen risk ile kaydedilen risk farklı hesaplanıyor. "Birlikte izleme" işaretliyse diğer durum riskleri tamamen atlanıyor (ör. "Serbest YouTube + öfke nöbeti + birlikte" → "Orta"). "Ebeveyn meşgul" riski artırmıyor.
- "Çocuk Hasta" seçilince kırmızı "Risk: Yüksek" ile "Hastalık günlerinde esneklik normaldir" yazısı aynı anda çıkıyor; ebeveyn hem suçlanıyor hem rahatlatılıyor.
- İçerik önerileri seçilen türe göre süzülmüyor: Satranç veya Yazı Uygulaması seçiliyken "Niloya" öneriliyor.
- **İçerik "analizi" gerçek değil:** her kayda bilerek 0,3 saniyelik bekleme eklenmiş, puan hesabında gerçek süre ve birlikte izleme yerine sabit değerler kullanılıyor, sonuç hiçbir yerde gösterilmiyor. Kelime eşleşmesi hatalı: "Caillou" → "yapay zekâ içerik", "kanal" → "şiddet", "Pijamaskeliler" → "korkutucu", "Toy Story" → "ticari içerik".
- Şablon uygulanınca eski şablonun içerik adı ve notlar sızabiliyor; seçili şablon vurgusu alanlar değişse de kalıyor.
- 0 dakikalık kayıt mümkün; bitiş başlangıçtan önceye alınınca başlangıç sessizce 30 dakika geri kaydırılıyor.
- Son şablon silinince "Şablonları düzenle" bağlantısı kayboluyor; ekran kendiliğinden geri dönebilir ve bu sekmeden şablonlara bir daha ulaşılamıyor. *(Telefonda teyit edilmeli.)*
- Pencereden kayıt yapınca onay mesajı çıkmıyor, sekmeden yapınca çıkıyor (tutarsız).

**Çalışanlar:** Tarih seçicilerin birbirini düzeltmesi döngüye girmiyor, çift dokunma engelleniyor, kayıt her durumda ekleniyor, kategori kartları ve cihaz seçimi düzgün, çocuk yoksa çocuk ekleme açılıyor.

### 3.3 Raporlar

**Çalışmayan veya yanlış çalışanlar**
- Uyarılar / Öneriler / Bulgular sekmeleri boş görünebilir (bkz. Sorun 2).
- "Oturumlar" yanlış (Sorun 11), "Uyku Korelasyonu" uydurma (Sorun 12).
- **Yatış saatinden sonra biten izleme hiç uyarı üretmiyor**; en riskli durum görünmez kalıyor. Yatış saati gece yarısından sonraysa da uyarı çıkmıyor.
- "Uzun Oturum" uyarısı tek bir kaydın 60 dakikayı geçmesine bakıyor; metin ise "günlük toplam" diyor. Günde 5 × 50 dakika izleyen çocuk için uyarı çıkmıyor. Metin çocuğun yaşı ne olursa olsun "2-5 yaş" diyor.
- **Günlük ortalama yanlış:** toplam süre, veri olmayan günler de dahil tüm güne bölünüyor. 3 gün önce eklenen çocuğun aylık ortalaması gerçeğin onda biri çıkıyor.
- "Birlikte izleme oranı" süreye değil kayıt sayısına göre: 5 dakika birlikte + 120 dakika yalnız = "%50".
- Aynı uyarı 30 kez tekrarlansa da tek satır görünüyor, kaç kez olduğu yazmıyor.
- Veri olmayan dönemde Özet ve İçerik bomboş; Uyarılar "Harika!", Uyku "Pozitif" diyor. Veri yokluğu iyi sonuç gibi okunuyor.
- "7 günlük" rapor 8 takvim gününe yayılıyor; dönem başından önce başlayıp dönem içinde süren izleme tamamen dışarıda kalıyor.
- Her "Oluştur" yeni rapor ekliyor; listede yalnızca ilk 10 görünüyor, 11. ve sonrası görünmez ve silinemez halde birikiyor. Oluşturulma saati gösterilmiyor. Sonradan eklenen eski kayıtlar raporu güncellemiyor.
- Paylaşılan rapor metninde ham biçimlendirme işaretleri (#, **) ve emojiler var; satırlar birbirine yapışıyor.
- Her telefon/tablet kaydı her raporda aynı "Telefon ve Tablet" bulgusunu tekrarlıyor.
- Küçük ekranda (iPhone SE) çubuklar neredeyse görünmüyor, 6 bölümlü seçici sıkışıyor.

**Çalışanlar:** Çocuk ve dönem seçimi, Oluştur düğmesi, çocuk yokken uyarı, toplam süre ve dağılımlar, uzun basınca silme, Hızlı İpuçları konu çipleri, "Tümü" listesi, ipucu ayrıntısı ve DOI bağlantıları.

### 3.4 Ayarlar

**Çalışmayan veya yanlış çalışanlar**
- 6 anahtardan 5'i işlevsiz (Sorun 9). Bunların kuracağı bildirim fonksiyonları kodda yazılı ama hiçbir yerden çağrılmıyor.
- **Bildirimler anahtarı tek yönlü:** kapatınca bildirimler siliniyor, tekrar açınca geri gelmiyor (ancak uygulama tamamen kapatılıp açılınca geliyor). Telefonun izin durumu sorgulanmıyor; izin yokken de anahtar "açık" görünüyor.
- **Kaydırarak çocuk silme onay sormuyor.** Tek kaydırma çocuğu, tüm kayıtlarını ve raporlarını geri dönüşsüz siliyor. (Çocuk detay sayfasında aynı işlem onaylı.)
- **"Tüm Verileri Temizle" söylediği kadar silmiyor:**
  - Ayar kaydı, tema/bildirim tercihleri, ipucu ilerlemesi, cihaz rehberi ilerlemesi silinmiyor.
  - Daha önce dışa aktarılan, çocuk adlarını ve ebeveyn notlarını içeren CSV dosyası telefonun geçici klasöründe kalıyor.
  - "Şablonlar kalıcı olarak silinir" deniyor ama 4 örnek şablon hemen geri ekleniyor.
  - Bildirimler siliniyor, yeniden kurulmuyor.
  - Silme kısmen başarısız olursa kullanıcıya haber verilmiyor.
- "Örnekleri geri yükle" her basışta 4 kopya daha ekliyor. Şablon sıralaması silme sonrasında karışabiliyor. Şablon silme onay sormuyor.
- CSV'deki tarih biçimi telefonun dil ayarına göre değişiyor. İngilizce Excel'de tüm veri tek sütunda görünür. "=" ile başlayan içerik adı Excel'de formül olarak çalışabilir.
- Sürüm numarası sabit "1.0 (1)"; proje ayarındaki sürüm kullanılmıyor.
- Çocuk listesinde her satırda iki ok işareti görünüyor.

**Çalışanlar:** Tema seçimi, Cihaz Güvenlik Rehberi ve ilerlemesi, Hızlı Şablonlar ekle/düzenle/sil/sırala, çocuk ekleme, CSV dışa aktarma biçimi (Türkçe Excel için doğru), Gizlilik / Kullanım Şartları / Akademik Kaynaklar sayfaları açılıyor.

### 3.5 Çocuk Ekleme ve Düzenleme

**Çalışmayan veya yanlış çalışanlar**
- **Doğum tarihine sınır yok:** gelecek tarih seçilebiliyor ("-2 yaş" çıkabiliyor). Varsayılan "bugün"; değiştirilmezse çocuk "0 yaş" olarak kaydediliyor ve 2 yaş altı uyarı hatasına düşüyor (Sorun 10). Bebeklerin yaşı ay olarak gösterilmiyor.
- **Kurslar hiçbir işe yaramıyor:** kurs saatlerini kullanan tek mantık (kardeş çakışma uyarısı) hiç çalıştırılmıyor; çalışsa bile haftanın gününe değil, kursun oluşturulduğu güne bakıyor.
- **"Eve giriş" saati yanlış:** alanın adı "Gidiş-Dönüş Süresi" ama tüm süre bitişe ekleniyor; yalnızca dönüş yolu eklenmeli.
- Kurs bitiş saatinin başlangıçtan önce olması engellenmiyor.
- Çocuk silinince kursları veritabanında sahipsiz kalıyor.
- Aynı isimli iki çocuk eklenebiliyor ve seçicilerde ayırt edilemiyor.
- Uyanış saatinin yatıştan sonra olup olmadığı kontrol edilmiyor.
- Günlük limit 10–120 dakika arasında; 2 yaş altı için önerilen "0" girilemiyor, 60'ın üstü seçilince düzenleyicide uyarı yok.
- Kurslar rastgele sırada listeleniyor; kaydırarak silmede yanlış kurs silinme ihtimali var.
- "Mizaç bilgisi stratejileri belirlemeye yardımcı olur" deniyor ama mizaç hiçbir analizde kullanılmıyor.
- Cinsiyet varsayılan olarak "Kız" geliyor.
- Hiç kullanılmayan, kusurlu bir eski kurs düzenleme ekranı kodda duruyor.

**Çalışanlar:** Çocuk ekleme sayfası dört farklı yerden sorunsuz açılıyor (Ana sayfa menüsü, hoş geldin kartı, İzleme Ekle, Ayarlar). Düzenleme modu bilgileri doğru yüklüyor, İptal hiçbir şeyi değiştirmiyor. Boş isim engelleniyor. 12 profil simgesinin hepsi geçerli. Kurs ekleme/düzenleme/silme çalışıyor. Çocuk silinince kayıtları ve raporları da siliniyor.

### 3.6 Sayfalar Arası Geçişler ve Bildirimler

**Genel yapı sağlam:** her sekmenin kendi gezinme yapısı var, iç içe çakışan gezinme yok, açılan her pencerede kapat düğmesi var, sekme değiştirince yazdıklarınız kaybolmuyor.

**Sorunlar**
- Bildirime dokunma ve bildirim düğmeleri tamamen işlevsiz (Sorun 3).
- "Programı Gör" düğmesi rapor ve ipucu bildirimlerinde de var; uygulamada "program" ekranı bile yok.
- Kardeş çakışma bildirimlerinin silme kodu yanlış kimlikleri hedefliyor; bir gün çalıştırılırsa bu bildirimler çocuk silinse bile her gün çalmaya devam eder.
- Uyku uyarısı kodunda gece yarısı hatası var (00:30 yatışta geçersiz saat).
- **Açılış ipucu başka bir pencere açıkken çakışabiliyor:** 30 dakika sonra dönüşte rapor veya kayıt penceresi açıksa ipucu gösterilemiyor ama "gösterildi" sayılıyor; sonraki ipuçları o oturum boyunca takılabiliyor.
- İlk açılışta bildirim izni sorusu ile açılış ipucu üst üste biniyor.
- Uygulama arka planda sistem tarafından kapatılırsa 30 dakika kuralı uygulanmadan ipucu çıkıyor.
- Ana ekran kısayolu, bağlantıyla açma gibi dış kısayol altyapısı hiç yok.

### 3.7 Bilimsel İçerik ve Dil

**Bilimsel doğruluk**
- **Yanlış kaynak (doğrulandı):** "Arka planda açık TV çocuğun oyununu kısaltır" bulgusu 4 yerde (ATT-003, ATT-015, Genel İpucu GI-04, Akademik Kaynaklar sayfası) *Kirkorian ve ark., 2009*'a dayandırılmış. O çalışma ebeveyn-çocuk konuşmasını inceliyor. Oyun bulgusu *Schmidt, Pempek, Kirkorian, Lund ve Anderson, 2008, Child Development 79(4)*'e ait.
- **İpucu kartı nedensellik ima ediyor:** her ipucu "NEDEN → SONUÇ" okuyla gösteriliyor; oysa çoğu yalnızca "ilişki" bulan gözlem çalışması.
- Mutlak veya abartılı ifadeler: "6 yaş altı videodan öğrenemez" (çalışma "daha az öğrenir" diyor), "reklam etkisi ortadan kalkar", "Strouse 2013 belirgin biçimde artırır".
- Doğrulanması gereken ipuçları: SLP-005 (Mindell 2009 süre), SLP-012 (etki 12. ayda zayıflıyor), SLP-015 (Korman 2026 künyesi), PHY-004 (Hammons ve Fiese 2011'de "ekransız" şartı yok), LRN-007 (1. sınıf öğrencileri; yaş belirtilmemiş).
- Analiz motorunda bazı mesajlar ilgisiz kaynaklara bağlanmış (hafta sonu önerisi → yatma rutini çalışması; elde tutulan cihaz → miyopi çalışması).
- DSÖ önerisi "2-5 yaş" diye geçiyor; DSÖ kılavuzu 2-4 yaş için.
- Kanıt düzeyleri dört farklı yerde dört farklı ölçekle ve çelişen renklerle gösteriliyor.
- Ayarlarda "15+ hakemli çalışma" yazıyor; ipuçlarında yaklaşık 100 kaynak var. "Sağlık Bakanlığı / MEB" belirli bir belge gösterilmeden kaynak listesinde.

**Dil ve terimler**
- "İzleme", "izleme kaydı" ve "oturum" karışık kullanılıyor; aynı kavram bir yerde "Durum", başka yerde "Bağlam".
- Teknik ve damgalayıcı terimler: "Korelasyon", "Pozitif/Negatif", "Önerilen Aksiyon", çocuk için "Zor/Reaktif".
- Bildirimlerde dil hataları: "Açarak detayları gör" (uygulamanın geri kalanı "siz" diliyle), "yatış süresi" (saati olmalı), "Can de bekliyor" (ünlü uyumu bozuk), uygulamada olmayan "Profil kilidi aç" akışı tarif ediliyor.
- Bildirim başlıklarında ve raporlarda emoji kullanımı.
- Yazım: "direnc", "Uyarılmalara", "hikaye/hikâye" ve "zeka/zekâ" karışık; "Eve giriş" yerine "Eve dönüş" olmalı.
- Uyku bölümünde "HealthKit entegrasyonu" yazıyor; böyle bir özellik yok.
- Uygulama adı "ScreenTime Analiz", Apple'ın "Screen Time" adına çok yakın; mağazaya çıkılırsa ret sebebi olabilir.
- *Not:* Ayarlar'ın altındaki "Developed by UF / © 2026 UF. All rights reserved." satırı sizin isteğinizle uluslararası biçimde yazıldı; denetçi bunu İngilizce diye işaretledi, ama bilinçli bir tercih olduğu için hata sayılmadı.

**Cihaz rehberinde teyit edilmesi gereken menü adları:** "Satın Almadan Önce Sor" (iOS'ta "Satın Alma İzni İste" olabilir), Family Link "Uyku vakti" ("Yatma vakti" olabilir), "Google Play onayı", YouTube Kids "onaylı içerik" ("Yalnızca onaylanan içerik"). "Onaylı içerik modunda aramayı kapatın" adımı gereksiz, çünkü bu modda arama zaten kapalı.

### 3.8 Erişilebilirlik (görme güçlüğü, büyük yazı, renk körlüğü)

- **Risk yalnızca renkle anlatılıyor:** kategori kartındaki küçük renkli noktanın yazılı karşılığı yok; kırmızı/yeşil ayrımı renk körü kullanıcı için anlamsız.
- Uygulamanın tamamında sesli okuma (VoiceOver) için yalnızca 2 etiket var. Paylaş, "+", "…" menüsü ve profil simgesi seçici gibi yalnızca simgeden oluşan düğmeler sesli okumada ne işe yaradığını söylemiyor.
- Büyük yazı ayarı açıkken sabit boyutlu yazılar ve kutular taşıyor veya kesiliyor (çocuk kartları, rapor çubukları, 6 bölümlü seçici).
- Düşük kontrast: beyaz zemin üzerinde yeşil/turuncu yazılar, sarı öncelik etiketi neredeyse okunmuyor.
- Bazı düğmeler parmakla rahat basılacak büyüklükten küçük.
- Sabit renk kodları karanlık modda uyum sağlamıyor.

### 3.9 Gizlilik ve Yasal Metinler

- **Doğru olan:** "Veriler cihazınızdan dışarı gönderilmez" iddiası doğrulandı; uygulamada internete veri gönderen hiçbir kod yok.
- **Çelişkiler:**
  - Politika "çocuklara ait bilgiler dışarı aktarılmaz" diyor; aynı politika CSV dışa aktarmayı ve rapor paylaşmayı anlatıyor. Bu dosyalar çocuğun adını ve notları içeriyor.
  - "Tüm Verileri Temizle tüm kayıtları siler" diyor; yukarıda görüldüğü gibi tamamını silmiyor.
  - "Hatırlatma bildirimleri" deniyor; bunların çoğu hiç kurulmuyor.
  - "Uygulamayı silmek tüm bilgileri siler" ile iCloud yedeği açıklaması çelişiyor.
- Politikada veri sorumlusu ve iletişim bilgisi yok (KVKK aydınlatma yükümlülüğü ve mağaza şartı açısından eksik).
- Uygulama izin dosyasında, hiç kullanılmayan Sağlık (HealthKit) ve Uzaktan Bildirim izinleri tanımlı; mağaza incelemesinde soru çıkarır.
- "Hakemli yayınlara dayanır" deniyor; birkaç kaynak kitap veya genel ilke, hakemli yayın değil.

---

## 4. Kodun Genel Yapısı (mimari)

Sade bir dille: **ev dışarıdan bitmiş görünüyor ama tesisatın bir kısmı duvara bağlanmamış.**

| Konu | Durum |
|---|---|
| Görev dağılımı | Ekran kodları hem görüntüyü çiziyor hem veriyi siliyor/kaydediyor hem de hesap yapıyor. "Çocuk silme" mantığı iki ayrı yerde kopya; ikisi de kursları unutuyor. |
| Hata yönetimi | 41 yerde hata sessizce yutuluyor. Kullanıcıya hiçbir zaman "kaydedilemedi" denmiyor. |
| Test | Tek bir otomatik test yok. Her değişiklik elle denenmek zorunda. |
| Ölü kod | Kodun yaklaşık beşte biri hiç kullanılmıyor: sahte "senkronizasyon" motoru, eski günlük ipucu sistemi, kopya rapor üreticisi, 10 kullanılmayan ekran parçası, kullanılmayan düğme stilleri, yardımcı sabitler, eski kurs ekranı. |
| Tekrar | Risk rengi/simgesi 4 yerde ayrı ayrı tanımlı; benzer kutu bileşenleri iki kez yazılmış; bildirim saatleri iki yerde sabit. |
| İki ayar deposu | Ayarlar iki farklı yerde tutuluyor; bazıları birine, bazıları diğerine yazılıyor. Ayar ekranı her açılışta boşta bir ayar nesnesi üretiyor. |
| Veri bütünlüğü | Çocuk ile kayıtlar arasındaki bağ elle kuruluyor; bir silme yolunda unutulursa sahipsiz kayıt kalıyor. Her kayıtla birlikte bir de "içerik puanı" kaydı oluşuyor, kayıt silinince geride kalıyor. |
| Performans | Beş ayrı ekran, her açılışta tüm geçmiş kayıtları belleğe yüklüyor. Bugün sorun değil; birkaç yıllık veride yavaşlama yapar. |
| Yeni Swift sürümü | Gelecek Swift sürümünün sıkı kurallarına geçildiğinde birçok yerde derleme hatası çıkacak. |
| Proje düzeni | `.gitignore` yok; eski yedek dosyaları ve sahte bir proje dosyası depoda duruyor. Fastlane ayarları yer tutucu bilgilerle dolu. Bulut derleme betiğinde araç sürümleri sabitlenmemiş. |

**İyi yapılanlar:** Sekme ve rapor yönlendirmesi tek bir yerde toplanmış ve sade. Yeni eklenen "Hızlı Şablon" veri yapısı doğru tasarlanmış (diğer veriler için örnek alınmalı). CSV dışa aktarma doğru biçimlendirilmiş. Açılış ipuçları dosyası geçerli (150 ipucu, tekrarsız) ve doğru yükleniyor.

---

## 5. Telefonda Bir Kez Bakılarak Teyit Edilmesi Gerekenler

Bu maddeler kod incelemesiyle güçlü biçimde öngörüldü ama uygulama çalıştırılmadan kesinleştirilemez:

1. Rapor detayında **Uyarılar / Öneriler / Bulgular** sekmeleri, veri varken boş mu görünüyor?
2. Ayarlar → çocuk detayı → **Profili Sil** dendiğinde uygulama çöküyor mu?
3. Ayarlar'dan bir çocuk silindikten sonra **İzleme Ekle** sekmesinde kaydetmeye çalışınca ne oluyor?
4. İzleme Ekle → Şablonları düzenle → **son şablon silinince** ekran kendiliğinden geri dönüyor mu?
5. Tema değiştirildiğinde tüm uygulama **anında** değişiyor mu?
6. Çocuk düzenleyicideki **mizaç seçicisinde** açıklama satırları görünüyor mu?
7. CSV paylaşımı sonrası **boş beyaz sayfa** kalıyor mu?

---

## 6. Önerilen Düzeltme Sırası

**Aşama 1 – Günlük kullanımı bozanlar (önce bunlar)**
1. İzleme kaydını silme ve düzenleme özelliği.
2. Rapor sekmelerinin boş görünme sorunu.
3. Kısayolların ve İzleme Ekle'nin seçili çocuğu taşıması; silinen çocuğun seçili kalmaması.
4. Çocuk silmede çökme riskinin giderilmesi; kaydırarak silmeye onay.
5. Gelecek tarih ve aşırı süre kontrolü; doğum tarihi sınırı ve varsayılanı.
6. 2 yaş altı uyarısı, çocuğun kendi limitinin kullanılması, yatış sonrası uyarı.
7. "Oturumlar" sayısı, günlük ortalama ve birlikte izleme oranı hesabı.

**Aşama 2 – Dürüstlük (kullanıcıyı yanıltanlar)**
8. Beş sahte ayar anahtarı: ya gerçekten çalıştırılmalı ya kaldırılmalı.
9. Bildirime dokununca ilgili raporun açılması; işlevsiz bildirim düğmelerinin kaldırılması; bildirim anahtarının yeniden açılınca çalışması.
10. "Uyku Korelasyonu" bölümünün kaldırılması veya dürüst bir "yatmadan önce ekran" özetine dönüştürülmesi.
11. "İçerik Analizi" kısayolunun ya gerçek içeriğe bağlanması ya da adının değiştirilmesi; hatalı kelime eşleşmelerinin ayıklanması.
12. "Tüm Verileri Temizle"nin gerçekten her şeyi silmesi; gizlilik metninin koda uydurulması ve iletişim bilgisi eklenmesi.
13. Yanlış kaynak (Kirkorian → Schmidt 2008) ve "doğrulanmalı" işaretli ipuçlarının düzeltilmesi; "NEDEN → SONUÇ" kartının "ilişki" diliyle yeniden tasarlanması.

**Aşama 3 – Sağlamlık ve bakım**
14. Veri yapısı için sürüm/göç planı; çökme yerine kurtarma ekranı.
15. Hata mesajlarının kullanıcıya gösterilmesi.
16. Ölü kodun temizlenmesi, tek ayar deposu, tekrar eden parçaların birleştirilmesi.
17. Erişilebilirlik etiketleri, büyük yazı desteği, renk dışında yazılı risk bilgisi.
18. Temel otomatik testlerin eklenmesi; proje düzeninin toparlanması.
19. Dil ve terim birliği ("izleme" mi "oturum" mu, "durum" mu "bağlam" mı), emojilerin ayıklanması, yazım hataları.

---

## Ek: Teknik Konum Listesi (geliştirici için)

Yollar `ScreenTimeApp/` klasörüne göredir.

| Bulgu | Konum |
|---|---|
| Kayıt silme/düzenleme yok | `Views/Main/DashboardView.swift:367-420` (SessionRowView), `Views/Settings/ChildrenSettingsView.swift:383` |
| Rapor sekmeleri boş | `Views/Reports/ReportDetailView.swift:30-56` (ScrollView) + `:308`, `:396`, `:492` (List) |
| Bildirim delegesi yok | `Services/NotificationManager.swift:31-100`, `:360-390`; `setModelContext` hiç çağrılmıyor (`:14`) |
| Arka plan görevi hiç gönderilmiyor | `ScreenTimeApp.swift:61`, `:74`, `:79-92`; boş `expirationHandler` `:54-56`, `:67-69` |
| Göç planı yok / fatalError | `ScreenTimeApp.swift:20-24` |
| Ekran metni olarak saklanan veriler | `Models/ContentType.swift:5-15`, `:225-237`; `Models/ScreenTimeModels.swift:265-271` |
| Silinmiş çocuk / çökme riski | `Views/Settings/ChildrenSettingsView.swift:421-432`; `Views/DataEntry/ModularDataEntryView.swift:63-65` |
| Router çocuk taşımıyor | `Navigation/AppRouter.swift:10-15`; `Views/Reports/ReportsView.swift:40`, `:127-141` |
| Sahte ayar anahtarları | `Views/Settings/ChildrenSettingsView.swift:124-147`; `NotificationManager.swift:166`, `:196`, `:217`, `:344` |
| Bildirim anahtarı yeniden açılınca planlama yok | `ChildrenSettingsView.swift:113-121`; `Views/Main/ContentView.swift:77-84` |
| 2 yaş altı uyarı yok / limit yok sayılıyor | `Services/AcademicAnalysisEngine.swift:67-73` |
| Yatış sonrası uyarı yok | `Services/AcademicAnalysisEngine.swift:256-260` |
| "Oturumlar" yanlış | `Views/Reports/ReportDetailView.swift:116` |
| Uyku korelasyonu | `Services/ReportGenerator.swift:96-131`; `ReportDetailView.swift:585-616` |
| Günlük ortalama / dönem / birlikte oranı | `Services/ReportGenerator.swift:18-27`, `:42`, `:59`, `:75-77` |
| Raporların birikmesi | `Views/Reports/ReportsView.swift:82-93` |
| Kurs ilişkisi silinmiyor | `Models/ScreenTimeModels.swift:151`; `ChildrenSettingsView.swift:250-263` |
| "Eve giriş" hesabı | `Models/ScreenTimeModels.swift:224-226` |
| Doğum tarihi sınırsız | `Views/Settings/ChildProfileEditorView.swift:10`, `:67` |
| Gelecek tarih / sınırsız süre | `ModularDataEntryView.swift:162-188`, `:397-400` |
| "Kaydedildi" yalanı | `ModularDataEntryView.swift:457-463` |
| Risk hesabı | `Models/ScreenTimeModels.swift:74-97` |
| İçerik analizi | `Services/ContentAnalysisService.swift:195-201`, `:320-341`, `:355-358`; `ModularDataEntryView.swift:31-33` |
| Öneriler süzülmüyor | `ModularDataEntryView.swift:254-269` |
| Tüm verileri temizle eksik | `ChildrenSettingsView.swift:276-288` |
| Şablon sıralama / kopya | `Views/Settings/QuickTemplatesSettingsView.swift:73`, `:76`, `:100` |
| Açılış ipucu çakışması | `Views/Main/ContentView.swift:40-70`; `Services/LaunchTipService.swift:46-48` |
| Kardeş bildirimi kimlik hatası | `NotificationManager.swift:219-240`, `:423-429` |
| Yanlış kaynak (Kirkorian) | `Resources/launch_tips_tr.json` ATT-003, ATT-015; `Data/GeneralInsights.swift:87`; `Views/Settings/LegalViews.swift:143` |
| Gizlilik çelişkisi | `Views/Settings/LegalViews.swift:56-62` |
| Erişilebilirlik (risk noktası) | `Views/DataEntry/CategoryTile.swift:44-46`, `:69` |
| Kullanılmayan izinler | `ScreenTimeApp.entitlements`; `Info.plist:40-44` (processing) |
| Ölü kod | `Services/SyncEngine.swift`; `Views/Common/EmptyContentView.swift`; `Views/Common/ActionButtonStyle.swift`; `Extensions/Extensions.swift`; `AcademicAnalysisEngine.swift:303-378`; `ChildProfileEditorView.swift:184-230` |

---

*Bu rapor 10 bağımsız incelemenin birleştirilmiş ve tekrarlardan arındırılmış halidir. Hiçbir kod değişikliği yapılmamıştır.*
