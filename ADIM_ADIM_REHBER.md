# ScreenTime Analiz: Mac'siz iPhone 15'e Kurulum Rehberi (0 TL)

Bu rehber eski `WINDOWS_IPHONE_YUKLEME_REHBERI.md` dosyasının yerini alır.
Yol: **GitHub (bulutta Mac) → imzasız .ipa → SideStore (telefonda imza + otomatik yenileme)**

Genel akış: 1) Kodu GitHub'a yükle → 2) Bulutta derle → 3) Windows'u hazırla → 4) iPhone'u hazırla → 5) SideStore'u kur → 6) Uygulamayı kur → 7) Test et → 8) Düzenli kullan

---

## Aşama 1: Kodu GitHub'a yükleyin (Windows, ~15 dk)

**Önce bir kopyalama yapın (1 dk):** `.github` klasörü korumalı olduğu için yeni derleme dosyasını ben oraya yazamadım. Proje klasöründeki `YENI_ios-build.yml` dosyasını kopyalayın, `.github\workflows\ios-build.yml` dosyasının üstüne yapıştırıp "Değiştir" deyin. (`.github` gizliyse Gezgin'de Görünüm > Göster > Gizli öğeler'i açın.) Sonra `YENI_ios-build.yml` dosyasını silebilirsiniz.

1. github.com'da ücretsiz hesap açın.
2. Sağ üstte **+ > New repository** deyin. Ad: `ScreenTimeApp`.
3. Gizlilik seçimi:
   - **Public (herkese açık):** Derleme ücretsiz ve sınırsız. Ama kodunuzu herkes görebilir.
   - **Private (özel):** Kod gizli kalır. Ayda yaklaşık 200 macOS dakikanız olur. Bir derleme 10-15 dakika sürerse ayda yaklaşık 13-20 derleme yapabilirsiniz.
4. **GitHub Desktop** programını (desktop.github.com) kurun ve hesabınızla girin.
5. GitHub Desktop'ta **File > Add local repository** ile `C:\Users\Victus\ScreenTimeApp` klasörünü seçin. "Not a git repository" derse "create a repository" bağlantısına tıklayın.
6. Dal adı `main` olsun. **Commit to main** deyin, sonra **Publish repository** deyin.

Önemli: `.github` klasörü gizli görünebilir ama GitHub Desktop onu da yükler. Elle sürükleyip bırakmayın.

## Aşama 2: Bulutta derleyin (~15 dk bekleme)

1. GitHub'da reponuzu açın, üstteki **Actions** sekmesine girin.
2. Solda **iOS imzasiz IPA uret** akışını seçin, **Run workflow** deyin.
3. Yeşil tik çıkana kadar bekleyin (10-15 dk).
4. Çalışmaya tıklayın, sayfanın en altındaki **Artifacts** bölümünden `ScreenTimeApp-ipa` dosyasını indirin.
5. İnen zip'in içinden `ScreenTimeApp.ipa` dosyasını çıkarın.

**Kırmızı X çıkarsa** (ilk denemede olması olasıdır, normal): çalışmaya tıklayın, **Summary** bölümündeki "Derleme hataları" kutusunu kopyalayıp bana gönderin. Düzeltip yeni dosya veririm. Bu döngü birkaç tur sürebilir.

## Aşama 3: Windows'u hazırlayın (~15 dk)

1. **Yedek Apple ID** açın (appleid.apple.com). İki adımlı doğrulama açık olsun. Ana hesabınızı kullanmayın.
2. **iTunes**: apple.com/itunes adresinden "Download iTunes for Windows (64-bit)" indirin ve kurun. **Microsoft Store sürümü olmaz.** Bir kez açıp kapatın.
3. **iloader**: yalnızca github.com/nab138/iloader sayfasındaki Releases bölümünden `iloader-windows-x64.msi` dosyasını indirip kurun.

## Aşama 4: iPhone'u hazırlayın (~5 dk)

1. App Store'dan **LocalDevVPN** uygulamasını kurun. (Türkiye App Store'unda göremezseniz bana yazın.)
2. **Ayarlar > Gizlilik ve Güvenlik > Geliştirici Modu**'nu açın. Telefon yeniden başlar, sonra "Aç" deyin. Seçenek yoksa Aşama 5'ten sonra tekrar bakın.
3. Telefonda Wi-Fi bağlı olsun.

## Aşama 5: SideStore'u kurun (~10 dk)

1. Telefonu USB ile bağlayın, telefonda **Bu bilgisayara güven** deyin.
2. iloader'ı açın, **yedek Apple ID** ile giriş yapın.
3. **Install SideStore (Stable)** düğmesine basın.
4. Telefonda **Ayarlar > Genel > VPN ve Aygıt Yönetimi** > Apple ID'nize dokunun > **Güven**.
5. LocalDevVPN'i açıp **Connect** deyin. Bağlı kalsın.
6. SideStore'u açın, **Settings > Sign in with Apple ID** ile aynı yedek Apple ID ile girin.
7. **My Apps** sekmesinde SideStore'un yanındaki **7 DAYS** yazısına dokunup bir kez elle yenileyin.

## Aşama 6: Uygulamanızı kurun (~5 dk)

1. `ScreenTimeApp.ipa` dosyasını telefona gönderin. Kolay yol: bilgisayarda icloud.com > iCloud Drive'a yükleyin, telefonda **Dosyalar** uygulamasında açılır.
2. SideStore > **My Apps** > sağ üstte **+** > `.ipa` dosyasını seçin.
3. Kurulum bitince ana ekranda **ScreenTime Analiz** görünür.

## Aşama 7: İlk testi yapın

- [ ] Uygulama çökmeden açıldı
- [ ] Çocuk profili eklendi
- [ ] Bir izleme kaydı eklendi
- [ ] Rapor alındı
- [ ] Uygulama kapatılıp açıldı, kayıtlar duruyor
- [ ] SideStore'da **Refresh All** yapıldı, kayıtlar hâlâ duruyor

Uygulama açılırken çökerse bana haber verin ve mümkünse ne yaptığınızı yazın.

## Aşama 8: Sürekli kullanım kuralları

- **Hep aynı Apple ID'yi kullanın.** Başka ID ile kurarsanız yeni, boş bir uygulama olur.
- **Uygulamayı silmeyin.** Silmek verileri götürür. Süresi dolsa bile silmeden yenileyin.
- **LocalDevVPN bağlı kalsın.** Kapanırsa arka plan yenilemesi çalışmaz.
- Haftada bir SideStore > My Apps sayacına bakın. 2 günün altındaysa **Refresh All** deyin.
- Yeni sürümü aynı yolla (.ipa ile **+**) üstüne kurun. Veriler korunur.
- Önemli veriyi ayrıca dışa aktarma özelliğiyle yedeklemek en güvenlisidir.
- Ücretsiz hesapta aynı anda 3 uygulama olur. SideStore da bir hak kullanır.

## Sorun giderme

| Sorun | Ne yapmalı |
|-------|-----------|
| Actions kırmızı X | Summary'deki hata kutusunu bana gönderin |
| iloader/SideStore girişte hata verdi (örn. -80046) | Apple Ekim 2026'da giriş kuralını değiştirdi. iloader'ı son sürüme güncelleyin, olmazsa hata metnini bana gönderin |
| Failed to install | Kabloyu değiştirin, iTunes'u güncelleyin, bilgisayarı yeniden başlatın |
| Uygulama 7 gün sonra açılmıyor | SideStore'da Refresh All, olmazsa iloader ile yeniden kurun (silmeyin) |
| Bildirim gelmiyor | Ayarlar > Bildirimler > ScreenTime Analiz açık mı bakın. Arka plan görevlerini iOS kendi zamanlar, garanti edilmez |

## Bu klasörde neler değişti?

- `project.yml` (yeni): Xcode projesini bulutta üretir. Eski `project.pbxproj` sadece yer tutucuydu.
- `YENI_ios-build.yml` (yeni): İmzasız .ipa üreten yeni derleme akışı. Yukarıdaki kopyalama adımıyla eskinin yerine geçer. Eski hâli `_yedek_orijinal` klasöründe.
- `ContentView.swift`: Aynı ekran kodu `DashboardView.swift` ile iki kez tanımlıydı, kopya silindi.
- `ContentType.swift`: Çift tanımlı `color` özellikleri silindi.
- `EnumIdentifiable.swift` (yeni): `ForEach` hatalarını giderir.
- `SyncEngine.swift`: Yanlış değişken adı ve ağ izleyici hatası düzeltildi.
- `ScreenTimeApp.swift`: Arka plan görev çağrıları, tema ayarı ve günlük rapor düzeltildi.
- `ScreenTimeModels.swift`: Rapor türlerine `daily` eklendi.
- `ReportGenerator.swift`, `AcademicAnalysisEngine.swift`: Sorgu hatası önlendi.
- `Info.plist`: `arm64`, doğru arka plan kipi adları (`fetch`, `processing`).
- HealthKit/push yetki dosyası (`.entitlements`) derlemeye dahil edilmedi. Kodda kullanılmıyor ve ücretsiz hesapta çalışmaz. Dosya silinmedi.

Not: Bu değişiklikler bu makinede derlenerek denenemedi. Kesin sonuç Aşama 2'deki bulut derlemesinden çıkar.
