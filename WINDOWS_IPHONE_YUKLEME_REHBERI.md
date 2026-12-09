# Windows'tan iPhone 15'e Uygulama Yükleme Rehberi
## (Apple Developer Program Üyesi Değilseniz)

---

## 🎯 Senaryo
- **Windows bilgisayarınız var** (Xcode yok)
- **Apple Developer Program üyesi DEĞİLSİNIZ** ($99/yıl ödemiyorsunuz)
- **iPhone 15**'e uygulamanızı yüklemek istiyorsunuz

---

## ✅ ÇÖZÜM: AltStore / SideStore / Sideloadly

Apple Developer Program üyesi olmadan iPhone'a uygulama yüklemek için **AltStore** (veya **SideStore** / **Sideloadly**) kullanın. Bu yöntem **Apple ID'nizle** (ücretsiz Apple ID) imzalama yapar ve 7 günde bir yenileme gerektirir.

---

## 📋 Adım Adım Rehber

### 1️⃣ **IPA Dosyasını Oluşturun (Mac Gerektirir)**

Bu adım **Mac gerektirir**. Eğer Mac'iniz yoksa:
- **Mac'iniz olan bir arkadaşınızdan** IPA'yı oluşturmasını isteyin
- **MacinCloud** / **MacStadium** gibi bulut Mac servisleri kullanın (saatlik ~$1)
- **GitHub Actions** ile otomatik build alın (`.github/workflows/ios-build.yml` hazır)

**Mac'te yapılması gerekenler:**
```bash
# 1. Projeyi açın
open ScreenTimeApp.xcodeproj

# 2. Product → Archive → Distribute App → Development
# 3. IPA dosyasını kaydedin: ScreenTimeApp.ipa
```

---

### 2️⃣ **AltStore Kurulumu (Windows'ta)**

#### Bilgisayarınıza:
1. **iTunes** (Microsoft Store'dan - Microsoft Store sürümü)
2. **iCloud for Windows** (Microsoft Store'dan)
3. **AltStore** (https://altstore.io → Windows installer)

#### iPhone 15'te:
1. **Settings → General → VPN & Device Management** → Developer App'i güvenin
2. **Safari** ile `altstore.io` → "Download AltStore" → "Open in AltStore"
3. AltStore açılacak → Apple ID girin → "Trust" deyin

---

### 3️⃣ **IPA Yükleme (Windows'ta)**

#### Seçenek A: **AltStore ile** (Önerilen)
1. iPhone'u USB-C kabloyla Windows'a bağlayın
2. **AltStore (Windows)** açın → "My Apps" → `+` butonu
3. `ScreenTimeApp.ipa` dosyasını seçin
4. Apple ID/şifre girin → Yükleme başlar
4. iPhone'da **Settings → General → VPN & Device Management** → Geliştirici uygulamayı "Trust" edin

#### Seçenek B: **Sideloadly** (Alternatif)
1. [Sideloadly.io](https://sideloadly.io) → Windows indir
2. iPhone bağlayın → IPA seçin → Apple ID girin → "Start"
3. Aynı "Trust" işlemini yapın

#### Seçenek C: **SideStore** (iPhone'da doğrudan - Bilgisayar gerekmez)
1. Safari ile `sidestore.io` → "Install SideStore"
2. SideStore aç → Settings → Signing → Apple ID gir
3. "Browse" → IPA dosyasını seç (Files app/Drive/Dropbox'dan) → Install

---

## ⚠️ **ÖNEMLİ KISITLAMALAR (Apple Developer Program Olmadan)**

| Kısıtlama | Detay |
|-----------|-------|
| **7 Gün Kuralı** | İmza 7 günde süresi dolar → Yeniden yükleme/yenileme gerekir |
| **3 Uygulama Limiti** | Aynı anda max 3 yan yana yüklenebilir |
| **Push Notification Çalışmaz** | `aps-environment` entitlement'i yok → Push bildirim gelmez |
| **HealthKit Çalışmaz** | `com.apple.developer.healthkit` entitlement'i yok |
| **Background Fetch** | `background-processing` yetkisi developer programı gerektirir |
| **TestFlight / App Store** | Yükleyemezsiniz (sadece yerel yükleme) |

---

## 📱 iPhone 15'e Yükleme Kontrol Listesi

| Adım | Yapıldı mı? |
|------|-------------|
| ✅ IPA dosyası hazır (Mac/Cloud Mac) | [ ] |
| ✅ iTunes + iCloud Windows kuruldu | [ ] |
| ✅ AltStore/Sideloadly/SideStore kuruldu | [ ] |
| ✅ iPhone 15 USB-C ile bağlandı | [ ] |
| ✅ "Trust this computer" onaylandı | [ ] |
| ✅ AltStore/Sideloadly ile IPA yüklendi | [ ] |
| ✅ Ayarlar → Genel → VPN ve Cihaz Yönetimi → "Trust" | [ ] |
| ✅ Uygulama açıldı, çökmeden açıldı | [ ] |
| ✅ Çocuk profili eklendi, kurs eklendi | [ ] |
| ✅ İzleme eklendi, rapor alındı | [ ] |

---

## 🔄 7 Gün Sonra Ne Olur?

**İmza süresi dolar → Uygulama açılmaz.**

**Yenileme Yöntemleri:**
1. **AltStore**: iPhone'da AltStore aç → "My Apps" → Refresh → Yeniden imzalar
2. **Sideloadly**: Bilgisayara bağla → "Resign" / "Refresh" → Tekrar yükle
3. **SideStore**: iPhone'da SideStore aç → Refresh → Yeniden imzalar

**Otomatik Yenileme:** AltStore arka planda Wi-Fi + şarjda otomatik yeniler (ayarlar → "Background Refresh").

---

## 🔧 Windows'tan GitHub Actions ile IPA Oluşturma (Mac'siz)

Eğer **GitHub repo'nuz varsa**, `.github/workflows/ios-build.yml` hazır. Sadece:

1. **GitHub Settings → Secrets → Actions** → `DEVELOPMENT_TEAM` ekleyin (Apple Developer Team ID)
2. Repo'ya push yapın → Actions → "iOS Build & Deploy" çalışır
3. **Artifacts** → `ScreenTimeApp-ipa` indirin → Windows'ta Sideloadly/AltStore ile yükleyin

> ⚠️ **Not:** GitHub Actions macOS runner kullanır, yani Mac'e ihtiyacınız **yok**. Sadece Apple Developer hesabı (ücretsiz Apple ID) gerektirir.

---

## 📋 Son Kontrol Listesi (iPhone 15'e Yüklemeden Önce)

| Kontrol | Durum |
|--------|-------|
| IPA dosyası mevcut mu? | [ ] |
| iPhone 15 iOS 17+ mi? | [ ] |
| USB-C kablo orijinal/kaliteli mi? | [ ] |
| iTunes + iCloud Windows kurulu mu? | [ ] |
| AltStore / Sideloadly / SideStore kurulu mu? | [ ] |
| Apple ID / şifre hazır mı? | [ ] |
| iPhone "Developer Mode" açık mı? (Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu) | [ ] |

---

## 🆘 Sorun Giderme

| Sorun | Çözüm |
|-------|-------|
| "Untrusted Developer" hatası | Ayarlar → Genel → VPN ve Cihaz Yönetimi → Profil → "Güven" |
| "Failed to install" | USB kablo değiştirin / iTunes güncelleyin / Bilgisayarı yeniden başlatın |
| "Provisioning profile expired" | AltStore/Sideloadly ile "Resign" / "Refresh" yapın |
| "App crashes on launch" | iPhone'ı yeniden başlatın / iOS güncelleyin / Uygulamayı silip tekrar yükleyin |
| Background bildirim gelmiyor | Apple Developer Program üyesi değilseniz **normal** (Push notification çalışmaz) |

---

## 📞 Destek Kanalları

| Platform | Link |
|----------|------|
| **AltStore Resmi** | https://altstore.io |
| **Sideloadly** | https://sideloadly.io |
| **SideStore** | https://sidestore.io |
| **AltStore Discord** | discord.gg/altstore |
| **r/sideloadly** | reddit.com/r/sideloadly |

---

## ⚖️ Yasal Uyarı

> Bu rehber **kişisel kullanım / geliştirme testleri** içindir. 
> Uygulama App Store'a yayınlanacaksa **Apple Developer Program ($99/yıl)** şarttır.
> 7 günlük imza sınırlaması Apple'ın güvenlik politikasıdır, atlatılamaz.

---

*Son güncelleme: 9 Aralık 2026 | ScreenTimeApp v1.0 | Windows → iPhone 15 Yükleme Rehberi*