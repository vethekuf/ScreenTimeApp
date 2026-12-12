import SwiftUI
import Charts

/// Günün ekransız etkinlik / ekran dengesini tek satırlık yığılı çubukla gösterir (Swift Charts).
/// Renk tek başına bilgi taşımaz: altında simgeli ve metinli açıklama satırı vardır.
struct DayBalanceBar: View {
    private let screenFreeMinutes: Int
    private let screenMinutes: Int

    init(screenFreeMinutes: Int, screenMinutes: Int) {
        self.screenFreeMinutes = max(0, screenFreeMinutes)
        self.screenMinutes = max(0, screenMinutes)
    }

    private struct Segment: Identifiable {
        let id: String
        let label: String
        let start: Int
        let end: Int
        let color: Color
    }

    private var segments: [Segment] {
        var list: [Segment] = []
        if screenFreeMinutes > 0 {
            list.append(Segment(id: "free", label: "Ekransız etkinlik", start: 0, end: screenFreeMinutes, color: .green))
        }
        if screenMinutes > 0 {
            list.append(Segment(id: "screen", label: "Ekran", start: screenFreeMinutes,
                                end: screenFreeMinutes + screenMinutes, color: .blue))
        }
        return list
    }

    private var total: Int { screenFreeMinutes + screenMinutes }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if total > 0 {
                Chart(segments) { segment in
                    BarMark(
                        xStart: .value("Başlangıç", segment.start),
                        xEnd: .value("Bitiş", segment.end),
                        y: .value("Gün", "Bugün")
                    )
                    .foregroundStyle(segment.color)
                    .cornerRadius(6)
                }
                .chartXScale(domain: 0...max(1, total))
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .chartLegend(.hidden)
                .frame(height: 22)
                .accessibilityHidden(true)
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { legendItems }
                VStack(alignment: .leading, spacing: 4) { legendItems }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder
    private var legendItems: some View {
        legendItem(icon: "leaf.fill", color: .green, title: "Ekransız",
                   value: DaySummaryService.formatDuration(screenFreeMinutes))
        legendItem(icon: "tv", color: .blue, title: "Ekran",
                   value: DaySummaryService.formatDuration(screenMinutes))
    }

    private func legendItem(icon: String, color: Color, title: String, value: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            Text(title + ": " + value)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var accessibilityText: String {
        "Günün dengesi. Ekransız etkinlik " + DaySummaryService.formatDuration(screenFreeMinutes)
            + ", ekran " + DaySummaryService.formatDuration(screenMinutes) + "."
    }
}
