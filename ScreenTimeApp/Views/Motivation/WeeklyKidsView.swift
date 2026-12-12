import SwiftUI
import SwiftData

/// "Bu Hafta Neler Yaptık?" — çocukla birlikte bakılan, büyük simgeli haftalık sayfa (B5).
/// Ekran süresi sayısı GÖSTERİLMEZ; yalnızca yapılan ekransız etkinlikler ve olumlu vurgu.
/// Navigasyonla açılır, kendi NavigationStack'i yoktur.
struct WeeklyKidsView: View {
    @ObservedObject private var router = AppRouter.shared
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query private var sessions: [ScreenSession]
    @Query private var activities: [ScreenFreeActivity]
    @Query private var marks: [ScreenFreeDayMark]

    @State private var chosenChildId: UUID?
    @State private var weekOffset = 0

    private let initialChildId: UUID?

    init(childId: UUID?) {
        self.initialChildId = childId
        let cutoff = Calendar.current.date(byAdding: .day, value: -63, to: Calendar.current.startOfDay(for: Date())) ?? Date.distantPast
        _sessions = Query(filter: #Predicate<ScreenSession> { $0.endTime >= cutoff },
                          sort: \ScreenSession.startTime)
        _activities = Query(filter: #Predicate<ScreenFreeActivity> { $0.startTime >= cutoff },
                            sort: \ScreenFreeActivity.startTime)
        _marks = Query(filter: #Predicate<ScreenFreeDayMark> { $0.day >= cutoff },
                       sort: \ScreenFreeDayMark.day)
    }

    // MARK: - Veriler

    private var child: ChildProfile? {
        let id = chosenChildId ?? initialChildId ?? router.selectedChildId
        return children.first(where: { $0.id == id }) ?? children.first
    }

    private var week: (start: Date, end: Date) {
        let reference = Calendar.current.date(byAdding: .day, value: -7 * weekOffset, to: Date()) ?? Date()
        return MotivationService.weekBounds(containing: reference)
    }

    private var weekActivities: [ScreenFreeActivity] {
        guard let child else { return [] }
        let bounds = week
        return activities.filter { $0.childId == child.id && $0.startTime >= bounds.start && $0.startTime < bounds.end }
    }

    private var weekDays: [DaySummary] {
        guard let child else { return [] }
        let bounds = week
        let today = Calendar.current.startOfDay(for: Date())
        var result: [DaySummary] = []
        for offset in 0..<7 {
            guard let day = Calendar.current.date(byAdding: .day, value: offset, to: bounds.start), day <= today else { continue }
            result.append(DaySummaryService.summary(day: day, childId: child.id, sessions: sessions,
                                                    activities: activities, marks: marks,
                                                    dailyLimit: child.effectiveDailyLimit, ageMonths: child.ageInMonths))
        }
        return result
    }

    private var weekTitle: String {
        if weekOffset == 0 { return "Bu hafta" }
        if weekOffset == 1 { return "Geçen hafta" }
        let bounds = week
        let last = bounds.end.addingTimeInterval(-1)
        return bounds.start.formatted(.dateTime.day().month(.abbreviated)) + " – " + last.formatted(.dateTime.day().month(.abbreviated))
    }

    // MARK: - Görünüm

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if children.count >= 2 {
                    Picker("Çocuk", selection: Binding(get: { child?.id }, set: { chosenChildId = $0 })) {
                        ForEach(children) { item in
                            Text(item.name).tag(Optional(item.id))
                        }
                    }
                    .pickerStyle(.segmented)
                }

                weekSwitcher

                if child == nil {
                    ContentUnavailableView("Henüz çocuk profili yok",
                                           systemImage: "person.crop.circle.badge.plus",
                                           description: Text("Ayarlar'dan bir çocuk profili ekleyin."))
                } else if weekActivities.isEmpty && !weekDays.contains(where: { $0.isMarkedScreenFree }) {
                    emptyWeek
                } else {
                    header
                    if let best = MotivationService.bestDay(days: weekDays, dailyLimit: child?.effectiveDailyLimit) {
                        MotivationBestDayCard(day: best, highlights: highlights(for: best), large: true)
                    }
                    dayStrip
                    categoryGrid
                    weekBadges
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Bu Hafta Neler Yaptık?")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var weekSwitcher: some View {
        HStack {
            Button {
                weekOffset = min(weekOffset + 1, 8)
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.title2)
            }
            .disabled(weekOffset >= 8)
            .accessibilityLabel("Önceki hafta")

            Spacer()
            Text(weekTitle)
                .font(.headline)
            Spacer()

            Button {
                weekOffset = max(weekOffset - 1, 0)
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
            }
            .disabled(weekOffset == 0)
            .accessibilityLabel("Sonraki hafta")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text((child?.name ?? "") + " " + (weekOffset == 0 ? "bu hafta" : "o hafta"))
                .font(.title2.weight(.bold))
            Text(summarySentence)
                .font(.title3)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var summarySentence: String {
        let count = weekActivities.count
        let dayCount = Set(weekActivities.map { Calendar.current.startOfDay(for: $0.startTime) }).count
        let freeDays = weekDays.filter { $0.isScreenFreeDay }.count
        var parts: [String] = []
        if count > 0 { parts.append("\(dayCount) günde \(count) ekransız etkinlik 🎉") }
        if freeDays > 0 { parts.append("\(freeDays) ekransız gün 🌱") }
        return parts.joined(separator: " · ")
    }

    private var emptyWeek: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            Text(weekOffset == 0 ? "Bu hafta neler yapacağız?" : "O hafta için kayıt yok")
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("Parkta oyun, kitap, birlikte yemek… Ekransız etkinlik ekledikçe burası renklenecek.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if weekOffset == 0 {
                Button {
                    router.perform(.addScreenFree(childId: child?.id))
                } label: {
                    Label("Ekransız Etkinlik Ekle", systemImage: "leaf.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    /// Haftanın günleri: her günde yapılan etkinliklerin büyük simgeleri
    private var dayStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Gün gün")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(weekDays) { day in
                let items = weekActivities.filter { Calendar.current.isDate($0.startTime, inSameDayAs: day.day) }
                HStack(alignment: .center, spacing: 10) {
                    Text(day.day.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "tr_TR"))))
                        .font(.subheadline.weight(.semibold))
                        .frame(minWidth: 44, alignment: .leading)
                    if items.isEmpty {
                        if day.isMarkedScreenFree {
                            Label("Ekransız gün", systemImage: "sun.and.horizon.fill")
                                .font(.subheadline)
                                .foregroundStyle(.green)
                        } else {
                            Text("—")
                                .foregroundStyle(.tertiary)
                                .accessibilityLabel("Kayıt yok")
                        }
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(items) { activity in
                                    ZStack {
                                        Circle()
                                            .fill(activity.category.color.opacity(0.2))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: symbol(for: activity))
                                            .font(.title3)
                                            .foregroundStyle(activity.category.color)
                                    }
                                    .accessibilityElement(children: .ignore)
                                    .accessibilityLabel(activity.displayTitle)
                                }
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// Kategori başına kaç etkinlik yapıldı (büyük simgelerle)
    private var categoryGrid: some View {
        let counts = Dictionary(grouping: weekActivities, by: { $0.category }).mapValues { $0.count }
        let ordered = ScreenFreeCategory.allCases.filter { (counts[$0] ?? 0) > 0 }
        return VStack(alignment: .leading, spacing: 10) {
            Text("Neler yaptık?")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], spacing: 10) {
                ForEach(ordered) { category in
                    HStack(spacing: 10) {
                        Image(systemName: SafeSymbol.name(category.icon, fallback: "leaf.fill"))
                            .font(.title2)
                            .foregroundStyle(category.color)
                            .frame(width: 36)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(category.shortTitle)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(2)
                            Text("\(counts[category] ?? 0) kez")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .background(category.color.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    @ViewBuilder
    private var weekBadges: some View {
        if let child {
            let ids = MotivationService.badgeIdsEarnedThisWeek(childId: child.id, ageMonths: child.ageInMonths,
                                                               activities: activities, now: min(Date(), week.end.addingTimeInterval(-1)))
            let badges = MotivationService.applicableBadges(ageMonths: child.ageInMonths).filter { ids.contains($0.id) }
            if !badges.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(weekOffset == 0 ? "Bu haftanın rozetleri" : "O haftanın rozetleri")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                        ForEach(badges) { badge in
                            MotivationBadgeTile(badge: badge, earned: true, progress: nil, compact: true)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Yardımcılar

    private func symbol(for activity: ScreenFreeActivity) -> String {
        if let item = ContentCatalog.activity(id: activity.activityKey) {
            return SafeSymbol.name(item.sembol, fallback: item.sembolYedek ?? activity.category.icon)
        }
        return SafeSymbol.name(activity.category.icon, fallback: "leaf.fill")
    }

    /// En güzel gün için kısa vurgular (ör. "parkta oyun, kitap")
    private func highlights(for day: DaySummary) -> [String] {
        let items = weekActivities.filter { Calendar.current.isDate($0.startTime, inSameDayAs: day.day) }
        var seen = Set<String>()
        var result: [String] = []
        for item in items {
            let title = item.displayTitle.lowercased(with: Locale(identifier: "tr_TR"))
            if seen.insert(title).inserted { result.append(title) }
            if result.count >= 3 { break }
        }
        return result
    }
}
