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
    static func period(for type: AnalysisReport.ReportType, now: Date = Date()) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)
        let start = cal.date(byAdding: .day, value: -(type.days - 1), to: todayStart) ?? todayStart
        return (start, now)
    }

    // MARK: - Rapor üretimi
    func generateReport(for child: ChildProfile, type: AnalysisReport.ReportType) async -> AnalysisReport {
        let (startDate, endDate) = Self.period(for: type)
        let sessions = fetchSessions(childId: child.id, start: startDate, end: endDate)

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

        // Günlük ortalama: profil açılmadan önceki günler hesaba katılmaz
        let cal = Calendar.current
        let firstDay = max(startDate, cal.startOfDay(for: child.createdAt))
        let elapsedDays = (cal.dateComponents([.day], from: cal.startOfDay(for: firstDay), to: cal.startOfDay(for: endDate)).day ?? 0) + 1
        let dayCount = min(type.days, max(1, elapsedDays))
        report.averageDailyMinutes = Double(total) / Double(dayCount)

        // Birlikte izleme oranı süreye göre
        report.coViewingRate = total > 0 ? Double(coViewedMinutes) / Double(total) : 0
        report.averageSessionDuration = sessions.isEmpty ? 0 : Double(sessions.reduce(0) { $0 + $1.durationMinutes }) / Double(sessions.count)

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

        report.academicInsights = deduplicate(allInsights, key: \.title)
        report.warnings = deduplicateWarnings(allWarnings)
        report.recommendations = deduplicate(allRecommendations, key: \.title)

        report.sleepCorrelation = bedtimeSummary(child: child, sessions: sessions, start: startDate, end: endDate)

        return report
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
    func formatDetailedReport(_ report: AnalysisReport, child: ChildProfile) -> String {
        var lines: [String] = []
        lines.append("\(child.name) - \(report.reportType.displayTitle) Ekran Raporu")
        lines.append("Dönem: \(formatDate(report.periodStart)) - \(formatDate(report.periodEnd))")
        lines.append("")
        lines.append("GENEL ÖZET")
        lines.append("Toplam ekran süresi: \(report.totalScreenTimeMinutes) dk")
        lines.append("Günlük ortalama: \(Int(report.averageDailyMinutes.rounded())) dk")
        lines.append("İzleme sayısı: \(report.sessionCount)")
        lines.append("Ortalama izleme süresi: \(Int(report.averageSessionDuration.rounded())) dk")
        lines.append("Birlikte izlenen süre oranı: %\(Int((report.coViewingRate * 100).rounded()))")

        if !report.contentBreakdown.isEmpty {
            lines.append("")
            lines.append("İÇERİK DAĞILIMI")
            for (category, minutes) in report.contentBreakdown.sorted(by: { $0.value > $1.value }) {
                let pct = report.totalScreenTimeMinutes > 0 ? Int((Double(minutes) / Double(report.totalScreenTimeMinutes) * 100).rounded()) : 0
                lines.append("- \(category): \(minutes) dk (%\(pct))")
            }
        }

        if !report.deviceBreakdown.isEmpty {
            lines.append("")
            lines.append("CİHAZ DAĞILIMI")
            for (device, minutes) in report.deviceBreakdown.sorted(by: { $0.value > $1.value }) {
                lines.append("- \(device): \(minutes) dk")
            }
        }

        if !report.riskDistribution.isEmpty {
            lines.append("")
            lines.append("RİSK DAĞILIMI")
            for (risk, count) in report.riskDistribution.sorted(by: { $0.value > $1.value }) {
                lines.append("- \(risk): \(count) izleme")
            }
        }

        if let sleep = report.sleepCorrelation {
            lines.append("")
            lines.append("YATIŞ SAATİ")
            lines.append("Planlanan yatış: \(formatTime(sleep.averageBedtime)), uyanış: \(formatTime(sleep.averageWakeTime))")
            lines.append("Durum: \(sleep.correlation)")
            lines.append(sleep.notes)
        }

        if !report.warnings.isEmpty {
            lines.append("")
            lines.append("UYARILAR")
            for warning in report.warnings.prefix(5) {
                lines.append("- \(warning.title): \(warning.message)")
                lines.append("  Öneri: \(warning.suggestedAction)")
                lines.append("  Kaynak: \(warning.academicBasis)")
            }
        }

        if !report.recommendations.isEmpty {
            lines.append("")
            lines.append("ÖNERİLER")
            for rec in report.recommendations.prefix(5) {
                lines.append("- \(rec.title): \(rec.description)")
                for action in rec.actionItems {
                    lines.append("  • \(action)")
                }
            }
        }

        if !report.academicInsights.isEmpty {
            lines.append("")
            lines.append("BİLİMSEL BULGULAR")
            for insight in report.academicInsights.prefix(5) {
                lines.append("- \(insight.title): \(insight.description)")
                lines.append("  Kaynak: \(insight.citation)")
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

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: date)
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: date)
    }
}
