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
    
    // MARK: - Generate Reports
    func generateReport(for child: ChildProfile, type: AnalysisReport.ReportType) async -> AnalysisReport {
        let calendar = Calendar.current
        let endDate = Date()
        let startDate = calendar.date(byAdding: .day, value: -type.days, to: endDate)!
        
        let childIdValue = child.id
        let descriptor = FetchDescriptor<ScreenSession>(
            predicate: #Predicate { session in
                session.childId == childIdValue &&
                session.startTime >= startDate &&
                session.startTime <= endDate
            },
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )
        
        let sessions = (try? modelContext.fetch(descriptor)) ?? []
        
        let report = AnalysisReport(
            childId: child.id,
            periodStart: startDate,
            periodEnd: endDate,
            reportType: type
        )
        
        // Calculate basic metrics
        report.totalScreenTimeMinutes = sessions.reduce(0) { $0 + $1.durationMinutes }
        report.averageDailyMinutes = sessions.isEmpty ? 0 : Double(report.totalScreenTimeMinutes) / Double(type.days)
        
        // Content breakdown
        for session in sessions {
            let key = session.contentCategory.shortName
            report.contentBreakdown[key, default: 0] += session.durationMinutes
            
            let deviceKey = session.deviceType.displayName
            report.deviceBreakdown[deviceKey, default: 0] += session.durationMinutes
            
            let contextKey = session.context.displayName
            report.contextBreakdown[contextKey, default: 0] += 1
            
            let riskKey = session.riskLevel.rawValue
            report.riskDistribution[riskKey, default: 0] += 1
        }
        
        report.coViewingRate = sessions.isEmpty ? 0 : Double(sessions.filter(\.coViewing).count) / Double(sessions.count)
        report.averageSessionDuration = sessions.isEmpty ? 0 : Double(sessions.reduce(0) { $0 + $1.durationMinutes }) / Double(sessions.count)
        
        // Generate academic insights
        var allInsights: [AcademicInsight] = []
        var allWarnings: [Warning] = []
        var allRecommendations: [Recommendation] = []
        
        for session in sessions {
            let analysis = await analysisEngine.analyzeSession(session, child: child)
            allInsights.append(contentsOf: analysis.insights)
            allWarnings.append(contentsOf: analysis.warnings)
            allRecommendations.append(contentsOf: analysis.recommendations)
        }
        
        // Deduplicate by title
        report.academicInsights = deduplicateInsights(allInsights)
        report.warnings = deduplicateWarnings(allWarnings)
        report.recommendations = deduplicateRecommendations(allRecommendations)
        
        // Generate sleep correlation if HealthKit available
        report.sleepCorrelation = await generateSleepCorrelation(child: child, periodStart: startDate, periodEnd: endDate)
        
        return report
    }
    
    // MARK: - Generate All Reports
    func generateAllReports(for child: ChildProfile) async -> [AnalysisReport] {
        var reports: [AnalysisReport] = []
        for type in AnalysisReport.ReportType.allCases {
            let report = await generateReport(for: child, type: type)
            reports.append(report)
        }
        return reports
    }
    
    // MARK: - Sleep Correlation (placeholder for HealthKit integration)
    private func generateSleepCorrelation(child: ChildProfile, periodStart: Date, periodEnd: Date) async -> SleepCorrelationData? {
        // In a real app, this would query HealthKit for sleep data
        // For now, return mock data based on session patterns
        
        let sessions = fetchSessionsInPeriod(childId: child.id, start: periodStart, end: periodEnd)
        let eveningSessions = sessions.filter { session in
            let hour = Calendar.current.component(.hour, from: session.startTime)
            return hour >= 18
        }
        
        let avgEveningScreenTime = eveningSessions.isEmpty ? 0 : eveningSessions.reduce(0) { $0 + $1.durationMinutes } / eveningSessions.count
        let bedtimeHour = Calendar.current.component(.hour, from: child.bedtime)
        let screenBeforeBed = eveningSessions.filter { session in
            let hour = Calendar.current.component(.hour, from: session.startTime)
            return hour >= bedtimeHour - 2
        }.reduce(0) { $0 + $1.durationMinutes }
        
        var correlation = "Yok"
        var notes = ""
        
        if screenBeforeBed > 0 {
            correlation = "Negatif"
            notes = "Yatmadan 2 saat içinde \(screenBeforeBed) dk ekran. Melatonin baskılama riski (Hartstein 2022: %85 baskılama)."
        } else if eveningSessions.isEmpty {
            correlation = "Pozitif"
            notes = "Akşam ekranı yok. Uyku hijyeni iyi."
        }
        
        return SleepCorrelationData(
            averageBedtime: child.bedtime,
            averageWakeTime: child.wakeTime,
            averageSleepDurationMinutes: 600, // 10 hours placeholder
            screenTimeBeforeBedMinutes: screenBeforeBed,
            correlation: correlation,
            notes: notes
        )
    }
    
    // MARK: - Format Report for Notification
    func formatReportForNotification(_ report: AnalysisReport, childName: String) -> String {
        var message = "📊 \(childName) - \(report.reportType.rawValue) Raporu\n\n"
        
        message += "⏱ Toplam: \(report.totalScreenTimeMinutes) dk | Günlük ort: \(String(format: "%.0f", report.averageDailyMinutes)) dk\n"
        message += "👁 Birlikte izleme: %\(Int(report.coViewingRate * 100))\n\n"
        
        // Top content
        let sortedContent = report.contentBreakdown.sorted { $0.value > $1.value }
        if let top = sortedContent.first {
            message += "📺 En çok: \(top.key) (\(top.value) dk)\n"
        }
        
        // Risk distribution
        let highRisk = report.riskDistribution["Yüksek", default: 0]
        if highRisk > 0 {
            message += "⚠️ Yüksek riskli oturum: \(highRisk)\n"
        }
        
        // Top warning
        if let topWarning = report.warnings.first {
            message += "\n⚠️ \(topWarning.title): \(topWarning.message.prefix(100))..."
        }
        
        // Top recommendation
        if let topRec = report.recommendations.first {
            message += "\n💡 Öneri: \(topRec.title) - \(topRec.description.prefix(80))..."
        }
        
        return message
    }
    
    // MARK: - Format Detailed Report for UI
    func formatDetailedReport(_ report: AnalysisReport, child: ChildProfile) -> String {
        var output = """
        # \(child.name) - \(report.reportType.rawValue) Analiz Raporu
        **Dönem:** \(formatDate(report.periodStart)) - \(formatDate(report.periodEnd))
        
        ## 📊 Genel Özet
        - **Toplam Ekran Süresi:** \(report.totalScreenTimeMinutes) dakika
        - **Günlük Ortalama:** \(String(format: "%.0f", report.averageDailyMinutes)) dakika
        - **Ortalama Oturum Süresi:** \(String(format: "%.0f", report.averageSessionDuration)) dakika
        - **Birlikte İzleme Oranı:** %\(Int(report.coViewingRate * 100))
        
        ## 📺 İçerik Dağılımı
        """
        
        let sortedContent = report.contentBreakdown.sorted { $0.value > $1.value }
        for (category, minutes) in sortedContent {
            let percentage = report.totalScreenTimeMinutes > 0 ? Double(minutes) / Double(report.totalScreenTimeMinutes) * 100 : 0
            output += "- **\(category):** \(minutes) dk (%\(String(format: "%.0f", percentage)))\n"
        }
        
        output += "\n## 📱 Cihaz Dağılımı\n"
        for (device, minutes) in report.deviceBreakdown.sorted(by: { $0.value > $1.value }) {
            output += "- **\(device):** \(minutes) dk\n"
        }
        
        output += "\n## 🎯 Bağlam Dağılımı\n"
        for (context, count) in report.contextBreakdown.sorted(by: { $0.value > $1.value }) {
            output += "- **\(context):** \(count) oturum\n"
        }
        
        output += "\n## ⚠️ Risk Dağılımı\n"
        for (risk, count) in report.riskDistribution.sorted(by: { $0.value > $1.value }) {
            let emoji = risk == "Yüksek" ? "🔴" : risk == "Orta" ? "🟠" : risk == "Düşük" ? "🟢" : "⚪️"
            output += "- \(emoji) **\(risk):** \(count) oturum\n"
        }
        
        if let sleep = report.sleepCorrelation {
            output += """
            
            ## 😴 Uyku Korelasyonu
            - **Ortalama Yatış:** \(formatTime(sleep.averageBedtime))
            - **Ortalama Uyanış:** \(formatTime(sleep.averageWakeTime))
            - **Yatmadan Önce Ekran:** \(sleep.screenTimeBeforeBedMinutes) dk
            - **Korelasyon:** \(sleep.correlation)
            - **Not:** \(sleep.notes)
            """
        }
        
        if !report.warnings.isEmpty {
            output += "\n## ⚠️ Uyarılar\n"
            for warning in report.warnings.prefix(5) {
                output += "- **\(warning.title):** \(warning.message)\n  _Kaynak: \(warning.academicBasis)_\n  💡 \(warning.suggestedAction)\n\n"
            }
        }
        
        if !report.recommendations.isEmpty {
            output += "\n## 💡 Öneriler\n"
            for rec in report.recommendations.prefix(5) {
                let priorityEmoji = rec.priority == .critical ? "🔴" : rec.priority == .high ? "🟠" : rec.priority == .medium ? "🟡" : "🟢"
                output += "- \(priorityEmoji) **\(rec.title)** (\(rec.priority.rawValue)): \(rec.description)\n"
                for action in rec.actionItems {
                    output += "  - \(action)\n"
                }
                output += "\n"
            }
        }
        
        if !report.academicInsights.isEmpty {
            output += "\n## 🎓 Akademik Bulgular\n"
            for insight in report.academicInsights.prefix(3) {
                output += "- **\(insight.title):** \(insight.description)\n  _Kaynak: \(insight.citation)_\n  💡 \(insight.actionableAdvice)\n\n"
            }
        }
        
        return output
    }
    
    // MARK: - Helpers
    private func deduplicateInsights(_ insights: [AcademicInsight]) -> [AcademicInsight] {
        var seen = Set<String>()
        return insights.filter { insight in
            if seen.contains(insight.title) { return false }
            seen.insert(insight.title)
            return true
        }
    }
    
    private func deduplicateWarnings(_ warnings: [Warning]) -> [Warning] {
        var seen = Set<String>()
        return warnings.filter { warning in
            if seen.contains(warning.title) { return false }
            seen.insert(warning.title)
            return true
        }
    }
    
    private func deduplicateRecommendations(_ recs: [Recommendation]) -> [Recommendation] {
        var seen = Set<String>()
        return recs.filter { rec in
            if seen.contains(rec.title) { return false }
            seen.insert(rec.title)
            return true
        }
    }
    
    private func fetchSessionsInPeriod(childId: UUID, start: Date, end: Date) -> [ScreenSession] {
        let descriptor = FetchDescriptor<ScreenSession>(
            predicate: #Predicate { session in
                session.childId == childId &&
                session.startTime >= start &&
                session.startTime <= end
            }
        )
        return (try? modelContext.fetch(descriptor)) ?? []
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