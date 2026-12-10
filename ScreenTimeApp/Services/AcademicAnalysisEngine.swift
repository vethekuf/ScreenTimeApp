import Foundation
import SwiftData

@MainActor
class AcademicAnalysisEngine {
    
    private let modelContext: ModelContext
    
    // Academic knowledge base
    private let academicDatabase: [AcademicFinding] = AcademicDatabase.allFindings
    private let dailyTips: [DailyTip] = DailyTipDatabase.allTips
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    // MARK: - Session Analysis
    func analyzeSession(_ session: ScreenSession, child: ChildProfile) async -> SessionAnalysisResult {
        var insights: [AcademicInsight] = []
        var warnings: [Warning] = []
        var recommendations: [Recommendation] = []
        
        // 1. Duration Analysis
        analyzeDuration(session, child: child, insights: &insights, warnings: &warnings, recommendations: &recommendations)
        
        // 2. Content Category Analysis
        analyzeContentCategory(session, child: child, insights: &insights, warnings: &warnings, recommendations: &recommendations)
        
        // 3. Context Analysis
        analyzeContext(session, child: child, insights: &insights, warnings: &warnings, recommendations: &recommendations)
        
        // 4. Co-viewing Analysis
        analyzeCoViewing(session, insights: &insights, warnings: &warnings)
        
        // 4. Device Analysis
        analyzeDevice(session, insights: &insights)
        
        // 5. Time of Day Analysis
        analyzeTimeOfDay(session, child: child, insights: &insights, warnings: &warnings)
        
        // 6. Risk Level Analysis
        analyzeRiskLevel(session, child: child, insights: &insights, warnings: &warnings, recommendations: &recommendations)
        
        return SessionAnalysisResult(
            sessionId: session.id,
            insights: insights,
            warnings: warnings,
            recommendations: recommendations,
            overallRisk: session.riskLevel
        )
    }
    
    // MARK: - Duration Analysis
    private func analyzeDuration(
        _ session: ScreenSession,
        child: ChildProfile,
        insights: inout [AcademicInsight],
        warnings: inout [Warning],
        recommendations: inout [Recommendation]
    ) {
        let duration = session.durationMinutes
        let age = child.age
        let isWeekend = Calendar.current.isDateInWeekend(session.startTime)
        let dailyLimit = child.dailyLimitMinutes
        
        // AAP / DSÖ önerileri
        let recommendedMax = age < 2 ? 0 : 60
        _ = dailyLimit

        if recommendedMax > 0 && duration > recommendedMax {
            warnings.append(Warning(
                title: "Uzun Oturum",
                message: "Bu oturum \(duration) dakika sürdü. 2-5 yaş için önerilen günlük toplam ekran süresi en fazla 60 dakikadır.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "AAP (2016), Media and Young Minds; DSÖ (2019) 5 yaş altı kılavuzu",
                suggestedAction: "Ekranı kısa bölümlere ayırın; aralarda hareketli oyun veya dışarıda zaman planlayın."
            ))
        }

        if duration > 30 {
            insights.append(AcademicInsight(
                title: "Tek Seferde Uzun İzleme",
                description: "\(duration) dakikalık kesintisiz izleme, aynı süreyi kısa bölümlere ayırmaya göre hareket, oyun ve konuşma için daha az fırsat bırakır.",
                evidenceLevel: .moderate,
                citation: "AAP (2016); DSÖ (2019)",
                relatedContentType: session.contentCategory,
                actionableAdvice: "Önceden belirlenmiş bir bitiş noktası (ör. tek bölüm) seçin ve bitişten birkaç dakika önce haber verin."
            ))
        }

        if isWeekend && duration > 45 {
            recommendations.append(Recommendation(
                title: "Hafta Sonu Dengesi",
                description: "Hafta sonu oturumu 45 dakikayı aştı. Hafta sonları da yatma-kalkma saatlerini ve ekran sınırlarını hafta içine yakın tutmak uyku düzenini korur.",
                priority: .medium,
                category: "Hafta Sonu",
                actionItems: ["Ekranı önceden belirlenen saatte bitirin", "Açık havada oyun zamanı planlayın", "Uyku saatlerini hafta içinden çok kaydırmayın"],
                evidenceBased: true,
                citation: "Mindell ve ark. (2015) Sleep; DSÖ (2019)"
            ))
        }
    }

    // MARK: - Content Category Analysis
    private func analyzeContentCategory(
        _ session: ScreenSession,
        child: ChildProfile,
        insights: inout [AcademicInsight],
        warnings: inout [Warning],
        recommendations: inout [Recommendation]
    ) {
        if session.contentCategory == .freeYouTube {
            warnings.append(Warning(
                title: "Denetimsiz Video Platformu",
                message: "Denetimsiz video platformlarında otomatik oynatma, reklam ve çocuklara uygun görünen ancak rahatsız edici içerikle karşılaşma riski vardır.",
                severity: .critical,
                relatedSessions: [session.id],
                academicBasis: "Papadamou ve ark. (2020); Radesky ve ark. (2022) JAMA Network Open; AAP (2016)",
                suggestedAction: "YouTube Kids'te “yalnızca onaylı içerik” modunu kullanın; aramayı ve otomatik oynatmayı kapatın."
            ))
        }

        if session.contentCategory == .chessApps {
            insights.append(AcademicInsight(
                title: "Satranç ve Zekâ Oyunları",
                description: "Satranç keyifli ve değerli bir beceridir; ancak genel zekâ ve okul başarısına aktarımı bilimsel olarak zayıf bulunmuştur. Bir yetişkinle tahtada oynamak sosyal etkileşim de sağlar.",
                evidenceLevel: .moderate,
                citation: "Sala ve Gobet (2016) Educational Research Review; Sala ve Gobet (2017) Curr Dir Psychol Sci",
                relatedContentType: .chessApps,
                actionableAdvice: "Uygulamanın yanında gerçek tahtada birlikte oynamaya da zaman ayırın."
            ))
        }

        if session.contentCategory == .writingApps {
            insights.append(AcademicInsight(
                title: "Harf Çalışmasında Kalem",
                description: "Anaokulu çocuklarında kalemle çalışmak, harf öğrenmeyi klavyeye göre daha iyi destekledi; tablet kalemi ile kâğıt-kalem arasında belirgin fark bulunmadı.",
                evidenceLevel: .moderate,
                citation: "Mayer C ve ark. (2020) Front Psychol 10:3054",
                relatedContentType: .writingApps,
                actionableAdvice: "Uygulamada görülen harfi ardından kâğıda birlikte yazın veya çizin."
            ))
        }

        let fastPacedKeywords = ["aksiyon", "hızlı", "kavga", "yarış", "race", "fight"]
        let contentLower = session.specificContent.lowercased()
        if fastPacedKeywords.contains(where: { contentLower.contains($0) }) {
            warnings.append(Warning(
                title: "Hızlı Tempolu İçerik",
                message: "9 dakikalık hızlı tempolu çizgi film bile 4 yaş çocuklarda hemen sonrasında dikkat ve öz denetim performansını düşürdü.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Lillard ve Peterson (2011) Pediatrics 128(4):644-649",
                suggestedAction: "Sakin tempolu, hikâyesi takip edilebilen içerik seçin; izledikten sonra hareketli bir oyunla geçiş yapın."
            ))
        }
    }

    // MARK: - Context Analysis
    private func analyzeContext(
        _ session: ScreenSession,
        child: ChildProfile,
        insights: inout [AcademicInsight],
        warnings: inout [Warning],
        recommendations: inout [Recommendation]
    ) {
        let context = session.context

        if context == .tantrum {
            warnings.append(Warning(
                title: "Sakinleştirmek İçin Ekran",
                message: "Çocuğu sakinleştirmek için sık sık cihaz vermek, 3-5 yaş çocuklarda sonraki aylarda duygusal tepkiselliğin artmasıyla ilişkili bulundu.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Radesky ve ark. (2023) JAMA Pediatrics 177(1):62-70",
                suggestedAction: "Önce duyguyu adlandırın, birlikte nefes alın veya sarılın; ekranı sakinleştirme aracı olarak kullanmamaya çalışın."
            ))
        }

        if context.isInstrumentalUse && session.durationMinutes > 20 {
            recommendations.append(Recommendation(
                title: "Ebeveyn Meşgulken Ekran",
                description: "Yemek veya ev işi sırasında verilen ekran 20 dakikayı aştı. Önceden söylenen bir süre ve bitişten sonra yapılacak ortak bir etkinlik, geçişi kolaylaştırır.",
                priority: .medium,
                category: "Günlük Rutin",
                actionItems: ["Başlamadan süreyi söyleyin", "Zamanlayıcı kullanın", "Bitince birlikte yapılacak işi belirleyin (ör. masayı kurmak)"],
                evidenceBased: true,
                citation: "AAP (2016); Hiniker ve ark. (2016) ACM CHI"
            ))
        }

        if context == .childSick {
            insights.append(AcademicInsight(
                title: "Hastalık Günleri",
                description: "Hastalık günlerinde ekran süresinin artması doğaldır. Akşam saatlerinde ekranı azaltmak ve yatmadan önce ekransız zaman bırakmak uyku düzenini korumaya yardımcı olur.",
                evidenceLevel: .moderate,
                citation: "Hartstein ve ark. (2022) J Pineal Res; AAP (2016)",
                relatedContentType: nil,
                actionableAdvice: "Sakin içerik, sesli hikâye ve kısa bölümler tercih edin; iyileşince normal rutine dönün."
            ))
        }
    }

    // MARK: - Co-viewing Analysis
    private func analyzeCoViewing(
        _ session: ScreenSession,
        insights: inout [AcademicInsight],
        warnings: inout [Warning]
    ) {
        if !session.coViewing && session.contentCategory.requiresCoViewing {
            insights.append(AcademicInsight(
                title: "Birlikte İzleme Önerilir",
                description: "\(session.contentCategory.shortName) içeriğinde birlikte izleme önerilir. Küçük çocuklar videodan, canlı bir kişiden öğrendikleri kadar iyi öğrenemez; yetişkinin soru sorması bu açığı azaltır.",
                evidenceLevel: .strong,
                citation: "Strouse ve Samson (2021) Child Development; Strouse ve ark. (2013) Developmental Psychology",
                relatedContentType: session.contentCategory,
                actionableAdvice: "İzlerken “Sence şimdi ne olacak?” gibi bir soru sorun; sonra izleneni gerçek hayatla ilişkilendirin."
            ))
        }

        if session.coViewing {
            insights.append(AcademicInsight(
                title: "Birlikte İzleme",
                description: "Birlikte izleme ve izlenen hakkında konuşma, daha iyi dil becerileriyle ilişkilidir ve çocuğun ekrandan öğrendiğini gerçek hayata aktarmasına yardımcı olur.",
                evidenceLevel: .strong,
                citation: "Madigan ve ark. (2020) JAMA Pediatrics; Strouse ve Samson (2021) Child Development",
                relatedContentType: session.contentCategory,
                actionableAdvice: "İzledikten sonra çocuğunuzdan hikâyeyi kısaca anlatmasını isteyin."
            ))
        }
    }

    // MARK: - Device Analysis
    private func analyzeDevice(_ session: ScreenSession, insights: inout [AcademicInsight]) {
        if session.deviceType == .iPhone || session.deviceType == .iPad {
            insights.append(AcademicInsight(
                title: "Telefon ve Tablet",
                description: "Elde tutulan cihazlar kişisel kullanıma ve birlikte izlemenin azalmasına daha yatkındır. Uzun süre yakına bakılan etkinlikler miyopi riskinde artışla ilişkilidir.",
                evidenceLevel: .moderate,
                citation: "Huang, Chang ve Wu (2015) PLoS One; He ve ark. (2015) JAMA",
                relatedContentType: nil,
                actionableAdvice: "Mümkünse ortak alanda ve birlikte kullanın; her gün açık havada zaman geçirmeye özen gösterin."
            ))
        }
    }

    // MARK: - Time of Day Analysis
    private func analyzeTimeOfDay(
        _ session: ScreenSession,
        child: ChildProfile,
        insights: inout [AcademicInsight],
        warnings: inout [Warning]
    ) {
        let calendar = Calendar.current
        let endMinutes = calendar.component(.hour, from: session.endTime) * 60 + calendar.component(.minute, from: session.endTime)
        let bedMinutes = calendar.component(.hour, from: child.bedtime) * 60 + calendar.component(.minute, from: child.bedtime)
        let minutesBeforeBed = bedMinutes - endMinutes

        if minutesBeforeBed >= 0 && minutesBeforeBed < 60 {
            warnings.append(Warning(
                title: "Yatmadan Hemen Önce Ekran",
                message: "Ekran, yatış saatine \(minutesBeforeBed) dakika kala bitti. Okul öncesi çocuklar akşam ışığına çok duyarlıdır; parlak ekran ışığı uyku hormonunu baskılayıp uykuya geçişi geciktirebilir.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Hartstein ve ark. (2022) J Pineal Res 72(2):e12780; AAP (2016)",
                suggestedAction: "Ekranı yatmadan en az 1 saat önce bitirin; son saati kitap ve sakin oyunla geçirin."
            ))
        }

        if calendar.isDateInWeekend(session.startTime) && calendar.component(.hour, from: session.startTime) < 9 {
            insights.append(AcademicInsight(
                title: "Hafta Sonu Sabah Ekranı",
                description: "Hafta sonu sabah ekranı, gün içindeki hareket ve açık hava zamanını azaltabilir. Hafta sonu düzenini hafta içine yakın tutmak uyku ve rutini korur.",
                evidenceLevel: .moderate,
                citation: "Mindell ve ark. (2015) Sleep; DSÖ (2019)",
                relatedContentType: nil,
                actionableAdvice: "Sabah ekranı için önceden bir bitiş saati belirleyin ve ardından kahvaltı veya dışarıda oyuna geçin."
            ))
        }
    }

    // MARK: - Risk Level Analysis
    private func analyzeRiskLevel(
        _ session: ScreenSession,
        child: ChildProfile,
        insights: inout [AcademicInsight],
        warnings: inout [Warning],
        recommendations: inout [Recommendation]
    ) {
        if session.riskLevel == .high {
            warnings.append(Warning(
                title: "Yüksek Riskli Oturum",
                message: "İçerik türü, süre ve durumun birleşimi bu oturumu yüksek riskli kılıyor.",
                severity: .critical,
                relatedSessions: [session.id],
                academicBasis: "AAP (2016); Lillard ve Peterson (2011); Radesky ve ark. (2023)",
                suggestedAction: "Benzer durumlarda daha sakin bir içerik seçin, süreyi kısaltın ve mümkünse birlikte izleyin."
            ))
        }
    }
        // MARK: - Report Generation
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
        
        // Calculate metrics
        report.totalScreenTimeMinutes = sessions.reduce(0) { $0 + $1.durationMinutes }
        report.averageDailyMinutes = Double(report.totalScreenTimeMinutes) / Double(type.days)
        
        // Content breakdown
        for session in sessions {
            let key = session.contentCategory.shortName
            report.contentBreakdown[key, default: 0] += session.durationMinutes
            
            let deviceKey = session.deviceType.displayName
            report.deviceBreakdown[deviceKey, default: 0] += session.durationMinutes
            
            let contextKey = session.context.displayName
            report.contextBreakdown[contextKey, default: 0] += 1
        }
        
        report.coViewingRate = sessions.isEmpty ? 0 : Double(sessions.filter(\.coViewing).count) / Double(sessions.count)
        report.averageSessionDuration = sessions.isEmpty ? 0 : Double(sessions.reduce(0) { $0 + $1.durationMinutes }) / Double(sessions.count)
        
        for session in sessions {
            let riskKey = session.riskLevel.rawValue
            report.riskDistribution[riskKey, default: 0] += 1
        }
        
        // Generate insights and recommendations
        var allInsights: [AcademicInsight] = []
        var allWarnings: [Warning] = []
        var allRecommendations: [Recommendation] = []
        
        for session in sessions {
            let analysis = await analyzeSession(session, child: child)
            allInsights.append(contentsOf: analysis.insights)
            allWarnings.append(contentsOf: analysis.warnings)
            allRecommendations.append(contentsOf: analysis.recommendations)
        }
        
        // Deduplicate
        report.academicInsights = Array(Set(allInsights.map { $0.title })).compactMap { title in
            allInsights.first { $0.title == title }
        }
        report.warnings = Array(Set(allWarnings.map { $0.title })).compactMap { title in
            allWarnings.first { $0.title == title }
        }
        report.recommendations = Array(Set(allRecommendations.map { $0.title })).compactMap { title in
            allRecommendations.first { $0.title == title }
        }
        
        return report
    }
    
    // MARK: - Daily Tip Selection
    func getDailyTip(for child: ChildProfile) -> DailyTip? {
        let availableTips = dailyTips.filter { tip in
            tip.targetAgeRange.contains("\(child.age)") || tip.targetAgeRange == "4-6 yaş"
        }
        
        // Weighted random based on priority and recency
        let weightedTips = availableTips.sorted { tip1, tip2 in
            let score1 = tip1.priority + (tip1.shownAt == nil ? 100 : 0)
            let score2 = tip2.priority + (tip2.shownAt == nil ? 100 : 0)
            return score1 > score2
        }
        
        return weightedTips.first
    }
}

struct SessionAnalysisResult {
    let sessionId: UUID
    let insights: [AcademicInsight]
    let warnings: [Warning]
    let recommendations: [Recommendation]
    let overallRisk: RiskLevel
}