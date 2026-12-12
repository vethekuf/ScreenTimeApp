import SwiftUI

/// "Günün Akışı": ekran ve ekransız etkinlik kayıtları saat sırasıyla (A3).
/// Her satırda renk + simge + "Ekran"/"Ekransız" metni birlikte bulunur.
struct DayTimelineView: View {
    private let entries: [DayTimelineEntry]
    private let ageMonths: Int?
    private let onSelect: (DayTimelineEntry) -> Void
    private let onAddScreen: () -> Void
    private let onAddScreenFree: () -> Void

    init(entries: [DayTimelineEntry],
         ageMonths: Int?,
         onSelect: @escaping (DayTimelineEntry) -> Void,
         onAddScreen: @escaping () -> Void,
         onAddScreenFree: @escaping () -> Void) {
        self.entries = entries
        self.ageMonths = ageMonths
        self.onSelect = onSelect
        self.onAddScreen = onAddScreen
        self.onAddScreenFree = onAddScreenFree
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Günün Akışı")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if !entries.isEmpty {
                    Text("Düzenlemek için dokunun")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if entries.isEmpty {
                emptyState
            } else {
                ForEach(entries) { entry in
                    Button {
                        onSelect(entry)
                    } label: {
                        DayTimelineRow(entry: entry, ageMonths: ageMonths)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Kaydı düzenlemek veya silmek için açar")
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "clock.badge.questionmark")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("Günün akışı burada görünecek")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("Ekran ya da ekransız bir etkinlik eklediğinizde saat sırasıyla burada listelenir.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { emptyButtons }
                VStack(spacing: 8) { emptyButtons }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var emptyButtons: some View {
        Button(action: onAddScreen) {
            Label("İzleme Ekle", systemImage: "tv")
        }
        .buttonStyle(.bordered)
        .tint(.blue)
        Button(action: onAddScreenFree) {
            Label("Ekransız Etkinlik Ekle", systemImage: "leaf.fill")
        }
        .buttonStyle(.bordered)
        .tint(.green)
    }
}

/// Zaman çizelgesinin tek satırı
struct DayTimelineRow: View {
    private let entry: DayTimelineEntry
    private let ageMonths: Int?

    init(entry: DayTimelineEntry, ageMonths: Int?) {
        self.entry = entry
        self.ageMonths = ageMonths
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(entry.start.formatted(date: .omitted, time: .shortened))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, alignment: .leading)
                .padding(.top, 4)

            ZStack {
                Circle()
                    .fill(iconColor)
                    .frame(width: 36, height: 36)
                Image(systemName: iconName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                if !detail.isEmpty {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                if !flags.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(flags, id: \.icon) { flag in
                            Label(flag.text, systemImage: flag.icon)
                                .font(.caption2)
                                .foregroundStyle(flag.color)
                        }
                    }
                }
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 4) {
                Text(durationText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Label(kindText, systemImage: kindIcon)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(kindColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(kindColor.opacity(0.15)))
            }
        }
        .padding(10)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private struct Flag {
        let icon: String
        let text: String
        let color: Color
    }

    private var isScreen: Bool {
        if case .screen = entry { return true }
        return false
    }

    private var kindText: String { isScreen ? "Ekran" : "Ekransız" }
    private var kindIcon: String { isScreen ? "tv" : "leaf.fill" }
    private var kindColor: Color { isScreen ? .blue : .green }

    private var iconName: String {
        switch entry {
        case .screen(let session):
            return session.contentCategory.icon
        case .screenFree(let activity):
            if let item = ContentCatalog.activity(id: activity.activityKey) {
                return SafeSymbol.name(item.sembol, fallback: item.sembolYedek ?? activity.category.icon)
            }
            return SafeSymbol.name(activity.category.icon, fallback: "leaf.fill")
        }
    }

    private var iconColor: Color {
        switch entry {
        case .screen(let session): return session.contentCategory.color
        case .screenFree(let activity): return activity.category.color
        }
    }

    private var title: String {
        switch entry {
        case .screen(let session): return session.specificContent
        case .screenFree(let activity): return activity.displayTitle
        }
    }

    private var detail: String {
        switch entry {
        case .screen(let session):
            var parts = [session.deviceType.displayName]
            if let place = session.place { parts.append(place.title) }
            return parts.joined(separator: " · ")
        case .screenFree(let activity):
            var parts: [String] = [activity.category.shortTitle]
            let companions = activity.companions.map { $0.title }
            if !companions.isEmpty { parts.append(companions.joined(separator: ", ")) }
            return parts.joined(separator: " · ")
        }
    }

    private var flags: [Flag] {
        guard case .screen(let session) = entry else { return [] }
        var list: [Flag] = []
        if session.coViewing {
            list.append(Flag(icon: "person.2.fill", text: "Birlikte", color: .green))
        }
        if session.nearBedtime == true {
            list.append(Flag(icon: "moon.fill", text: "Yatışa yakın", color: .indigo))
        }
        if session.duringMeal == true {
            list.append(Flag(icon: "fork.knife", text: "Yemekte", color: .orange))
        }
        if !session.countsTowardScreenTime(childAgeMonths: ageMonths) {
            list.append(Flag(icon: "video.fill", text: "Sınıra sayılmaz", color: .secondary))
        }
        return list
    }

    private var durationText: String {
        switch entry {
        case .screen(let session):
            return DaySummaryService.formatDuration(session.durationMinutes)
        case .screenFree(let activity):
            return activity.durationUnknown ? "Süre yok" : DaySummaryService.formatDuration(activity.durationMinutes)
        }
    }

    private var accessibilityText: String {
        var parts: [String] = [entry.start.formatted(date: .omitted, time: .shortened), kindText, title]
        if !detail.isEmpty { parts.append(detail) }
        parts.append(durationText)
        parts.append(contentsOf: flags.map { $0.text })
        return parts.joined(separator: ", ")
    }
}
