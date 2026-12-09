import SwiftUI

struct DeviceSetupGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var currentStep = 0
    @State private var completedSteps: Set<Int> = []
    
    private let steps = DeviceSetupStep.allSteps
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Progress Bar
                ProgressView(value: Double(completedSteps.count), total: Double(steps.count))
                    .padding(.horizontal)
                    .padding(.top, 8)
                
                Text("\(completedSteps.count) / \(steps.count) tamamlandı")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)
                
                // Step Content
                TabView(selection: $currentStep) {
                    ForEach(steps.indices, id: \.self) { index in
                        StepView(step: steps[index], stepNumber: index + 1, totalSteps: steps.count, isCompleted: completedSteps.contains(index)) {
                            if !completedSteps.contains(index) {
                                completedSteps.insert(index)
                            }
                            // Auto-advance after completion
                            if index < steps.count - 1 {
                                withAnimation {
                                    currentStep = index + 1
                                }
                            } else {
                                dismiss()
                            }
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                
                // Navigation Buttons
                HStack {
                    if currentStep > 0 {
                        Button("Geri") {
                            withAnimation {
                                currentStep -= 1
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                    
                    Spacer()
                    
                    if currentStep < steps.count - 1 {
                        Button("İleri") {
                            withAnimation {
                                currentStep += 1
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Button("Tamamla") {
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding()
            }
            .navigationTitle("Cihaz Sertleştirme (15 dk)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Step Model
struct DeviceSetupStep: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let estimatedMinutes: Int
    let instructions: [String]
    let verification: String
    let warning: String?
    
    static let allSteps: [DeviceSetupStep] = [
        DeviceSetupStep(
            title: "1. Modem DNS Ayarı",
            subtitle: "Tüm ev trafiğini temizler (5 dk)",
            icon: "wifi.router",
            color: .blue,
            estimatedMinutes: 5,
            instructions: [
                "Tarayıcıya `192.168.1.1` veya `192.168.0.1` yazın (modem altındaki etiketten)",
                "Kullanıcı: `admin` / Şifre: `admin` (veya etiketten)",
                "**WAN / İnternet / DHCP / DNS Ayarları** menüsünü bulun",
                "DNS 1: `185.228.168.168`  /  DNS 2: `185.228.169.169` (CleanBrowsing Family)",
                "Kaydet → Modem yeniden başlat (güç kapaç/ac)",
                "Misafir ağı: Ayrı SSID + Farklı şifre (veya kapalı)"
            ],
            verification: "Telefonda `dnsleaktest.com` açın → 'CleanBrowsing' IP (185.228.168.x) yazıyorsa OK",
            warning: "BTK Güvenli İnternet sayfası erişilemiyorsa CleanBrowsing birincil çözümdür"
        ),
        DeviceSetupStep(
            title: "2. Samsung Tablet - Samsung Kids",
            subtitle: "Çocuk profilleri ve uygulama kilidi (4 dk)",
            icon: "tablet.landscape",
            color: .purple,
            estimatedMinutes: 4,
            instructions: [
                "**Ayarlar → Samsung Kids** → Aç (ilk kezse 'Başlat')",
                "**Profil Yönet → + Profil Ekle** → 2 profil: **Kız (4)** 🟢 / **Erkek (5)** 🔵",
                "**Her profilde: Uygulama Ekle/Çıkar** → İzin verilen 7 uygulama:",
                "  ✅ TRT Çocuk, YouTube Kids, MentalUP, Satranç, Yazı, Sesli Kitap (TRT Dinle), Meraklı Minik",
                "  ❌ Play Store, Chrome, YouTube (ana), Galaxy Store, Ayarlar **KAPALI**",
                "**Süre Ayarı** → Kız: **25dk/gün** (2×10-15) / Erkek: **30dk/gün** (2×15)",
                "**Uyku Vakti: 20:00–07:00** (otomatik kapanış)",
                "**Profil Değiştirme Kilidi: AÇIK** (PIN ile) — Çocuk kendi profilden çıkamaz",
                "**PIN Belirle** → Sadece anne/baba bilir; 5 yanlışta `kidshome.pin@samsung.com` ile sıfırlama"
            ],
            verification: "Çocuk profili aç → YouTube (ana) YOK mu? Profil değiştiremiyor mu? Süre dolunca kapanıyor mu?",
            warning: "Model Notu: Galaxy Tab A9+ (One UI 5.1/6), S6 Lite (3.1→5), A7 Lite (3.1→4) — Profil kilidi One UI 6.1+ standart; model bazlı doğrulama önerilir"
        ),
        DeviceSetupStep(
            title: "3. Samsung TV - Çocuk Profili",
            subtitle: "YouTube Kids Onaylı mod + PIN (3 dk)",
            icon: "tv.fill",
            color: .green,
            estimatedMinutes: 3,
            instructions: [
                "**Ana Menü → Ayarlar (dişli) → Genel → Sistem Yöneticisi**",
                "**Çocuk Profili → Profil Oluştur** (Yaş: 4-5)",
                "**Uygulama Kilidi (App Lock)** → YouTube (ana), Web Browser, Samsung TV Plus, Mağaza **KILITLI/GİZLİ**",
                "Sadece görünür: TRT Çocuk, YouTube Kids, TRT EBA, Netflix Kids (varsa)",
                "**YouTube Kids Uygulaması İçinde** → Profil: **Onaylanan İçerik Modu** + Arama KAPALI + Otomatik Oynatma KAPALI + Zamanlayıcı: 35dk",
                "**TV PIN (4 hane)** — Varsayılan `0000` DEĞİŞTİR",
                "**Ses Limiti: Maks %70** (Korumalı menüden)",
                "**İçerik Derecelendirmesi: 4-5 yaş** (Otomatik filtre)"
            ],
            verification: "Çocuk profili aç → YouTube (ana) PIN ister mi? Arama kapalı mı? 35dk sonra kapanıyor mu?",
            warning: "Tizen 8 (2024+) 'Parental Lock' kısayolu Discover ekranına eklendi. Onaylanan İçerik TV arayüzünden ayarlanabilir."
        ),
        DeviceSetupStep(
            title: "4. iPhone 15 (iOS 17/18) - Screen Time",
            subtitle: "Family Sharing + Per-child limit (3 dk)",
            icon: "iphone.gen3.radiowaves.left.and.right",
            color: .orange,
            estimatedMinutes: 3,
            instructions: [
                "**Ayarlar → [İsim] → Family Sharing** → 'Üye Ekle' → 'Çocuk Hesabı Oluştur' (Yaş: 4 / 5) → Anne/baba 'Organizer'",
                "**Ayarlar → Screen Time → [Çocuk Adı]** → **Screen Time Aç** → 'Bu iPhone'u Yönet'",
                "**İçerik ve Gizlilik Kısıtlamaları → Aç** → Web İçeriği → **'Sınırlı Yetkili Web Siteleri'** → Sadece 3 site ekle:",
                "  1. `trtcocuk.net.tr`  2. `youtubekids.com`  3. `merakliminik.tubitak.gov.tr` — Safari tamamen kilitli",
                "**Uygulama Limitleri** → **Her çocuk profilinde ayrı:** Ekle → Tüm Uygulamalar → **Günlük 20dk**",
                "(Tablet ≤55dk paylaşımlı + Telefon her çocuk 20dk = **TOPLAM ≤75dk**)",
                "**Gece Modu / Odaklanma → 'Uyku'** → **20:00–07:00** → İzin Verilenler: Sadece Telefon + Mesaj (Anne/Baba)",
                "**İndirme/Satın Alma İzinleri → 'Onayla' (Ask to Buy)** — Ebeveyn onayı zorunlu (FaceID/Şifre)"
            ],
            verification: "Safari `google.com` gitmez; YouTube Kids açılır; her çocuk 20dk sonra kilitlenir; 20:00 ekran kapanır mı?",
            warning: "Family Sharing'da her çocuğa AYRI 'Uygulama Limitleri' atanır (doğru kullanım). 'TOPLAM 45dk' yazımı yanlıştır; her çocuk 20dk ayrı limitlidir."
        ),
        DeviceSetupStep(
            title: "✅ Test ve Son Kontrol",
            subtitle: "Tüm cihazları doğrulayın (1 dk)",
            icon: "checkmark.shield.fill",
            color: .green,
            estimatedMinutes: 1,
            instructions: [
                "**Tablet**: Kız profili → 25dk limit → YouTube (ana) YOK → Profil değiştiremiyor → 20:00 kapanıyor",
                "**Tablet**: Erkek profili → 30dk limit → YouTube (ana) YOK → Profil değiştiremiyor → 20:00 kapanıyor",
                "**TV**: Çocuk profili → YouTube (ana) PIN ister → Arama kapalı → 35dk sonra kapanıyor",
                "**iPhone (Kız)**: Safari `google.com` gitmez → YouTube Kids açılır → 20dk kilitlenir → 20:00 kapanır",
                "**iPhone (Erkek)**: Aynı testler → Her çocuk **ayrı 20dk** limiti",
                "**Modem DNS**: `dnsleaktest.com` → 'CleanBrowsing' IP (185.228.168.x) yazıyorsa OK",
                "**Haftalık 5 dk kontrol**: DNS testi, Samsung Kids raporu, TV PIN deneme, iPhone raporu, YouTube Kids liste kontrolü"
            ],
            verification: "Tüm testler PASS → Aile sözleşmesini imzalayın, kartları buzdolabına asın, Hafta 0 başlatın!",
            warning: nil
        )
    ]
}

// MARK: - Step View
struct StepView: View {
    let step: DeviceSetupStep
    let stepNumber: Int
    let totalSteps: Int
    let isCompleted: Bool
    let onComplete: () -> Void
    
    @State private var expandedInstructions: Set<Int> = []
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(step.color.opacity(0.2))
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: step.icon)
                            .font(.system(size: 36))
                            .foregroundStyle(step.color)
                    }
                    
                    VStack(spacing: 4) {
                        Text("Adım \(stepNumber) / \(totalSteps)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Text(step.title)
                            .font(.title2)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)
                        
                        Text(step.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    
                    // Time estimate
                    HStack(spacing: 4) {
                        Image(systemName: "clock.fill")
                        Text("~\(step.estimatedMinutes) dakika")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(step.color.opacity(0.1))
                    .clipShape(Capsule())
                }
                .padding(.horizontal)
                
                // Instructions
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(step.instructions.indices, id: \.self) { index in
                        InstructionRow(
                            number: index + 1,
                            instruction: step.instructions[index],
                            isExpanded: expandedInstructions.contains(index),
                            onTap: {
                                withAnimation {
                                    if expandedInstructions.contains(index) {
                                        expandedInstructions.remove(index)
                                    } else {
                                        expandedInstructions.insert(index)
                                    }
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal)
                
                // Verification
                VStack(alignment: .leading, spacing: 8) {
                    Label("✅ Doğrulama", systemImage: "checkmark.seal.fill")
                        .font(.headline)
                        .foregroundStyle(.green)
                    
                    Text(step.verification)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
                
                // Warning
                if let warning = step.warning {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("⚠️ Önemli Not", systemImage: "exclamationmark.triangle.fill")
                            .font(.headline)
                            .foregroundStyle(.orange)
                        
                        Text(warning)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
                }
                
                // Complete Button
                if !isCompleted {
                    Button(action: onComplete) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Bu adımı tamamladım")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .padding(.horizontal)
                } else {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Tamamlandı ✓")
                            .fontWeight(.semibold)
                            .foregroundStyle(.green)
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.bottom, 20)
        }
        .background(Color(.systemGroupedBackground))
    }
}

struct InstructionRow: View {
    let number: Int
    let instruction: String
    let isExpanded: Bool
    let onTap: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: onTap) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.2))
                            .frame(width: 28, height: 28)
                        
                        Text("\(number)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.blue)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(instruction)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        if isExpanded {
                            Text("Detay için dokunun")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
            }
            .buttonStyle(.plain)
            
            if isExpanded {
                // Additional details could go here
                Color.clear.frame(height: 0)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}