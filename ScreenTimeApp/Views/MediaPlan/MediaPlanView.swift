import SwiftUI
import SwiftData

/// Aile Medya Planı (AAP Family Media Plan yaklaşımı): ailede tek kayıt. Navigasyonla açılır,
/// kendi NavigationStack'i yoktur. Plan düz metin olarak paylaşılabilir.
struct MediaPlanView: View {
    @Query(sort: \MediaPlan.createdAt) private var plans: [MediaPlan]
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]

    @State private var showEditor = false
    @State private var showShare = false

    init() {}

    private var plan: MediaPlan? { plans.first }

    var body: some View {
        List {
            if let plan, !MediaPlanText.isEmpty(plan) {
                planSections(plan)
            } else {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "house.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.green)
                            .accessibilityHidden(true)
                        Text("Ailenizin ekran kurallarını birlikte belirleyin")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        Text("Ekransız alanlar, ekransız saatler ve aile alışkanlıklarını seçin; planı buzdolabına asmak ya da eşinizle paylaşmak için metin olarak gönderin.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button {
                            showEditor = true
                        } label: {
                            Label("Planı Oluştur", systemImage: "square.and.pencil")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
            }

            Section {
                Text("Plan, Amerikan Pediatri Akademisi'nin (AAP) aile medya planı önerisine dayanır. Kurallar ailenize göre değiştirilebilir; zorunlu değildir.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Aile Medya Planı")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let plan, !MediaPlanText.isEmpty(plan) {
                    Button {
                        showShare = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Planı paylaş")
                    Button("Düzenle") { showEditor = true }
                }
            }
        }
        .sheet(isPresented: $showEditor) {
            MediaPlanEditorView(plan: plan, ageMonthsList: children.map { $0.ageInMonths })
        }
        .sheet(isPresented: $showShare) {
            if let plan {
                ShareSheet(items: [MediaPlanText.make(plan: plan, childNames: children.map { $0.name })])
            }
        }
    }

    @ViewBuilder
    private func planSections(_ plan: MediaPlan) -> some View {
        let zones = plan.screenFreeZones
        if !zones.isEmpty {
            Section("Ekransız alanlar") {
                ForEach(zones, id: \.self) { item in
                    MediaPlanRuleRow(item: item)
                }
            }
        }

        let windows = plan.quietWindows
        if !windows.isEmpty {
            Section("Ekransız saatler") {
                ForEach(windows) { window in
                    HStack(spacing: 12) {
                        Image(systemName: "clock.fill")
                            .foregroundStyle(.indigo)
                            .frame(width: 28)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(window.label.isEmpty ? "Ekransız zaman" : window.label)
                                .font(.subheadline.weight(.medium))
                            Text(MediaPlanText.windowText(window))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if window.remind && plan.remindersEnabled {
                            Image(systemName: "bell.fill")
                                .foregroundStyle(.secondary)
                                .accessibilityLabel("Hatırlatma açık")
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }

        let agreements = plan.familyAgreements
        if !agreements.isEmpty {
            Section("Aile anlaşmalarımız") {
                ForEach(agreements, id: \.self) { item in
                    MediaPlanRuleRow(item: item)
                }
            }
        }

        if !plan.note.isEmpty {
            Section("Notumuz") {
                Text(plan.note)
                    .font(.body)
            }
        }

        Section {
            Text("Son güncelleme: " + plan.updatedAt.formatted(date: .abbreviated, time: .omitted))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// Plan maddesi: katalog kural kimliğiyse başlığı + simgesi, değilse serbest metin
struct MediaPlanRuleRow: View {
    private let item: String

    init(item: String) {
        self.item = item
    }

    private var rule: CatalogPlanRule? {
        ContentCatalog.shared.planRules.first { $0.id == item }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let rule {
                SafeSymbolImage(rule.sembol, fallback: rule.sembolYedek ?? "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                Text(rule.baslik)
                    .font(.subheadline)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                Text(item)
                    .font(.subheadline)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Planın düz metin hâli (paylaşım) ve yardımcı biçimlendirmeler
enum MediaPlanText {
    static func isEmpty(_ plan: MediaPlan) -> Bool {
        plan.screenFreeZones.isEmpty && plan.familyAgreements.isEmpty && plan.quietWindows.isEmpty
            && plan.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func title(for item: String) -> String {
        ContentCatalog.shared.planRules.first { $0.id == item }?.baslik ?? item
    }

    static func minuteText(_ minute: Int) -> String {
        let value = max(0, min(minute, 24 * 60 - 1))
        return String(format: "%02d:%02d", value / 60, value % 60)
    }

    static let weekdayNames = [1: "Paz", 2: "Pzt", 3: "Sal", 4: "Çar", 5: "Per", 6: "Cum", 7: "Cmt"]

    static func windowText(_ window: QuietWindow) -> String {
        var text = minuteText(window.startMinute) + "–" + minuteText(window.endMinute)
        if window.weekdays.isEmpty || window.weekdays.count == 7 {
            text += " · her gün"
        } else {
            let order = [2, 3, 4, 5, 6, 7, 1]
            let names = order.filter { window.weekdays.contains($0) }.compactMap { weekdayNames[$0] }
            text += " · " + names.joined(separator: ", ")
        }
        return text
    }

    static func make(plan: MediaPlan, childNames: [String]) -> String {
        var lines: [String] = []
        lines.append("🏠 Aile Medya Planımız")
        if !childNames.isEmpty {
            lines.append(childNames.joined(separator: ", ") + " ve ailesi")
        }
        if !plan.screenFreeZones.isEmpty {
            lines.append("")
            lines.append("📵 Ekransız alanlar")
            for item in plan.screenFreeZones { lines.append("• " + title(for: item)) }
        }
        if !plan.quietWindows.isEmpty {
            lines.append("")
            lines.append("⏰ Ekransız saatler")
            for window in plan.quietWindows {
                let label = window.label.isEmpty ? "Ekransız zaman" : window.label
                lines.append("• " + label + ": " + windowText(window))
            }
        }
        if !plan.familyAgreements.isEmpty {
            lines.append("")
            lines.append("🤝 Aile anlaşmalarımız")
            for item in plan.familyAgreements { lines.append("• " + title(for: item)) }
        }
        let note = plan.note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty {
            lines.append("")
            lines.append("📝 " + note)
        }
        lines.append("")
        lines.append("Güncelleme: " + plan.updatedAt.formatted(date: .abbreviated, time: .omitted))
        return lines.joined(separator: "\n")
    }
}
