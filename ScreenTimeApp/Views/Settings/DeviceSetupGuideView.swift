import SwiftUI

/// Çocuğun kullandığı cihazlarda ebeveyn denetimini adım adım kurmak için genel rehber.
struct DeviceSetupGuideView: View {
    @Environment(\.dismiss) private var dismiss
    /// Tamamlanan adımların kimlikleri, virgülle ayrılmış olarak saklanır
    @AppStorage("deviceGuide.completed") private var completedRaw: String = ""
    @State private var expanded: Set<String> = []

    private let sections = GuideSection.all

    private var completed: Set<String> {
        Set(completedRaw.split(separator: ",").map(String.init))
    }

    private var totalSteps: Int { sections.reduce(0) { $0 + $1.steps.count } }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Bu rehber; telefon, tablet ve televizyonda yaşa uygun içerik, süre sınırı ve satın alma kontrolünü kurmanıza yardım eder. Yalnızca çocuğunuzun kullandığı cihazların bölümlerini uygulamanız yeterlidir.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        ProgressView(value: Double(completed.count), total: Double(max(1, totalSteps)))
                        Text("\(completed.count) / \(totalSteps) adım tamamlandı")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                ForEach(sections) { section in
                    Section {
                        DisclosureGroup(isExpanded: Binding(
                            get: { expanded.contains(section.id) },
                            set: { isOpen in
                                if isOpen { expanded.insert(section.id) } else { expanded.remove(section.id) }
                            }
                        )) {
                            Text(section.why)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 4)

                            ForEach(section.steps) { step in
                                GuideStepRow(step: step, isDone: completed.contains(step.id)) {
                                    toggle(step.id)
                                }
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: section.icon)
                                    .font(.title3)
                                    .foregroundStyle(section.color)
                                    .frame(width: 32)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(section.title)
                                        .font(.subheadline.weight(.semibold))
                                    Text("\(section.steps.filter { completed.contains($0.id) }.count) / \(section.steps.count) adım · yaklaşık \(section.minutes) dk")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section {
                    Text("Teknik önlemler tek başına yeterli değildir. Aile içinde konuşulmuş kurallar, ekransız alanlar ve birlikte izleme en etkili korumadır (AAP, 2016).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Menü adları cihaz modeline ve yazılım sürümüne göre küçük farklılıklar gösterebilir.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    if !completed.isEmpty {
                        Button("İlerlemeyi sıfırla", role: .destructive) {
                            completedRaw = ""
                        }
                    }
                }
            }
            .navigationTitle("Cihaz Güvenlik Rehberi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }

    private func toggle(_ id: String) {
        var set = completed
        if set.contains(id) { set.remove(id) } else { set.insert(id) }
        completedRaw = set.sorted().joined(separator: ",")
    }
}

struct GuideStepRow: View {
    let step: GuideStep
    let isDone: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isDone ? Color.green : Color.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    Text(step.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .strikethrough(isDone, color: .secondary)
                    Text(LocalizedStringKey(step.detail))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct GuideStep: Identifiable {
    let id: String
    let title: String
    let detail: String
}

struct GuideSection: Identifiable {
    let id: String
    let title: String
    let icon: String
    let color: Color
    let minutes: Int
    let why: String
    let steps: [GuideStep]

    static let all: [GuideSection] = [
        GuideSection(
            id: "net", title: "Ev İnterneti", icon: "wifi", color: .teal, minutes: 10,
            why: "Evdeki tüm cihazları tek noktadan korumanın en kolay yolu internet hizmetindeki aile filtresidir.",
            steps: [
                GuideStep(id: "net1", title: "Güvenli İnternet Hizmeti'ni açın",
                          detail: "İnternet servis sağlayıcınızın müşteri hizmetleri veya internet sitesi üzerinden ücretsiz **Güvenli İnternet Hizmeti**ni etkinleştirin."),
                GuideStep(id: "net2", title: "“Çocuk” ya da “Aile” profilini seçin",
                          detail: "**Çocuk profili** yalnızca uygun bulunmuş sitelere izin verir; **Aile profili** zararlı içerikleri engeller. Okul öncesi için çocuk profili daha uygundur."),
                GuideStep(id: "net3", title: "Modem yönetim şifresini değiştirin",
                          detail: "Modemin varsayılan yönetici şifresini değiştirerek ayarların başkaları tarafından değiştirilmesini önleyin."),
            ]),
        GuideSection(
            id: "ios", title: "iPhone ve iPad", icon: "iphone", color: .blue, minutes: 15,
            why: "Apple cihazlarda Ekran Süresi; süre sınırı, içerik kısıtlaması ve satın alma onayını tek yerden yönetir.",
            steps: [
                GuideStep(id: "ios1", title: "Aile Paylaşımı ile çocuk hesabı oluşturun",
                          detail: "**Ayarlar › [adınız] › Aile Paylaşımı** bölümünden çocuğunuz için bir hesap ekleyin. Böylece ayarları kendi telefonunuzdan yönetebilirsiniz."),
                GuideStep(id: "ios2", title: "Ekran Süresi'ni açın ve parola belirleyin",
                          detail: "**Ayarlar › Ekran Süresi** bölümünü açın ve çocuğun bilmediği bir **Ekran Süresi parolası** belirleyin."),
                GuideStep(id: "ios3", title: "Kapalı Kalma Süresi ayarlayın",
                          detail: "Uyku saatini kapsayacak şekilde (ör. 19:30–07:30) **Kapalı Kalma Süresi** tanımlayın; yatmadan önceki saat de ekransız kalsın."),
                GuideStep(id: "ios4", title: "Uygulama limitleri koyun",
                          detail: "**Uygulama Limitleri** ile video ve oyun uygulamalarına günlük süre sınırı ekleyin (2-5 yaş için toplam en fazla 1 saat önerilir)."),
                GuideStep(id: "ios5", title: "İçerik kısıtlamalarını yaşa göre ayarlayın",
                          detail: "**İçerik ve Gizlilik Sınırlamaları** bölümünde uygulama, film ve web içeriği için yaşa uygun sınırı seçin."),
                GuideStep(id: "ios6", title: "Satın almadan önce onay isteyin",
                          detail: "Aile Paylaşımı'nda **Satın Almadan Önce Sor** özelliğini açın; uygulama içi satın alımlar sizin onayınıza düşer."),
            ]),
        GuideSection(
            id: "and", title: "Android Telefon ve Tablet", icon: "candybarphone", color: .green, minutes: 15,
            why: "Android cihazlarda Google'ın ücretsiz Family Link uygulaması benzer denetimleri sağlar.",
            steps: [
                GuideStep(id: "and1", title: "Family Link'i kurun",
                          detail: "Kendi telefonunuza **Google Family Link** uygulamasını indirin ve çocuğunuz için bir Google hesabı oluşturup bağlayın."),
                GuideStep(id: "and2", title: "Günlük süre ve yatma saati belirleyin",
                          detail: "Family Link'te **Günlük sınır** ve **Uyku vakti** ayarlarını yapın."),
                GuideStep(id: "and3", title: "Google Play onayını açın",
                          detail: "Uygulama indirme ve satın alma işlemlerinin sizin onayınızla yapılmasını sağlayın; içerik sınırını yaşa göre seçin."),
            ]),
        GuideSection(
            id: "tv", title: "Akıllı Televizyon", icon: "tv", color: .orange, minutes: 10,
            why: "Televizyon çoğu evde en uzun açık kalan ekrandır; uygulama ve kanal kilidi önemlidir.",
            steps: [
                GuideStep(id: "tv1", title: "Ebeveyn kilidi PIN'i belirleyin",
                          detail: "Televizyonun **Ayarlar** menüsündeki **Ebeveyn Denetimi** ya da **Çocuk Kilidi** bölümünden bir PIN belirleyin."),
                GuideStep(id: "tv2", title: "Yayın ve uygulama yaş sınırını ayarlayın",
                          detail: "Yaşa uygun olmayan programlar ve uygulamalar için PIN istenmesini sağlayın; çocuğun kendi başına açabileceği uygulamaları sınırlayın."),
                GuideStep(id: "tv3", title: "Video uygulamalarında çocuk profili kullanın",
                          detail: "Netflix, Disney+ ve benzeri uygulamalarda **çocuk profili** oluşturun ve **otomatik oynatmayı** kapatın."),
            ]),
        GuideSection(
            id: "yt", title: "YouTube Kids", icon: "play.rectangle.fill", color: .red, minutes: 5,
            why: "Okul öncesi çocuklar için denetimsiz video platformları yerine çocuklara özel, onaylı içerik modu önerilir.",
            steps: [
                GuideStep(id: "yt1", title: "Ebeveyn hesabıyla çocuk profili açın",
                          detail: "YouTube Kids'te çocuğunuz için ayrı bir profil oluşturun ve yaş grubunu seçin."),
                GuideStep(id: "yt2", title: "“Yalnızca onaylı içerik” modunu seçin",
                          detail: "Profil ayarlarında içerik ayarını **yalnızca onayladığınız video ve kanallar** olacak şekilde değiştirin."),
                GuideStep(id: "yt3", title: "Aramayı kapatın ve zamanlayıcı kurun",
                          detail: "**Arama** özelliğini kapatın ve uygulamanın **zamanlayıcı** özelliğiyle süre sınırı koyun."),
            ]),
        GuideSection(
            id: "home", title: "Ev Kuralları", icon: "house.fill", color: .purple, minutes: 10,
            why: "Teknik ayarlar, ailenin birlikte belirlediği kurallarla desteklendiğinde etkili olur.",
            steps: [
                GuideStep(id: "home1", title: "Ekransız alanları belirleyin",
                          detail: "**Yemek masası, araba ve yatak odası** ekransız alanlar olsun (AAP önerisi)."),
                GuideStep(id: "home2", title: "Cihazları geceleri oda dışında şarj edin",
                          detail: "Tablet ve telefonlar için ortak bir şarj yeri belirleyin."),
                GuideStep(id: "home3", title: "Bitiş kuralını önceden konuşun",
                          detail: "Ekran başlamadan **ne zaman ve nasıl biteceğini** çocukla konuşun; bitiş için birkaç dakika önceden uyarı verin."),
            ]),
    ]
}
