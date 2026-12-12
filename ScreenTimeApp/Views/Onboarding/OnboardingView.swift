import SwiftUI
import SwiftData

/// İlk açılışta gösterilen 3 adımlı tanıtım. Metinler `activities_tr.json > tanitim` dosyasından gelir.
/// 3. sayfada çocuk profili oluşturma ve bildirim izni (bağlamlı izin) bulunur.
struct OnboardingView: View {
    private let onFinish: () -> Void

    @ObservedObject private var notificationManager = NotificationManager.shared
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @State private var page = 0
    @State private var showChildEditor = false
    @State private var askedPermission = false

    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
    }

    /// Katalog okunamazsa kullanılan yedek metinler
    private static let fallbackSteps: [CatalogOnboardingStep] = [
        CatalogOnboardingStep(sira: 1, sembol: "chart.bar.xaxis", sembolYedek: "chart.bar.fill",
                              baslik: "Ekran ve ekransız zaman, tek yerde",
                              metin: "Çocuğunuzun ekran süresini ve ekransız etkinliklerini kaydedin; haftalık özetler ve kaynaklı ipuçları yeni fikirler sunar.",
                              dugme: "Devam"),
        CatalogOnboardingStep(sira: 2, sembol: "lock.shield.fill", sembolYedek: "lock.fill",
                              baslik: "Verileriniz telefonunuzda kalır",
                              metin: "Girdiğiniz tüm bilgiler yalnızca bu cihazda saklanır. Hesap açmanız gerekmez; verileriniz herhangi bir sunucuya gönderilmez ve üçüncü kişilerle paylaşılmaz.",
                              dugme: "Devam"),
        CatalogOnboardingStep(sira: 3, sembol: "info.circle.fill", sembolYedek: "info.circle",
                              baslik: "Bilgilendirme amaçlıdır",
                              metin: "Uygulamadaki bilgiler genel bilgilendirme amaçlıdır ve tıbbi tavsiye yerine geçmez. Çocuğunuzun gelişimiyle ilgili sorularınız için çocuk doktorunuza danışın.",
                              dugme: "Anladım, başlayalım")
    ]

    private var steps: [CatalogOnboardingStep] {
        let list = ContentCatalog.onboardingSteps
        return list.count >= 3 ? Array(list.prefix(3)) : Self.fallbackSteps
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Geç") { onFinish() }
                    .padding()
                    .accessibilityHint(Text("Tanıtımı kapatır"))
            }

            TabView(selection: $page) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    ScrollView {
                        pageContent(step: step, index: index)
                            .padding(.horizontal, 24)
                            .padding(.bottom, 24)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < steps.count - 1 {
                    withAnimation { page += 1 }
                } else {
                    onFinish()
                }
            } label: {
                Text(buttonTitle)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .sheet(isPresented: $showChildEditor) {
            ChildProfileEditorView()
        }
        .task { await notificationManager.refreshAuthorizationStatus() }
    }

    private var buttonTitle: String {
        guard page < steps.count else { return "Başlayalım" }
        let title = steps[page].dugme ?? ""
        if title.isEmpty { return page < steps.count - 1 ? "Devam" : "Başlayalım" }
        return title
    }

    @ViewBuilder
    private func pageContent(step: CatalogOnboardingStep, index: Int) -> some View {
        VStack(spacing: 20) {
            SafeSymbolImage(step.sembol, fallback: step.sembolYedek)
                .font(.system(size: 56))
                .foregroundStyle(.blue)
                .padding(.top, 24)
                .accessibilityHidden(true)

            Text(step.baslik)
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text(step.metin)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if index == 1 {
                Text("Telefonunuzun kendi yedeği (iCloud veya bilgisayar) açıksa, uygulama verileri bu yedeğe dahil olabilir.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if index == steps.count - 1 {
                startSection
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Sayfa \(index + 1) / \(steps.count)"))
    }

    private var childrenAddedText: String {
        children.count == 1 ? "Çocuk profili eklendi" : String(children.count) + " çocuk profili eklendi"
    }

    private var startSection: some View {
        VStack(spacing: 12) {
            Text("Başlayalım")
                .font(.headline)
                .padding(.top, 8)
            Text("Çocuğunuzun profilini ekleyin. Akşamları eksik kalan günler için nazik bir hatırlatma isterseniz izin verebilirsiniz.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if children.isEmpty {
                Button {
                    showChildEditor = true
                } label: {
                    Label("Çocuk Profili Oluştur", systemImage: "person.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } else {
                Label(childrenAddedText, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }

            if notificationManager.authorizationStatus == .notDetermined && !askedPermission {
                Button {
                    askedPermission = true
                    Task { await notificationManager.requestAuthorizationIfNeeded() }
                } label: {
                    Label("Hatırlatmalara İzin Ver", systemImage: "bell.badge")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } else if notificationManager.isAuthorized {
                Label("Hatırlatmalar açık", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else if notificationManager.authorizationStatus == .denied {
                Text("Hatırlatmalara daha sonra Ayarlar'dan izin verebilirsiniz.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
