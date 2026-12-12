import SwiftUI

/// "Önceki döneme göre" kartı. Yön her zaman simge + sözcükle verilir; renk yalnız destektir
/// (istenen yön yeşil, diğeri gri; kırmızı kullanılmaz).
/// Önceki dönemde yeterli kayıtlı gün yoksa (ReportGenerator değerleri nil bırakır) hiçbir şey çizmez.
struct ReportComparisonCard: View {
    private let currentScreen: Int
    private let previousScreen: Int?
    private let currentScreenFree: Int
    private let previousScreenFree: Int?

    init(report: AnalysisReport) {
        let extras = report.extras
        self.currentScreen = report.totalScreenTimeMinutes
        self.previousScreen = report.extrasJSON == nil ? nil : extras.previousScreenMinutes
        self.currentScreenFree = extras.screenFreeMinutes
        self.previousScreenFree = report.extrasJSON == nil ? nil : extras.previousScreenFreeMinutes
    }

    init(currentScreen: Int, previousScreen: Int?, currentScreenFree: Int, previousScreenFree: Int?) {
        self.currentScreen = currentScreen
        self.previousScreen = previousScreen
        self.currentScreenFree = currentScreenFree
        self.previousScreenFree = previousScreenFree
    }

    /// Kart gösterilecek mi
    var hasData: Bool { previousScreen != nil || previousScreenFree != nil }

    var body: some View {
        if hasData {
            VStack(alignment: .leading, spacing: 10) {
                Text("Önceki döneme göre")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                if let previousScreen {
                    ComparisonRow(title: "Toplam ekran", current: currentScreen, previous: previousScreen, lowerIsBetter: true)
                }
                if let previousScreenFree {
                    ComparisonRow(title: "Ekransız etkinlik", current: currentScreenFree, previous: previousScreenFree, lowerIsBetter: false)
                }
                Text("Aynı uzunluktaki bir önceki dönemle karşılaştırılır.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct ComparisonRow: View {
    let title: String
    let current: Int
    let previous: Int
    let lowerIsBetter: Bool

    private var difference: Int { current - previous }

    private var directionWord: String {
        if difference == 0 { return "değişmedi" }
        return difference > 0 ? "arttı" : "azaldı"
    }

    private var icon: String {
        if difference == 0 { return "equal" }
        return difference > 0 ? "arrow.up" : "arrow.down"
    }

    private var tint: Color {
        if difference == 0 { return Color.secondary }
        let improved = lowerIsBetter ? difference < 0 : difference > 0
        return improved ? Color.green : Color.secondary
    }

    private var changeText: String {
        if difference == 0 { return directionWord }
        return DaySummaryService.formatDuration(abs(difference)) + " " + directionWord
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                titleBlock
                Spacer(minLength: 8)
                changeBlock
            }
            VStack(alignment: .leading, spacing: 4) {
                titleBlock
                changeBlock
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title + ": " + DaySummaryService.formatDuration(current) + ", önceki dönem "
                            + DaySummaryService.formatDuration(previous) + ", " + changeText)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline)
            Text(DaySummaryService.formatDuration(current) + " (önceki: " + DaySummaryService.formatDuration(previous) + ")")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var changeBlock: some View {
        Label(changeText, systemImage: icon)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
    }
}
