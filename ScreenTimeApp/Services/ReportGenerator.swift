import Foundation
import SwiftData
import SwiftUI

@MainActor
class ReportGenerator {
    private let modelContext: ModelContext
    private let analysisEngine: AcademicAnalysisEngine

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.analysisEngine = AcademicAnalysisEngine(modelContext: modelContext)
    }

    /// Rapor dönemi takvim günleriyle hesaplanır: "Günlük" = bugün (00:00'dan şimdiye),
    /// "Haftalık" = bugün dahil son 7 gün.
    nonisolated static func period(for type: AnalysisReport.ReportType, now: Date = Date()) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)
        let start = cal.date(byAdding: .day, value: -(type.days - 1), to: todayStart) ?? todayStart
        return (start, now)
    }

    /// Hemen önceki eşit uzunluktaki dönem (tam takvim günleri): [start - gün sayısı, start)
    nonisolated static func previousPeriod(for type: AnalysisReport.ReportType, now: Date = Date()) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let current = period(for: type, now: now)
        let start = cal.date(byAdding: .day, value: -type.days, to: current.start) ?? current.start
        return (start, current.start)
    }

    /// Önceki dönem karşılaştırması için gereken en az kayıtlı gün
    nonisolated static func minimumPreviousRecordedDays(for type: AnalysisReport.ReportType) -> Int {
        min(3, type.days)
    }

    /// Dönemde en az bir kayıt (ekran, ekransız etkinlik ya da ekransız gün işareti) var mı?
    /// Yoksa rapor oluşturulmaz; boş durum gösterilir.
    func hasAnyRecord(childId: UUID, type: AnalysisReport.ReportType) -> Bool {
        let (start, end) = Self.period(for: type)
        if !fetchSessions(childId: childId, start: start, end: end).isEmpty { return true }
        if !fetchActivities(childId: childId, start: start, end: end).isEmpty { return true }
        return !fetchMarks(childId: childId, start: start, end: end).isEmpty
    }

    // MARK: - Rapor üretimi
    /// Raporu yalnızca üretir; context'e EKLEMEZ (önizleme). Kaydetmek çağıranın işidir.
    func generateReport(for child: ChildProfile, type: AnalysisReport.ReportType) async -> AnalysisReport {
        let (startDate, endDate) = Self.period(for: type)
        let ageMonths = child.ageInMonths
        let allSessions = fetchSessions(childId: child.id, start: startDate, end: endDate)
        // 24 ay altında görüntülü görüşme ekran süresine sayılmaz (AAP 2016 muafiyeti)
        let sessions = allSessions.filter { $0.countsTowardScreenTime(childAgeMonths: ageMonths) }
        let activities = fetchActivities(childId: child.id, start: startDate, end: endDate)
        let marks = fetchMarks(childId: child.id, start: startDate, end: endDate)

        let report = AnalysisReport(
            childId: child.id,
            periodStart: startDate,
            periodEnd: endDate,
            reportType: type
        )

        // Süreler döneme düşen kısımla hesaplanır (gece yarısını geçen kayıtlar bölünür)
        var total = 0
        var coViewedMinutes = 0
        for session in sessions {
            let minutes = session.minutes(from: startDate, to: endDate)
            total += minutes
            if session.coViewing { coViewedMinutes += minutes }

            report.contentBreakdown[session.contentCategory.shortName, default: 0] += minutes
            report.deviceBreakdown[session.deviceType.displayName, default: 0] += minutes
            report.contextBreakdown[session.context.displayName, default: 0] += 1
            report.riskDistribution[session.riskLevel.rawValue, default: 0] += 1
        }
        report.totalScreenTimeMinutes = total

        // Günlük ortalama: yalnız KAYITLI günlere bölünür (kayıtsız günler 0 dk sayılmaz)
        let recorded = DaySummaryService.recordedDays(childId: child.id, from: startDate, to: endDate,
                                                      sessions: allSessions, activities: activities, marks: marks)
        let average = DaySummaryService.averagePerRecordedDay(total: total, recordedDayCount: recorded.count)
        report.averageDailyMinutes = Double(average)

        // Birlikte izleme oranı süreye göre; ortalama izleme süresi dönem içi dakikayla
        report.coViewingRate = total > 0 ? Double(coViewedMinutes) / Double(total) : 0
        report.averageSessionDuration = sessions.isEmpty ? 0 : Double(total) / Double(sessions.count)

        // Kayıt bazlı bulgular
        var allInsights: [AcademicInsight] = []
        var allWarnings: [Warning] = []
        var allRecommendations: [Recommendation] = []

        for session in sessions {
            let analysis = await analysisEngine.analyzeSession(session, child: child)
            allInsights.append(contentsOf: analysis.insights)
            allWarnings.append(contentsOf: analysis.warnings)
            allRecommendations.append(contentsOf: analysis.recommendations)
        }

        // Dönem bazlı uyarı: günlük sınır
        allWarnings.insert(contentsOf: dailyLimitWarnings(child: child, sessions: sessions, start: startDate, end: endDate), at: 0)

        // Ekransız etkinlikler ve gelişim alanı dengesi
        let extras = buildExtras(child: child, type: type, start: startDate, end: endDate,
                                 allSessions: allSessions, countedSessions: sessions,
                                 activities: activities, marks: marks,
                                 recordedDayCount: recorded.count, average: average)
        report.extras = extras
        allRecommendations.append(contentsOf: screenFreeRecommendations(extras: extras, screenMinutes: total, type: type))

        report.academicInsights = deduplicate(allInsights, key: \.title)
        report.warnings = deduplicateWarnings(allWarnings)
        report.recommendations = deduplicate(allRecommendations, key: \.title)

        report.sleepCorrelation = bedtimeSummary(child: child, sessions: sessions, start: startDate, end: endDate)

        return report
    }

    // MARK: - Ek veriler (ReportExtras)
    private func buildExtras(child: ChildProfile, type: AnalysisReport.ReportType, start: Date, end: Date,
                             allSessions: [ScreenSession], countedSessions: [ScreenSession],
                             activities: [ScreenFreeActivity], marks: [ScreenFreeDayMark],
                             recordedDayCount: Int, average: Int) -> ReportExtras {
        var extras = ReportExtras()
        extras.periodDayCount = type.days
        extras.recordedDayCount = recordedDayCount
        extras.averageScreenMinutesPerRecordedDay = average

        // Ekransız etkinlik dakikası ve sayısı
        var freeMinutes = 0
        var freeCount = 0
        for activity in activities where activity.overlaps(from: start, to: end) {
            freeCount += 1
            if !activity.durationUnknown {
                freeMinutes += activity.minutes(from: start, to: end)
            }
        }
        extras.screenFreeMinutes = freeMinutes
        extras.screenFreeActivityCount = freeCount

        // Ekransız gün sayısı (günlük özetlerle aynı kural)
        let summaries = DaySummaryService.summaries(lastDays: type.days, endingAt: end, childId: child.id,
                                                    sessions: allSessions, activities: activities, marks: marks,
                                                    dailyLimit: nil, ageMonths: child.ageInMonths)
        extras.screenFreeDayCount = summaries.filter { $0.isScreenFreeDay }.count

        // Kategori ve gelişim alanı dağılımı
        var byCategory: [String: Int] = [:]
        for (category, minutes) in DaySummaryService.screenFreeMinutesByCategory(activities, childId: child.id, from: start, to: end) {
            byCategory[category.rawValue] = minutes
        }
        extras.screenFreeByCategory = byCategory

        let balance = DaySummaryService.developmentBalance(activities, childId: child.id, from: start, to: end)
        var balanceRaw: [String: Int] = [:]
        for (area, minutes) in balance {
            balanceRaw[area.rawValue] = minutes
        }
        extras.developmentBalance = balanceRaw
        extras.balanceSuggestion = DaySummaryService.balanceSuggestion(balance, day: end)

        // Nerede / neden / yemek / yatış
        var place: [String: Int] = [:]
        var reasons: [String: Int] = [:]
        var meal = 0
        var nearBed = 0
        for session in countedSessions {
            if let p = session.place {
                place[p.rawValue, default: 0] += session.minutes(from: start, to: end)
            }
            if let r = session.reason {
                reasons[r.rawValue, default: 0] += 1
            }
            if session.duringMeal == true { meal += 1 }
            if session.nearBedtime == true { nearBed += 1 }
        }
        extras.placeMinutes = place
        extras.reasonCounts = reasons
        extras.mealSessionCount = meal
        extras.nearBedtimeSessionCount = nearBed

        // Önceki dönem (günlük raporda yapılmaz: bugün henüz bitmedi)
        if type != .daily {
            let previous = Self.previousPeriod(for: type, now: end)
            let prevAll = fetchSessions(childId: child.id, start: previous.start, end: previous.end)
            let prevActivities = fetchActivities(childId: child.id, start: previous.start, end: previous.end)
            let prevMarks = fetchMarks(childId: child.id, start: previous.start, end: previous.end)
            let prevRecorded = DaySummaryService.recordedDays(childId: child.id, from: previous.start, to: previous.end,
                                                              sessions: prevAll, activities: prevActivities, marks: prevMarks)
            if prevRecorded.count >= Self.minimumPreviousRecordedDays(for: type) {
                let ageMonths = child.ageInMonths
                var prevScreen = 0
                for session in prevAll where session.countsTowardScreenTime(childAgeMonths: ageMonths) {
                    prevScreen += session.minutes(from: previous.start, to: previous.end)
                }
                var prevFree = 0
                for activity in prevActivities where !activity.durationUnknown {
                    prevFree += activity.minutes(from: previous.start, to: previous.end)
                }
                extras.previousScreenMinutes = prevScreen
                extras.previousScreenFreeMinutes = prevFree
            }
        }
        return extras
    }

    /// Ekransız etkinliklere dayalı nazik öneriler
    private func screenFreeRecommendations(extras: ReportExtras, screenMinutes: Int,
                                           type: AnalysisReport.ReportType) -> [Recommendation] {
        var result: [Recommendation] = []
        if !extras.balanceSuggestion.isEmpty && type.days >= 3 {
            result.append(Recommendation(
                title: "Gelişim Alanı Dengesi",
                description: extras.balanceSuggestion,
                priority: .low,
                category: "Ekransız Etkinlik",
                actionItems: [],
                evidenceBased: false,
                citation: nil
            ))
        }
        if extras.screenFreeActivityCount == 0 && screenMinutes > 0 {
            result.append(Recommendation(
                title: "Ekransız Anları da Kaydedin",
                description: "Bu dönemde ekransız etkinlik kaydı yok. Park, kitap, oyun, mutfakta yardım gibi küçük anlar da sayılır; kaydettikçe raporda gelişim alanı dengesi görünür.",
                priority: .low,
                category: "Ekransız Etkinlik",
                actionItems: ["Bugün yapılan bir ekransız etkinliği ekleyin"],
                evidenceBased: false,
                citation: nil
            ))
        }
        return result
    }

    // MARK: - Günlük sınır
    private func dailyLimitWarnings(child: ChildProfile, sessions: [ScreenSession], start: Date, end: Date) -> [Warning] {
        guard !sessions.isEmpty else { return [] }
        let cal = Calendar.current
        let limit = child.effectiveDailyLimit
        var exceededDays = 0
        var worst = 0
        var day = cal.startOfDay(for: start)
        while day < end {
            let next = cal.date(byAdding: .day, value: 1, to: day) ?? end
            let minutes = sessions.reduce(0) { $0 + $1.minutes(from: day, to: min(next, end)) }
            if limit == 0 ? minutes > 0 : minutes > limit {
                exceededDays += 1
                worst = max(worst, minutes)
            }
            day = next
        }
        guard exceededDays > 0 else { return [] }

        if child.age < 2 {
            return [Warning(
                title: "2 Yaş Altında Ekran",
                message: "\(exceededDays) gün ekran kaydı var. 2 yaş altında görüntülü görüşme dışında ekran önerilmez.",
                severity: .warning,
                relatedSessions: sessions.map(\.id),
                academicBasis: "AAP (2016) Media and Young Minds; DSÖ (2019) 5 yaş altı kılavuzu",
                suggestedAction: "Ekran yerine birlikte kitap bakma, şarkı ve oyunla zaman geçirin; görüntülü görüşmeyi birlikte yapın."
            )]
        }

        let source = child.guidelineMaxMinutes != nil && child.dailyLimitMinutes > limit
            ? "önerilen üst sınır (\(limit) dk)"
            : "belirlediğiniz günlük limit (\(limit) dk)"
        return [Warning(
            title: "Günlük Sınır Aşıldı",
            message: "\(exceededDays) gün \(source) aşıldı. En yüksek gün: \(worst) dk.",
            severity: exceededDays >= 3 ? .critical : .warning,
            relatedSessions: sessions.map(\.id),
            academicBasis: "AAP (2016) Media and Young Minds; DSÖ (2019) 5 yaş altı kılavuzu",
            suggestedAction: "Günün ekran zamanını önceden planlayın (ör. tek bölüm) ve bitişten önce haber verin."
        )]
    }

    // MARK: - Yatış saati özeti
    /// Uyku ölçülmez; yalnızca kayıtlardan yatış saatine yakın ekran süresi hesaplanır.
    private func bedtimeSummary(child: ChildProfile, sessions: [ScreenSession], start: Date, end: Date) -> SleepCorrelationData? {
        guard !sessions.isEmpty else { return nil }
        let cal = Calendar.current
        let bedMinute = child.bedtimeMinuteOfDay
        let wakeComps = cal.dateComponents([.hour, .minute], from: child.wakeTime)
        let wakeMinute = (wakeComps.hour ?? 7) * 60 + (wakeComps.minute ?? 0)

        var beforeBed = 0
        var afterBed = 0
        // Bir gün önceden başla: önceki gecenin yatış sonrası da sayılsın
        var day = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: start)) ?? start
        while day < end {
            let bed = day.addingTimeInterval(TimeInterval(bedMinute * 60))
            let nextDay = cal.date(byAdding: .day, value: 1, to: day) ?? day
            var wake = nextDay.addingTimeInterval(TimeInterval(wakeMinute * 60))
            if wake <= bed { wake = bed.addingTimeInterval(8 * 3600) }
            let windowStart = max(bed.addingTimeInterval(-3600), start)
            for session in sessions {
                beforeBed += session.minutes(from: windowStart, to: min(bed, end))
                afterBed += session.minutes(from: max(bed, start), to: min(wake, end))
            }
            day = nextDay
        }

        var sleepPlan = wakeMinute - bedMinute
        if sleepPlan <= 0 { sleepPlan += 1440 }

        let status: String
        var notes: String
        if afterBed > 0 {
            status = "Yatıştan sonra ekran var"
            notes = "Yatış saatinden sonra toplam \(afterBed) dk ekran kaydı var."
        } else if beforeBed > 0 {
            status = "Yatmadan önceki saatte ekran var"
            notes = "Yatış saatinden önceki son 1 saatte toplam \(beforeBed) dk ekran kaydı var."
        } else {
            status = "Yatmadan önceki saat ekransız"
            notes = "Bu dönemde yatış saatinden önceki son 1 saatte ekran kaydı yok."
        }
        notes += " Okul öncesi çocuklar akşam ışığına duyarlıdır; ekranı yatmadan en az 1 saat önce bitirmek önerilir (Hartstein ve ark., 2022). Bu bölüm uykuyu ölçmez, yalnızca kayıtlarınıza dayanır."

        return SleepCorrelationData(
            averageBedtime: child.bedtime,
            averageWakeTime: child.wakeTime,
            averageSleepDurationMinutes: sleepPlan,
            screenTimeBeforeBedMinutes: beforeBed + afterBed,
            correlation: status,
            notes: notes
        )
    }

    // MARK: - Paylaşım metni (düz yazı)
    func formatDetailedReport(_ report: AnalysisReport, child: ChildProfile?, hideName: Bool = false) -> String {
        Self.plainText(report, child: child, hideName: hideName)
    }

    /// Rapordaki çocuğun gösterilecek adı ("Çocuk, 4 yaş" ad gizliyse)
    nonisolated static func displayName(child: ChildProfile?, hideName: Bool) -> String {
        guard let child else { return "Çocuk" }
        if hideName { return "Çocuk, " + child.ageText }
        return child.name
    }

    /// Düz metin rapor (paylaşım). context gerektirmez.
    nonisolated static func plainText(_ report: AnalysisReport, child: ChildProfile?, hideName: Bool = false) -> String {
        let extras = report.extras
        let hasExtras = report.extrasJSON != nil
        var lines: [String] = []
        lines.append(displayName(child: child, hideName: hideName) + " - " + report.reportType.displayTitle + " Ekran Raporu")
        lines.append("Dönem: " + formatDate(report.periodStart) + " - " + formatDate(report.periodEnd))
        lines.append("")
        lines.append("GENEL ÖZET")
        lines.append("Toplam ekran süresi: " + DaySummaryService.formatDuration(report.totalScreenTimeMinutes))
        lines.append("Günlük ortalama: " + DaySummaryService.formatDuration(Int(report.averageDailyMinutes.rounded())))
        if hasExtras && extras.periodDayCount > 1 {
            lines.append("Kayıtlı gün: " + String(extras.recordedDayCount) + " / " + String(extras.periodDayCount) + " (ortalama yalnız kayıtlı günlere göre)")
        }
        lines.append("İzleme sayısı: " + String(report.sessionCount))
        lines.append("Ortalama izleme süresi: " + String(Int(report.averageSessionDuration.rounded())) + " dk")
        lines.append("Birlikte izlenen süre oranı: %" + String(Int((report.coViewingRate * 100).rounded())))

        if hasExtras {
            lines.append("")
            lines.append("EKRANSIZ ETKİNLİKLER")
            lines.append("Toplam: " + DaySummaryService.formatDuration(extras.screenFreeMinutes) + " (" + String(extras.screenFreeActivityCount) + " etkinlik)")
            lines.append("Ekransız gün: " + String(extras.screenFreeDayCount))
            let categories = extras.screenFreeByCategory.sorted { $0.value > $1.value }
            for (raw, minutes) in categories where minutes > 0 {
                let title = ScreenFreeCategory(rawValue: raw)?.title ?? raw
                lines.append("- " + title + ": " + DaySummaryService.formatDuration(minutes))
            }

            if extras.developmentBalance.values.contains(where: { $0 > 0 }) {
                lines.append("")
                lines.append("GELİŞİM ALANLARI (ekransız etkinliklerden)")
                for area in DevelopmentArea.allCases {
                    let minutes = extras.developmentBalance[area.rawValue] ?? 0
                    lines.append("- " + area.title + ": " + DaySummaryService.formatDuration(minutes))
                }
                if !extras.balanceSuggestion.isEmpty {
                    lines.append("Öneri: " + extras.balanceSuggestion)
                }
            }

            if let prevScreen = extras.previousScreenMinutes {
                lines.append("")
                lines.append("ÖNCEKİ DÖNEME GÖRE (toplam)")
                lines.append("Ekran: " + DaySummaryService.formatDuration(report.totalScreenTimeMinutes) + " (önceki: " + DaySummaryService.formatDuration(prevScreen) + ")")
                if let prevFree = extras.previousScreenFreeMinutes {
                    lines.append("Ekransız etkinlik: " + DaySummaryService.formatDuration(extras.screenFreeMinutes) + " (önceki: " + DaySummaryService.formatDuration(prevFree) + ")")
                }
            }
        }

        if !report.contentBreakdown.isEmpty {
            lines.append("")
            lines.append("İÇERİK DAĞILIMI")
            for (category, minutes) in report.contentBreakdown.sorted(by: { $0.value > $1.value }) {
                let pct = report.totalScreenTimeMinutes > 0 ? Int((Double(minutes) / Double(report.totalScreenTimeMinutes) * 100).rounded()) : 0
                lines.append("- " + category + ": " + String(minutes) + " dk (%" + String(pct) + ")")
            }
        }

        if !report.deviceBreakdown.isEmpty {
            lines.append("")
            lines.append("CİHAZ DAĞILIMI")
            for (device, minutes) in report.deviceBreakdown.sorted(by: { $0.value > $1.value }) {
                lines.append("- " + device + ": " + String(minutes) + " dk")
            }
        }

        if hasExtras && (!extras.placeMinutes.isEmpty || !extras.reasonCounts.isEmpty) {
            lines.append("")
            lines.append("NEREDE VE NEDEN")
            for (raw, minutes) in extras.placeMinutes.sorted(by: { $0.value > $1.value }) {
                lines.append("- " + (ScreenPlace(rawValue: raw)?.title ?? raw) + ": " + String(minutes) + " dk")
            }
            for (raw, count) in extras.reasonCounts.sorted(by: { $0.value > $1.value }) {
                lines.append("- " + (ScreenReason(rawValue: raw)?.title ?? raw) + ": " + String(count) + " kayıt")
            }
            if extras.mealSessionCount > 0 {
                lines.append("- Yemek sırasında: " + String(extras.mealSessionCount) + " kayıt")
            }
            if extras.nearBedtimeSessionCount > 0 {
                lines.append("- Yatmadan önce: " + String(extras.nearBedtimeSessionCount) + " kayıt")
            }
        }

        if let sleep = report.sleepCorrelation {
            lines.append("")
            lines.append("YATIŞ SAATİ")
            lines.append("Planlanan yatış: " + formatTime(sleep.averageBedtime) + ", uyanış: " + formatTime(sleep.averageWakeTime))
            lines.append("Durum: " + sleep.correlation)
            lines.append(sleep.notes)
        }

        if !report.warnings.isEmpty {
            lines.append("")
            lines.append("UYARILAR")
            for warning in report.warnings.prefix(5) {
                lines.append("- " + warning.title + ": " + warning.message)
                lines.append("  Öneri: " + warning.suggestedAction)
                lines.append("  Kaynak: " + warning.academicBasis)
            }
        }

        if !report.recommendations.isEmpty {
            lines.append("")
            lines.append("ÖNERİLER")
            for rec in report.recommendations.prefix(5) {
                lines.append("- " + rec.title + ": " + rec.description)
                for action in rec.actionItems {
                    lines.append("  • " + action)
                }
            }
        }

        if !report.academicInsights.isEmpty {
            lines.append("")
            lines.append("BİLİMSEL BULGULAR")
            for insight in report.academicInsights.prefix(5) {
                lines.append("- " + insight.title + ": " + insight.description)
                lines.append("  Kaynak: " + insight.citation)
            }
        }

        lines.append("")
        lines.append("Bu rapor ebeveynin girdiği kayıtlara dayanır; tıbbi değerlendirme yerine geçmez.")
        return lines.joined(separator: "\n")
    }

    // MARK: - Yardımcılar
    private func fetchSessions(childId: UUID, start: Date, end: Date) -> [ScreenSession] {
        let descriptor = FetchDescriptor<ScreenSession>(
            predicate: #Predicate { session in
                session.childId == childId &&
                session.startTime < end &&
                session.endTime > start
            },
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// endTime hesaplanan bir özellik olduğu için yüklemde kullanılamaz: başlangıç bir gün geriden
    /// alınır, kesişme bellekte süzülür.
    private func fetchActivities(childId: UUID, start: Date, end: Date) -> [ScreenFreeActivity] {
        let lowerBound = start.addingTimeInterval(-86_400)
        let descriptor = FetchDescriptor<ScreenFreeActivity>(
            predicate: #Predicate<ScreenFreeActivity> { activity in
                activity.childId == childId &&
                activity.startTime < end &&
                activity.startTime >= lowerBound
            },
            sortBy: [SortDescriptor(\.startTime)]
        )
        let list = (try? modelContext.fetch(descriptor)) ?? []
        return list.filter { $0.overlaps(from: start, to: end) }
    }

    private func fetchMarks(childId: UUID, start: Date, end: Date) -> [ScreenFreeDayMark] {
        let dayStart = Calendar.current.startOfDay(for: start)
        let descriptor = FetchDescriptor<ScreenFreeDayMark>(
            predicate: #Predicate<ScreenFreeDayMark> { mark in
                mark.childId == childId &&
                mark.day >= dayStart &&
                mark.day < end
            }
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    private func deduplicate<T>(_ items: [T], key: KeyPath<T, String>) -> [T] {
        var seen = Set<String>()
        return items.filter { seen.insert($0[keyPath: key]).inserted }
    }

    /// Aynı başlıklı uyarılar birleştirilir ve kaç kez görüldüğü eklenir.
    private func deduplicateWarnings(_ warnings: [Warning]) -> [Warning] {
        var order: [String] = []
        var grouped: [String: [Warning]] = [:]
        for warning in warnings {
            if grouped[warning.title] == nil { order.append(warning.title) }
            grouped[warning.title, default: []].append(warning)
        }
        let merged: [Warning] = order.compactMap { title in
            guard let group = grouped[title], let first = group.first else { return nil }
            if group.count == 1 { return first }
            let worst = group.map(\.severity).max { severityRank($0) < severityRank($1) } ?? first.severity
            return Warning(
                title: first.title,
                message: first.message + " (Bu dönemde \(group.count) kayıtta görüldü.)",
                severity: worst,
                relatedSessions: group.flatMap(\.relatedSessions),
                academicBasis: first.academicBasis,
                suggestedAction: first.suggestedAction
            )
        }
        return merged.sorted { severityRank($0.severity) > severityRank($1.severity) }
    }

    private func severityRank(_ severity: Warning.Severity) -> Int {
        switch severity {
        case .info: return 0
        case .warning: return 1
        case .critical: return 2
        }
    }

    nonisolated private static func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: date)
    }

    nonisolated private static func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: date)
    }
}
