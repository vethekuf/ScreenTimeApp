import SwiftUI

/// Bugün ekranındaki "Hızlı Kayıt" kartı (B1).
/// "Son etkinlikler" çipleri P2'nin `ScreenFreeCatalog.recent(from:childId:limit:)` sonucunu gösterir.
struct HomeQuickRecordCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let lastSessionSummary: String?
    private let recentActivities: [RecentScreenFree]
    private let showScreenFreeDayButton: Bool
    private let isTimerRunning: Bool
    private let onRepeatLast: () -> Void
    private let onQuickMinutes: (Int) -> Void
    private let onStartTimer: () -> Void
    private let onAddScreenFree: () -> Void
    private let onMarkScreenFreeDay: () -> Void
    private let onRecentActivity: (RecentScreenFree) -> Void

    static let quickMinutes = [15, 30, 45, 60]

    init(lastSessionSummary: String?,
         recentActivities: [RecentScreenFree],
         showScreenFreeDayButton: Bool,
         isTimerRunning: Bool,
         onRepeatLast: @escaping () -> Void,
         onQuickMinutes: @escaping (Int) -> Void,
         onStartTimer: @escaping () -> Void,
         onAddScreenFree: @escaping () -> Void,
         onMarkScreenFreeDay: @escaping () -> Void,
         onRecentActivity: @escaping (RecentScreenFree) -> Void) {
        self.lastSessionSummary = lastSessionSummary
        self.recentActivities = recentActivities
        self.showScreenFreeDayButton = showScreenFreeDayButton
        self.isTimerRunning = isTimerRunning
        self.onRepeatLast = onRepeatLast
        self.onQuickMinutes = onQuickMinutes
        self.onStartTimer = onStartTimer
        self.onAddScreenFree = onAddScreenFree
        self.onMarkScreenFreeDay = onMarkScreenFreeDay
        self.onRecentActivity = onRecentActivity
    }

    private var chipColumns: [GridItem] {
        [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 140 : 72), spacing: 8)]
    }

    private var actionColumns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        return [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Hızlı Kayıt")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            if let lastSessionSummary {
                Button(action: onRepeatLast) {
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.counterclockwise.circle.fill")
                            .font(.title2)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Son kaydı tekrarla")
                                .font(.subheadline.weight(.semibold))
                            Text(lastSessionSummary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .tint(.blue)
                .accessibilityLabel("Son kaydı tekrarla: " + lastSessionSummary)
                .accessibilityHint("Aynı kaydı şimdi biten bir izleme olarak ekler")
            }

            VStack(alignment: .leading, spacing: 8) {
                Label("Ekran süresi", systemImage: "tv")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: chipColumns, alignment: .leading, spacing: 8) {
                    ForEach(Self.quickMinutes, id: \.self) { minutes in
                        Button {
                            onQuickMinutes(minutes)
                        } label: {
                            Text(DaySummaryService.formatDuration(minutes))
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.blue)
                        .accessibilityLabel(DaySummaryService.formatDuration(minutes) + " ekran kaydı")
                        .accessibilityHint("Şimdi biten kısa bir ekran kaydı sayfası açar")
                    }
                }
            }

            LazyVGrid(columns: actionColumns, spacing: 8) {
                actionButton(title: isTimerRunning ? "Sayaç açık" : "Sayacı Başlat",
                             icon: "timer", color: .blue, disabled: isTimerRunning,
                             hint: "İzleme süresini ölçmeye başlar", action: onStartTimer)
                actionButton(title: "Ekransız Etkinlik", icon: "leaf.fill", color: .green, disabled: false,
                             hint: "Ekransız etkinlik kayıt sayfasını açar", action: onAddScreenFree)
                if showScreenFreeDayButton {
                    actionButton(title: "Ekransız Gün", icon: "sun.and.horizon.fill", color: .green, disabled: false,
                                 hint: "Bugünü ekransız gün olarak işaretler", action: onMarkScreenFreeDay)
                }
            }

            if !recentActivities.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Son etkinlikler", systemImage: "leaf")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(recentActivities) { item in
                                Button {
                                    onRecentActivity(item)
                                } label: {
                                    Label(item.title, systemImage: SafeSymbol.name(item.icon, fallback: "leaf.fill"))
                                        .font(.subheadline)
                                        .lineLimit(1)
                                }
                                .buttonStyle(.bordered)
                                .tint(.green)
                                .accessibilityLabel(item.title + (item.durationUnknown ? "" : ", " + DaySummaryService.formatDuration(item.minutes)))
                                .accessibilityHint("Bu etkinliği şimdi biten bir kayıt olarak ekler")
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func actionButton(title: String, icon: String, color: Color, disabled: Bool,
                              hint: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(.bordered)
        .tint(color)
        .disabled(disabled)
        .accessibilityLabel(title)
        .accessibilityHint(hint)
    }
}
