import SwiftUI

/// "Günün Özeti" kartı: özet cümlesi, denge çubuğu, ekran sınırı satırı ve seri çipi.
struct HomeDaySummaryCard: View {
    private let summary: DaySummary
    private let child: ChildProfile?
    private let streak: Int
    private let canMarkScreenFree: Bool
    private let onMarkScreenFree: () -> Void
    private let onStreakTap: () -> Void

    init(summary: DaySummary,
         child: ChildProfile?,
         streak: Int,
         canMarkScreenFree: Bool,
         onMarkScreenFree: @escaping () -> Void,
         onStreakTap: @escaping () -> Void) {
        self.summary = summary
        self.child = child
        self.streak = streak
        self.canMarkScreenFree = canMarkScreenFree
        self.onMarkScreenFree = onMarkScreenFree
        self.onStreakTap = onStreakTap
    }

    private var ageMonths: Int? { child?.ageInMonths }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Günün Özeti", systemImage: "sun.max.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(summary.headline)
                .font(.title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            if let hint = secondaryText {
                Text(hint)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if summary.screenFreeMinutes > 0 {
                DayBalanceBar(screenFreeMinutes: summary.screenFreeMinutes, screenMinutes: summary.screenMinutes)
                Text("Yalnızca kaydettiğiniz süreler gösterilir.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            limitSection

            if showMarkButton {
                Button(action: onMarkScreenFree) {
                    Label("Ekransız gün olarak işaretle", systemImage: "sun.and.horizon.fill")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.bordered)
                .tint(.green)
                .accessibilityHint("Bugünü ekransız gün olarak kaydeder")
            }

            if streak >= 2 {
                Button(action: onStreakTap) {
                    Label("🌱 \(streak) gün üst üste kayıt", systemImage: "flame.fill")
                        .labelStyle(StreakLabelStyle())
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.green.opacity(0.15)))
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(streak) gün üst üste kayıt serisi")
                .accessibilityHint("Rozetleri açar")
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// İşaretlenmemiş ama ekran kaydı olmayan ve etkinliği olan gün: isteğe bağlı işaretleme
    private var showMarkButton: Bool {
        canMarkScreenFree && !summary.isMarkedScreenFree && summary.sessionCount == 0 && summary.activityCount > 0
    }

    private var secondaryText: String? {
        if !summary.hasAnyRecord {
            return "Aşağıdan birkaç dokunuşla ekleyebilirsiniz."
        }
        if summary.activityCount == 0 && summary.sessionCount > 0 {
            return "Ekransız anları da eklerseniz günün dengesi burada görünür."
        }
        if summary.screenMinutes == 0 && summary.sessionCount > 0 {
            return "Görüntülü görüşmeler ekran süresine sayılmaz."
        }
        return nil
    }

    // MARK: - Ekran sınırı satırı

    @ViewBuilder
    private var limitSection: some View {
        if let months = ageMonths, months < 24 {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.blue)
                    .accessibilityHidden(true)
                Text("Bu yaşta görüntülü görüşme dışında ekran önerilmez (AAP, DSÖ).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        } else if let child, child.effectiveDailyLimit > 0 {
            let limit = child.effectiveDailyLimit
            let used = summary.screenMinutes
            VStack(alignment: .leading, spacing: 6) {
                Gauge(value: Double(min(used, limit)), in: 0...Double(limit)) {
                    Text("Ekran: \(used) / \(limit) dk")
                        .font(.subheadline)
                }
                .gaugeStyle(.accessoryLinearCapacity)
                .tint(limitStatus(used: used, limit: limit).color)

                let status = limitStatus(used: used, limit: limit)
                Label(status.text, systemImage: status.icon)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(status.color)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Ekran sınırı \(limit) dakika, \(used) dakika kullanıldı. \(limitStatus(used: used, limit: limit).text)")
            if let guide = child.guidelineMaxMinutes, guide > 0, child.dailyLimitMinutes > guide {
                Text("Bu yaş için önerilen üst sınır günde \(guide) dk (AAP, DSÖ).")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private struct LimitStatus {
        let text: String
        let icon: String
        let color: Color
    }

    private func limitStatus(used: Int, limit: Int) -> LimitStatus {
        if used > limit {
            return LimitStatus(text: "Sınırın \(used - limit) dk üzerinde", icon: "exclamationmark.triangle.fill", color: .orange)
        }
        if used == limit && used > 0 {
            return LimitStatus(text: "Günlük sınıra ulaşıldı", icon: "exclamationmark.circle.fill", color: .orange)
        }
        if Double(used) >= Double(limit) * 0.8 {
            return LimitStatus(text: "Sınıra yaklaşıldı", icon: "exclamationmark.circle", color: .orange)
        }
        return LimitStatus(text: "Sınır içinde", icon: "checkmark.circle.fill", color: .green)
    }
}

/// Seri çipinde simgeyi gizler (emoji metnin içinde)
private struct StreakLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.title
    }
}
