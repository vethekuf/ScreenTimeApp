import Foundation

/// B5 olumlu motivasyon: seriler, haftanın en güzel günü ve rozetler.
/// Saf hesaplar: veritabanına yazmaz, rozetler saklanmaz (her seferinde kayıtlardan hesaplanır).
/// "Görüldü" bilgisi yalnızca UserDefaults "motivation.seenBadges" anahtarında tutulur.
enum MotivationService {
    static let seenKey = "motivation.seenBadges"
    /// Haftalık rozetlerde geriye bakılan en fazla hafta sayısı (performans sınırı)
    static let maxWeeksBack = 104

    /// Pazartesi ile başlayan hafta takvimi (Türkiye)
    static func weekCalendar(base: Calendar = .current) -> Calendar {
        var cal = base
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4
        return cal
    }

    /// Verilen tarihin içinde bulunduğu haftanın [başlangıç, bitiş) aralığı (Pazartesi 00:00'dan)
    static func weekBounds(containing date: Date, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let cal = weekCalendar(base: calendar)
        if let interval = cal.dateInterval(of: .weekOfYear, for: date) {
            return (interval.start, interval.end)
        }
        let start = cal.startOfDay(for: date)
        return (start, start.addingTimeInterval(7 * 86_400))
    }

    // MARK: - Seriler

    /// Kayıt serisi: bugünden geriye kayıtlı (hasAnyRecord) günler; bugün kayıtsızsa dünden sayılır.
    static func recordStreak(days: [DaySummary], today: Date, calendar: Calendar = .current) -> Int {
        streak(days: days, today: today, calendar: calendar) { $0.hasAnyRecord }
    }

    /// Ekransız etkinlik serisi: en az bir ekransız etkinlik kaydedilen ardışık günler.
    static func screenFreeActivityStreak(days: [DaySummary], today: Date, calendar: Calendar = .current) -> Int {
        streak(days: days, today: today, calendar: calendar) { $0.activityCount > 0 }
    }

    private static func streak(days: [DaySummary], today: Date, calendar: Calendar,
                               where predicate: (DaySummary) -> Bool) -> Int {
        var qualifying = Set<Date>()
        for day in days where predicate(day) {
            qualifying.insert(calendar.startOfDay(for: day.day))
        }
        var cursor = calendar.startOfDay(for: today)
        if !qualifying.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = yesterday
        }
        var count = 0
        while qualifying.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    // MARK: - Haftanın en güzel günü (deneyim §5.2)

    /// 1) Sınır içinde kalan ve ekransız etkinliği olan günlerden en çok ekransız dakikası olan;
    /// eşitlikte daha çok etkinlik, sonra daha yüksek ekransız pay, sonra daha yeni gün.
    /// 2) Yoksa en çok ekransız dakikası olan gün (> 0). 3) Yoksa ekransız gün işaretli en yeni gün.
    /// Hiçbiri yoksa nil (kart gösterilmez).
    static func bestDay(days: [DaySummary], dailyLimit: Int?) -> DaySummary? {
        let candidates = days.filter { $0.hasAnyRecord }
        guard !candidates.isEmpty else { return nil }

        func withinLimit(_ day: DaySummary) -> Bool {
            guard let limit = dailyLimit ?? day.dailyLimit else { return true }
            return day.screenMinutes <= limit
        }

        func isBetter(_ a: DaySummary, than b: DaySummary) -> Bool {
            if a.screenFreeMinutes != b.screenFreeMinutes { return a.screenFreeMinutes > b.screenFreeMinutes }
            if a.activityCount != b.activityCount { return a.activityCount > b.activityCount }
            if a.screenFreeShare != b.screenFreeShare { return a.screenFreeShare > b.screenFreeShare }
            return a.day > b.day
        }

        func pickBest(_ list: [DaySummary]) -> DaySummary? {
            var best: DaySummary?
            for day in list {
                if let current = best {
                    if isBetter(day, than: current) { best = day }
                } else {
                    best = day
                }
            }
            return best
        }

        let step1 = candidates.filter { withinLimit($0) && ($0.activityCount > 0 || $0.isMarkedScreenFree) }
        if let best = pickBest(step1) { return best }

        let step2 = candidates.filter { $0.screenFreeMinutes > 0 }
        if let best = pickBest(step2) { return best }

        let marked = candidates.filter { $0.isMarkedScreenFree }
        return marked.max { $0.day < $1.day }
    }

    // MARK: - Rozetler

    /// Bu yaş için anlamlı olan rozet mi (ör. süre hedefi "tahmini" olan yaşlarda süre hedefi rozeti gösterilmez)
    static func isApplicable(_ badge: CatalogBadge, ageMonths: Int?) -> Bool {
        if let maxAge = badge.yasMaxAy, let m = ageMonths, m > maxAge { return false }
        switch badge.kosul.tip {
        case "kategoriGunSayisi", "etkinlikSayisi", "etkinlikGunSayisi", "alanCesitliligi",
             "toplamKayit", "ardisikGun", "medyaPlaniOlusturuldu":
            return true
        case "sureHedefiGunSayisi":
            return dailyGoalMinutes(for: badge.kosul, ageMonths: ageMonths) != nil
        default:
            return false
        }
    }

    /// Yaşa uyan ve gösterilebilir rozetler (katalog sırası korunur)
    static func applicableBadges(ageMonths: Int?) -> [CatalogBadge] {
        ContentCatalog.badges(ageMonths: ageMonths).filter { isApplicable($0, ageMonths: ageMonths) }
    }

    /// ContentCatalog rozet koşullarına göre kazanılmış rozet id'leri (hesaplanır, saklanmaz).
    /// Haftalık koşullar herhangi bir takvim haftasında (Pzt-Paz) sağlandıysa rozet kazanılmış sayılır.
    static func earnedBadgeIds(childId: UUID, ageMonths: Int?, sessions: [ScreenSession],
                               activities: [ScreenFreeActivity], marks: [ScreenFreeDayMark],
                               hasMediaPlan: Bool, now: Date = Date()) -> Set<String> {
        let own = activities.filter { $0.childId == childId && $0.startTime <= now }
        let buckets = weekBuckets(own, now: now)
        var result = Set<String>()
        for badge in applicableBadges(ageMonths: ageMonths) {
            let target = max(1, badge.kosul.esik ?? 1)
            if isWeekly(badge.kosul) {
                for bucket in buckets where measure(badge.kosul, activities: bucket, allActivities: own,
                                                     ageMonths: ageMonths, hasMediaPlan: hasMediaPlan) >= target {
                    result.insert(badge.id)
                    break
                }
            } else if measure(badge.kosul, activities: own, allActivities: own,
                              ageMonths: ageMonths, hasMediaPlan: hasMediaPlan) >= target {
                result.insert(badge.id)
            }
        }
        return result
    }

    /// İçinde bulunulan haftada (ya da "tümü" koşullarında bugüne kadar) koşulun ilerlemesi.
    /// Örn. (3, 5) → "3 / 5". Uygulanamayan rozette nil.
    static func progress(for badge: CatalogBadge, childId: UUID, ageMonths: Int?,
                         activities: [ScreenFreeActivity], hasMediaPlan: Bool,
                         now: Date = Date()) -> (current: Int, target: Int)? {
        guard isApplicable(badge, ageMonths: ageMonths) else { return nil }
        let own = activities.filter { $0.childId == childId && $0.startTime <= now }
        let target = max(1, badge.kosul.esik ?? 1)
        let scope: [ScreenFreeActivity]
        if isWeekly(badge.kosul) {
            let week = weekBounds(containing: now)
            scope = own.filter { $0.startTime >= week.start && $0.startTime < week.end }
        } else {
            scope = own
        }
        let value = measure(badge.kosul, activities: scope, allActivities: own,
                            ageMonths: ageMonths, hasMediaPlan: hasMediaPlan)
        return (min(value, target), target)
    }

    /// Yalnız içinde bulunulan haftada koşulu sağlanan haftalık rozetler ("Bu hafta kazanılanlar")
    static func badgeIdsEarnedThisWeek(childId: UUID, ageMonths: Int?, activities: [ScreenFreeActivity],
                                       now: Date = Date()) -> Set<String> {
        let own = activities.filter { $0.childId == childId && $0.startTime <= now }
        let week = weekBounds(containing: now)
        let scope = own.filter { $0.startTime >= week.start && $0.startTime < week.end }
        var result = Set<String>()
        for badge in applicableBadges(ageMonths: ageMonths) where isWeekly(badge.kosul) {
            let target = max(1, badge.kosul.esik ?? 1)
            if measure(badge.kosul, activities: scope, allActivities: own,
                       ageMonths: ageMonths, hasMediaPlan: false) >= target {
                result.insert(badge.id)
            }
        }
        return result
    }

    private static func isWeekly(_ condition: CatalogBadgeCondition) -> Bool {
        switch condition.tip {
        case "toplamKayit", "ardisikGun", "medyaPlaniOlusturuldu":
            return false
        default:
            return condition.donem == "hafta"
        }
    }

    /// Etkinlikleri takvim haftalarına böler (yalnız etkinlik olan haftalar, en fazla maxWeeksBack hafta geriye)
    private static func weekBuckets(_ activities: [ScreenFreeActivity], now: Date) -> [[ScreenFreeActivity]] {
        let currentWeek = weekBounds(containing: now)
        let oldestAllowed = currentWeek.start.addingTimeInterval(-Double(maxWeeksBack) * 7 * 86_400)
        var groups: [Date: [ScreenFreeActivity]] = [:]
        for activity in activities where activity.startTime >= oldestAllowed {
            let start = weekBounds(containing: activity.startTime).start
            groups[start, default: []].append(activity)
        }
        return groups.keys.sorted().compactMap { groups[$0] }
    }

    /// Koşulun ölçtüğü değer (eşikle karşılaştırılır)
    private static func measure(_ condition: CatalogBadgeCondition, activities: [ScreenFreeActivity],
                                allActivities: [ScreenFreeActivity], ageMonths: Int?, hasMediaPlan: Bool) -> Int {
        let calendar = Calendar.current
        let ids = Set(condition.etkinlikIdleri ?? [])
        switch condition.tip {
        case "kategoriGunSayisi":
            guard let categoryId = condition.kategoriId else { return 0 }
            let days = Set(activities.filter { $0.categoryRaw == categoryId }.map { calendar.startOfDay(for: $0.startTime) })
            return days.count
        case "etkinlikSayisi":
            return activities.filter { ids.contains($0.activityKey) }.count
        case "etkinlikGunSayisi":
            let days = Set(activities.filter { ids.contains($0.activityKey) }.map { calendar.startOfDay(for: $0.startTime) })
            return days.count
        case "sureHedefiGunSayisi":
            guard let goal = dailyGoalMinutes(for: condition, ageMonths: ageMonths), goal > 0 else { return 0 }
            var perDay: [Date: Int] = [:]
            for activity in activities where !activity.durationUnknown {
                let matches: Bool
                if !ids.isEmpty {
                    matches = ids.contains(activity.activityKey)
                } else if let categoryId = condition.kategoriId {
                    matches = activity.categoryRaw == categoryId
                } else {
                    matches = false
                }
                if matches {
                    perDay[calendar.startOfDay(for: activity.startTime), default: 0] += activity.durationMinutes
                }
            }
            return perDay.values.filter { $0 >= goal }.count
        case "alanCesitliligi":
            var areas = Set<String>()
            for activity in activities {
                for area in ContentCatalog.areas(activityKey: activity.activityKey, category: activity.category) {
                    areas.insert(area.rawValue)
                }
            }
            return areas.count
        case "toplamKayit":
            return allActivities.count
        case "ardisikGun":
            return longestDayRun(allActivities, calendar: calendar)
        case "medyaPlaniOlusturuldu":
            return hasMediaPlan ? 1 : 0
        default:
            return 0
        }
    }

    /// Süre hedefi rozetleri için günlük hedef dakika. "Tahmini" (orta-yüksek yoğunluk) ve haftalık
    /// ortalama hedefler rozet tetiklemez → nil.
    static func dailyGoalMinutes(for condition: CatalogBadgeCondition, ageMonths: Int?) -> Int? {
        let ids = Set(condition.etkinlikIdleri ?? [])
        var goals: [CatalogGoal] = []
        if !ids.isEmpty {
            for category in ScreenFreeCategory.allCases {
                for goal in ContentCatalog.goals(for: category, ageMonths: ageMonths) {
                    let related = Set(goal.ilgiliEtkinlikIdleri ?? [])
                    if !related.isDisjoint(with: ids) { goals.append(goal) }
                }
            }
        } else if let categoryId = condition.kategoriId, let category = ScreenFreeCategory(rawValue: categoryId) {
            goals = ContentCatalog.goals(for: category, ageMonths: ageMonths).filter { ($0.ilgiliEtkinlikIdleri ?? []).isEmpty }
        }
        for goal in goals {
            if goal.isEstimatedIntensity { continue }
            if goal.hedefTipi == "haftalik_ortalama" { continue }
            if let minutes = goal.hedefDakikaGunluk, minutes > 0 { return minutes }
        }
        return nil
    }

    private static func longestDayRun(_ activities: [ScreenFreeActivity], calendar: Calendar) -> Int {
        let days = Set(activities.map { calendar.startOfDay(for: $0.startTime) }).sorted()
        var best = 0
        var run = 0
        var previous: Date?
        for day in days {
            if let previous, let expected = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(expected, inSameDayAs: day) {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
            previous = day
        }
        return best
    }

    // MARK: - Görüldü bilgisi (UserDefaults "motivation.seenBadges")

    private static func seenEntries(_ defaults: UserDefaults) -> Set<String> {
        Set(defaults.stringArray(forKey: seenKey) ?? [])
    }

    /// Daha önce kutlanmamış (görülmemiş) rozetler
    static func newlyEarned(_ earned: Set<String>, childId: UUID) -> Set<String> {
        newlyEarned(earned, childId: childId, defaults: .standard)
    }

    static func newlyEarned(_ earned: Set<String>, childId: UUID, defaults: UserDefaults) -> Set<String> {
        let seen = seenEntries(defaults)
        let prefix = childId.uuidString + "|"
        return Set(earned.filter { !seen.contains(prefix + $0) })
    }

    static func markSeen(_ ids: Set<String>, childId: UUID) {
        markSeen(ids, childId: childId, defaults: .standard)
    }

    static func markSeen(_ ids: Set<String>, childId: UUID, defaults: UserDefaults) {
        guard !ids.isEmpty else { return }
        var seen = seenEntries(defaults)
        for id in ids { seen.insert(childId.uuidString + "|" + id) }
        defaults.set(Array(seen).sorted(), forKey: seenKey)
    }

    /// Kutlama sayfası günde en fazla bir kez gösterilir (aynı anahtarda "day|yyyyMMdd" girdisiyle).
    static func canCelebrateToday(now: Date = Date(), defaults: UserDefaults = .standard) -> Bool {
        !seenEntries(defaults).contains(dayEntry(now))
    }

    static func noteCelebrated(now: Date = Date(), defaults: UserDefaults = .standard) {
        var seen = seenEntries(defaults).filter { !$0.hasPrefix("day|") }
        seen.insert(dayEntry(now))
        defaults.set(Array(seen).sorted(), forKey: seenKey)
    }

    private static func dayEntry(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "day|" + String(format: "%04d%02d%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// Bir rozetin katalog kaydı
    static func badge(id: String) -> CatalogBadge? {
        ContentCatalog.shared.badges.first { $0.id == id }
    }
}
