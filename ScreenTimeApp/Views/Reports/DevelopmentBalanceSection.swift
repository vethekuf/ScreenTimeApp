import SwiftUI

/// "Ekran Dışı Dünya: Gelişim Alanları" (B4). Yalnız kaydedilen ekransız etkinliklerden hesaplanır.
/// Bir etkinlik birden çok alana sayılabildiği için alan toplamı ekransız toplamdan büyük olabilir.
struct DevelopmentBalanceSection: View {
    private let balance: [DevelopmentArea: Int]
    private let suggestion: String
    private let byCategory: [BalanceCategoryMinutes]
    private let onAddScreenFree: (() -> Void)?

    init(report: AnalysisReport, onAddScreenFree: (() -> Void)? = nil) {
        let extras = report.extras
        var values: [DevelopmentArea: Int] = [:]
        for area in DevelopmentArea.allCases {
            values[area] = extras.developmentBalance[area.rawValue] ?? 0
        }
        self.balance = values
        self.suggestion = extras.balanceSuggestion
        var categories: [BalanceCategoryMinutes] = []
        for category in ScreenFreeCategory.allCases {
            let minutes = extras.screenFreeByCategory[category.rawValue] ?? 0
            if minutes > 0 { categories.append(BalanceCategoryMinutes(category: category, minutes: minutes)) }
        }
        self.byCategory = categories.sorted { $0.minutes > $1.minutes }
        self.onAddScreenFree = onAddScreenFree
    }

    private var maxValue: Int { max(1, balance.values.max() ?? 1) }

    private var hasData: Bool { balance.values.contains { $0 > 0 } }

    private var highest: DevelopmentArea? {
        guard hasData else { return nil }
        return DevelopmentArea.allCases.max { (balance[$0] ?? 0) < (balance[$1] ?? 0) }
    }

    private var lowest: DevelopmentArea? {
        guard hasData else { return nil }
        return DevelopmentArea.allCases.min { (balance[$0] ?? 0) < (balance[$1] ?? 0) }
    }

    private var summarySentence: String {
        guard let highest, let lowest, highest != lowest else { return "" }
        return "En çok " + highest.title + " alanında zaman geçirildi. " + lowest.title + " biraz daha az görünüyor."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ekran Dışı Dünya: Gelişim Alanları")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            if hasData {
                filledContent
            } else {
                emptyContent
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var filledContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(DevelopmentArea.allCases) { area in
                AreaBarRow(area: area, minutes: balance[area] ?? 0, maxValue: maxValue)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)

        if !summarySentence.isEmpty {
            Text(summarySentence)
                .font(.subheadline)
        }

        if !suggestion.isEmpty {
            Label {
                Text(suggestion)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.orange)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }

        if !byCategory.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Etkinlik türleri")
                    .font(.subheadline.weight(.semibold))
                ForEach(byCategory) { item in
                    HStack {
                        Label(item.category.shortTitle, systemImage: item.category.icon)
                            .foregroundStyle(item.category.color)
                        Spacer()
                        Text(DaySummaryService.formatDuration(item.minutes))
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    .accessibilityElement(children: .combine)
                }
            }
        }

        Text("Bu denge yalnızca kaydettiğiniz ekransız etkinliklerden hesaplanır. Bir etkinlik birden çok alana sayılabilir.")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var emptyContent: some View {
        Text("Bu dönemde ekransız etkinlik kaydı yok. Park, kitap, oyun... küçük anlar da sayılır.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        if let onAddScreenFree {
            Button(action: onAddScreenFree) {
                Label("Ekransız Etkinlik Ekle", systemImage: "leaf.fill")
            }
            .buttonStyle(.bordered)
        }
    }

    private var accessibilitySummary: String {
        let parts = DevelopmentArea.allCases.map { area in
            area.title + " " + DaySummaryService.formatDuration(balance[area] ?? 0)
        }
        return "Gelişim alanları. " + parts.joined(separator: ", ")
    }
}

private struct BalanceCategoryMinutes: Identifiable {
    let category: ScreenFreeCategory
    let minutes: Int
    var id: String { category.rawValue }
}

private struct AreaBarRow: View {
    let area: DevelopmentArea
    let minutes: Int
    let maxValue: Int

    private var fraction: CGFloat {
        CGFloat(minutes) / CGFloat(max(1, maxValue))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(area.title, systemImage: area.icon)
                    .font(.subheadline)
                    .foregroundStyle(area.color)
                Spacer(minLength: 8)
                Text(DaySummaryService.formatDuration(minutes))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.systemGray5))
                    Capsule()
                        .fill(area.color)
                        .frame(width: max(minutes > 0 ? 6 : 0, geometry.size.width * fraction))
                }
            }
            .frame(height: 10)
        }
    }
}
