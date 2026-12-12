import Foundation

/// Bir çocuğun bir günlük özeti (ekran + ekransız etkinlik + ekransız gün işareti).
struct DaySummary: Identifiable, Equatable {
    /// startOfDay
    let day: Date
    /// Sınıra sayılan ekran dakikası (24 ay altında görüntülü görüşme hariç)
    let screenMinutes: Int
    let screenFreeMinutes: Int
    /// O güne düşen ekran kaydı sayısı (görüntülü görüşme dahil)
    let sessionCount: Int
    let activityCount: Int
    let isMarkedScreenFree: Bool
    let dailyLimit: Int?

    var id: Date { day }

    /// En az bir kayıt var mı (ekran, ekransız etkinlik ya da ekransız gün işareti)
    var hasAnyRecord: Bool { sessionCount > 0 || activityCount > 0 || isMarkedScreenFree }

    /// Ekran 0 VE (işaretli ya da en az bir ekransız etkinlik)
    var isScreenFreeDay: Bool { screenMinutes == 0 && (isMarkedScreenFree || activityCount > 0) }

    var withinLimit: Bool? {
        guard let limit = dailyLimit else { return nil }
        return screenMinutes <= limit
    }

    /// 0...1; ikisi de 0 ise 0
    var screenFreeShare: Double {
        let total = screenMinutes + screenFreeMinutes
        guard total > 0 else { return 0 }
        return Double(screenFreeMinutes) / Double(total)
    }

    /// Örn. "Bugün ekransız bir gün 🌱", "2 saat ekransız etkinlik, 30 dk ekran", "Bugün için henüz kayıt yok"
    var headline: String {
        let isToday = Calendar.current.isDateInToday(day)
        if !hasAnyRecord {
            return isToday ? "Bugün için henüz kayıt yok" : "Bu gün için kayıt yok"
        }
        if isScreenFreeDay {
            return isToday ? "Bugün ekransız bir gün 🌱" : "Ekransız bir gün 🌱"
        }
        var parts: [String] = []
        if screenFreeMinutes > 0 {
            parts.append(DaySummaryService.formatDuration(screenFreeMinutes) + " ekransız etkinlik")
        } else if activityCount > 0 {
            parts.append(String(activityCount) + " ekransız etkinlik")
        }
        if screenMinutes > 0 || sessionCount > 0 {
            parts.append(DaySummaryService.formatDuration(screenMinutes) + " ekran")
        }
        return parts.joined(separator: ", ")
    }
}

/// Günün akışındaki tek satır
enum DayTimelineEntry: Identifiable {
    case screen(ScreenSession)
    case screenFree(ScreenFreeActivity)

    var id: String {
        switch self {
        case .screen(let session): return "s-" + session.id.uuidString
        case .screenFree(let activity): return "f-" + activity.id.uuidString
        }
    }

    var start: Date {
        switch self {
        case .screen(let session): return session.startTime
        case .screenFree(let activity): return activity.startTime
        }
    }

    var end: Date {
        switch self {
        case .screen(let session): return session.endTime
        case .screenFree(let activity): return activity.endTime
        }
    }
}

/// Saf hesaplar. Hiçbiri veritabanına yazmaz; @Query ile alınmış dizilerle çalışır.
enum DaySummaryService {
    /// Gün aralığı [startOfDay, ertesi gün)
    static func dayBounds(_ day: Date, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return (start, end)
    }

    static func summary(day: Date, childId: UUID, sessions: [ScreenSession],
                        activities: [ScreenFreeActivity], marks: [ScreenFreeDayMark],
                        dailyLimit: Int? = nil, ageMonths: Int? = nil,
                        calendar: Calendar = .current) -> DaySummary {
        let bounds = dayBounds(day, calendar: calendar)
        var screen = 0
        var sessionCount = 0
        for session in sessions where session.childId == childId && session.overlaps(from: bounds.start, to: bounds.end) {
            sessionCount += 1
            if session.countsTowardScreenTime(childAgeMonths: ageMonths) {
                screen += session.minutes(from: bounds.start, to: bounds.end)
            }
        }
        var free = 0
        var activityCount = 0
        for activity in activities where activity.childId == childId && activity.overlaps(from: bounds.start, to: bounds.end) {
            activityCount += 1
            if !activity.durationUnknown {
                free += activity.minutes(from: bounds.start, to: bounds.end)
            }
        }
        let marked = marks.contains { $0.childId == childId && calendar.isDate($0.day, inSameDayAs: bounds.start) }
        return DaySummary(day: bounds.start, screenMinutes: screen, screenFreeMinutes: free,
                          sessionCount: sessionCount, activityCount: activityCount,
                          isMarkedScreenFree: marked, dailyLimit: dailyLimit)
    }

    /// En eskiden en yeniye, `endingAt` günü dahil `lastDays` gün
    static func summaries(lastDays: Int, endingAt: Date = Date(), childId: UUID, sessions: [ScreenSession],
                          activities: [ScreenFreeActivity], marks: [ScreenFreeDayMark],
                          dailyLimit: Int? = nil, ageMonths: Int? = nil,
                          calendar: Calendar = .current) -> [DaySummary] {
        guard lastDays > 0 else { return [] }
        let lastDay = calendar.startOfDay(for: endingAt)
        let ownSessions = sessions.filter { $0.childId == childId }
        let ownActivities = activities.filter { $0.childId == childId }
        let ownMarks = marks.filter { $0.childId == childId }
        var result: [DaySummary] = []
        for offset in stride(from: lastDays - 1, through: 0, by: -1) {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: lastDay) else { continue }
            result.append(summary(day: day, childId: childId, sessions: ownSessions, activities: ownActivities,
                                  marks: ownMarks, dailyLimit: dailyLimit, ageMonths: ageMonths, calendar: calendar))
        }
        return result
    }

    /// Gün ile kesişen kayıtlar, başlangıca göre artan
    static func timeline(day: Date, childId: UUID, sessions: [ScreenSession],
                         activities: [ScreenFreeActivity], calendar: Calendar = .current) -> [DayTimelineEntry] {
        let bounds = dayBounds(day, calendar: calendar)
        var entries: [DayTimelineEntry] = []
        for session in sessions where session.childId == childId && session.overlaps(from: bounds.start, to: bounds.end) {
            entries.append(.screen(session))
        }
        for activity in activities where activity.childId == childId && activity.overlaps(from: bounds.start, to: bounds.end) {
            entries.append(.screenFree(activity))
        }
        return entries.sorted { $0.start < $1.start }
    }

    /// 45 -> "45 dk", 120 -> "2 saat", 75 -> "1 saat 15 dk"
    static func formatDuration(_ minutes: Int) -> String {
        let value = max(0, minutes)
        if value < 60 { return String(value) + " dk" }
        let hours = value / 60
        let rest = value % 60
        if rest == 0 { return String(hours) + " saat" }
        return String(hours) + " saat " + String(rest) + " dk"
    }

    static func screenFreeMinutesByCategory(_ activities: [ScreenFreeActivity], childId: UUID,
                                            from: Date, to: Date) -> [ScreenFreeCategory: Int] {
        var result: [ScreenFreeCategory: Int] = [:]
        for activity in activities where activity.childId == childId && activity.overlaps(from: from, to: to) {
            let minutes = activity.durationUnknown ? 0 : activity.minutes(from: from, to: to)
            result[activity.category, default: 0] += minutes
        }
        return result
    }

    /// Tüm alanlar anahtar olarak bulunur (yoksa 0). Bir etkinlik, katalogdaki her alanına
    /// dakikasının tamamını yazar (bölünmez); toplam ekransız dakikaya eşit olmak zorunda değildir.
    static func developmentBalance(_ activities: [ScreenFreeActivity], childId: UUID,
                                   from: Date, to: Date) -> [DevelopmentArea: Int] {
        var result: [DevelopmentArea: Int] = [:]
        for area in DevelopmentArea.allCases { result[area] = 0 }
        for activity in activities where activity.childId == childId && activity.overlaps(from: from, to: to) {
            let minutes = activity.durationUnknown ? 0 : activity.minutes(from: from, to: to)
            for area in ContentCatalog.areas(activityKey: activity.activityKey, category: activity.category) {
                result[area, default: 0] += minutes
            }
        }
        return result
    }

    /// En düşük alan için katalogdaki öneri cümlelerinden biri (güne göre döngüsel). Hepsi 0 ise "".
    static func balanceSuggestion(_ balance: [DevelopmentArea: Int], day: Date = Date(),
                                  calendar: Calendar = .current) -> String {
        guard balance.values.contains(where: { $0 > 0 }) else { return "" }
        var lowest: DevelopmentArea?
        var lowestValue = Int.max
        for area in DevelopmentArea.allCases {
            let value = balance[area] ?? 0
            if value < lowestValue {
                lowestValue = value
                lowest = area
            }
        }
        guard let area = lowest else { return "" }
        let sentences = ContentCatalog.areaSuggestions(area)
        guard !sentences.isEmpty else { return "" }
        let index = (calendar.ordinality(of: .day, in: .era, for: day) ?? 0) % sentences.count
        return sentences[index]
    }

    /// [from, to) aralığındaki KAYITLI günler (startOfDay, artan). Ortalama paydası budur.
    static func recordedDays(childId: UUID, from: Date, to: Date, sessions: [ScreenSession],
                             activities: [ScreenFreeActivity], marks: [ScreenFreeDayMark],
                             calendar: Calendar = .current) -> [Date] {
        var days = Set<Date>()
        var day = calendar.startOfDay(for: from)
        while day < to {
            let next = calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400)
            let start = max(day, from)
            let end = min(next, to)
            let hasSession = sessions.contains { $0.childId == childId && $0.overlaps(from: start, to: end) }
            let hasActivity = hasSession ? false : activities.contains { $0.childId == childId && $0.overlaps(from: start, to: end) }
            let hasMark = (hasSession || hasActivity) ? false : marks.contains { $0.childId == childId && calendar.isDate($0.day, inSameDayAs: day) }
            if hasSession || hasActivity || hasMark {
                days.insert(day)
            }
            day = next
        }
        return days.sorted()
    }

    /// total / kayıtlı gün, yuvarlanmış; kayıtlı gün 0 ise 0
    static func averagePerRecordedDay(total: Int, recordedDayCount: Int) -> Int {
        guard recordedDayCount > 0 else { return 0 }
        return Int((Double(total) / Double(recordedDayCount)).rounded())
    }
}
