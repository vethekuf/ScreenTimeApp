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
        
        // AAP/WHO Guidelines
        let recommendedMax = age <= 4 ? 30 : 45 // Conservative limits based on research
        
        if duration > recommendedMax && !isWeekend {
            warnings.append(Warning(
                title: "Süre Aşımı",
                message: "Bu oturum \(duration) dk sürdü. \(age) yaş için önerilen üst sınır \(recommendedMax) dk (AAP 2026, WHO 2019). Uzun oturumlar dikkat süresini kısaltabilir (Lillard & Peterson, 2011).",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Lillard & Peterson (2011): 9 dk hızlı tempo EF bozar; AAP 2026: <1 saat/gün referansı",
                suggestedAction: "Oturumu 2x15 dk bloklara bölün. Arada 5 dk hareket/su molası verin."
            ))
        }
        
        // Attention span consideration
        let attentionSpan = age == 4 ? 10 : 15 // 4y: ~10dk, 5y: ~15dk
        if duration > attentionSpan * 2 {
            insights.append(AcademicInsight(
                title: "Dikkat Süresi Aşımı",
                description: "\(child.age) yaş ortalama dikkat süresi ~\(attentionSpan) dk. \(duration) dk tek blok, bilişsel yük oluşturabilir (Diamond, 2013).",
                evidenceLevel: .strong,
                citation: "Diamond (2013): 4-5 yaş dikkat süresi 10-15 dk; Strouse & Samson (2021): video deficit g≈-0.53",
                relatedContentType: session.contentCategory,
                actionableAdvice: "Oturumu \(attentionSpan) dk bloklara bölün. Arada 5 dk fizyolojik sıfırlama (su, ağır iş, nefes) yapın."
            ))
        }
        
        // Weekend limits
        if Calendar.current.isDateInWeekend(session.startTime) && duration > 45 {
            recommendations.append(Recommendation(
                title: "Hafta Sonu Sınırı",
                description: "Hafta sonu oturumu 45 dk üstünde. Karar kuralı: Dün ≤21:30 yatışsa 35-40 dk, >22:00 yatışsa EKRAN YOK (Mindell 2015, Korman 2026).",
                priority: .medium,
                category: "Hafta Sonu Yönetimi",
                actionItems: ["08:30 kesin kapanış uygulayın", "Dün gece yatış saatine göre karar verin", "Ekransız alternatifler (oyun, park) öncelikli"],
                evidenceBased: true,
                citation: "Mindell et al. (2015): Tutarlı rutin uykuyi iyileştirir; Korman (2026): Social jetlag ebeveyn limitiyle önlenir"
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
        let category = session.contentCategory
        
        // Free YouTube Risk
        if session.contentCategory == .freeYouTube {
            warnings.append(Warning(
                title: "Serbest YouTube Riski",
                message: "Serbest YouTube 4-5 yaş için algoritemik riskler (Elsagate, AI içerik, unboxing, otomatik oynatma) taşır (Papadamou et al., 2020). YouTube Kids 'Onaylanan İçerik' moduna geçiş şiddetle önerilir.",
                severity: .critical,
                relatedSessions: [session.id],
                academicBasis: "Papadamou et al. (2020): %84.3 Elsagate tespit başarı; AAP 2026: Otomatik oynatma/algoritma riski",
                suggestedAction: "YouTube Kids 'Onaylanan İçerik' moduna geçin. Arama ve otomatik oynatma KAPALI olmalı."
            ))
        }
        
        // Educational Apps - MentalUP Specific
        if session.specificContent.localizedCaseInsensitiveContains("mentalup") {
            if session.context == .childTired || session.context == .childSick {
                warnings.append(Warning(
                    title: "Yorgunlukta MentalUP Kullanımı",
                    message: "MentalUP faydası (Sop & Hançer, 2025) *dinlenmiş/sınıf ortamında* kanıtlanmıştır. Yorgun/hasta çocukta bilişsel yük ekler, fayda sağlayamaz.",
                    severity: .warning,
                    relatedSessions: [session.id],
                    academicBasis: "Sop & Hançer (2025): N=40, dinlenmiş çocuklarda etki; yorgunlukta test EDİLMEMİŞ",
                    suggestedAction: "Yorgun günde MentalUP yerine sesli kitap/sakin çizgi film + kapanış ritüeli tercih edin."
                ))
            }
        }
        
        // Lingokids - TR Arayüzü Yok
        if session.specificContent.localizedCaseInsensitiveContains("lingokids") {
            if !session.coViewing {
                warnings.append(Warning(
                    title: "Lingokids Co-viewing ZORUNLU",
                    message: "Lingokids Türkçe arayüzü YOK (Resmi 2026: EN/ES/PT-BR). 'Dil öğretir' iddiası desteklenmez; 'fonemik farkındalık' hedeflenmeli. Co-viewing ZORUNLU (Snyder 2024).",
                    severity: .warning,
                    relatedSessions: [session.id],
                    academicBasis: "Snyder et al. (2024): Lingokids fonlu RCT, sadece EN/ES/PT-BR; TR arayüzü YOK",
                    suggestedAction: "Co-viewing YAPIN. Her 2-3 dk'da bir Türkçe karşılık verin: 'Jump! — Zıpla!'"
                ))
            }
        }
        
        // Chess Apps vs Board
        if session.contentCategory == .chessApps {
            if !session.specificContent.localizedCaseInsensitiveContains("tahta") &&
               !session.specificContent.localizedCaseInsensitiveContains("board") {
                insights.append(AcademicInsight(
                    title: "Satranç Uygulaması vs Tahta",
                    description: "Satranç transfer kanıtı zayıf (Sala & Gobet, 2017: aktif kontrollü çalışmalarda etki ~0). Uygulama = desen tekrarı, Tahta = sosyal/oynama. Haftada 3 kurs gününde uygulama 10 dk = tekrar, boş günde tahta 15 dk = oynama.",
                    evidenceLevel: .strong,
                    citation: "Sala & Gobet (2017): Aktif kontrollü çalışmalarda satranç transferi ~0; Sosyal etkileşim kritik",
                    relatedContentType: .chessApps,
                    actionableAdvice: "Kurs günleri: uygulama 10 dk (puzzle tekrarı). Boş günler: tahta 15 dk (oynama/sohbet)."
                ))
            }
        }
        
        // Writing Apps - Stylus vs Paper
        if session.contentCategory == .writingApps {
            if session.specificContent.localizedCaseInsensitiveContains("stylus") ||
               session.specificContent.localizedCaseInsensitiveContains("kalem") {
                warnings.append(Warning(
                    title: "Stylus Kullanımı Riskli",
                    message: "Mayer et al. (2020) RCT (N=147): Kalem > Stylus > Klavye. Stylus harf tanımada ve görme-boşluk becerisinde kalemden zayıf. 4 yaşta 'yazı öğretimi' değil 'kalem tutma/çizgi takibi' hedeflenmeli.",
                    severity: .warning,
                    relatedSessions: [session.id],
                    academicBasis: "Mayer et al. (2020) RCT N=147: Kalem > Stylus (harf tanıma, görme-boşluk)",
                    suggestedAction: "Uygulama 5 dk (harf şekli tanıma) → HEMEN kâğıt-kalem 10 dk (aynı harfi yazma/çizme). Stylus KULLANMAYIN."
                ))
            }
        }
        
        // Fast-paced Content Warning
        let fastPacedKeywords = ["aksiyon", "hızlı", "koşu", "kavga", "slapstick", "race", "fight"]
        let contentLower = session.specificContent.lowercased()
        if fastPacedKeywords.contains(where: { contentLower.contains($0) }) {
            warnings.append(Warning(
                title: "Hızlı Tempo İçeriği Riski",
                message: "Lillard & Peterson (2011) RCT: 9 dk hızlı tempo çizgi film 4 yaşlılerde aniden yürütücü işlevi bozar. Hızlı tempo EF'yi aniden baskılar.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Lillard & Peterson (2011) RCT N=60: 9 dk hızlı tempo aniden EF bozar",
                suggestedAction: "Sakin tempo, bilim/doğa (Ege ile Gaga, Meraklı Minik) veya yavaş çizgi film (Niloya, Momo) tercih edin."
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
        
        // Digital Pacifier Risk
        if context.isInstrumentalUse && session.durationMinutes > 20 {
            warnings.append(Warning(
                title: "Dijital Emzik (Digital Pacifier) Riski",
                message: "Radesky et al. (2023): Cihazla sakinleştirme ↔ duygusal reaktivite ARTIŞI çift yönlüdür. Ebeveyn stresi → instrumental use → çocuk davranış sorunları → daha çok stres döngüsü. 20 dk üzeri instrumental use riski artırır.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Radesky et al. (2023) JAMA Pediatrics: Çift yönlü ilişki; Instrumental use → davranış sorunları",
                suggestedAction: "Script kullanın: 'Şimdi yemek yapıyorum, tablet 20 dk sende. Bitince birlikte masayı kurarız.' Süre 20 dk geçmesin."
            ))
        }
        
        // Sick Child Context
        if session.context == .childSick {
            insights.append(AcademicInsight(
                title: "Hasta Günü Protokolü",
                description: "Hastalıkta 3.5 saat kesintisiz ekran (gözlem) → melatonin baskılama, uyku basamak kayması, ertesi gün çöküş. Potegal (2003) öfke eğrisi + melatonin fizyolojisi: Gün içi planlı (su/atıştırmalık her 45 dk, ışık azaltma) → Ertesi gün 45-60 dk kademeli sıfırlama (güneş 20 dk + yapılandırılmış oyun 25 dk).",
                evidenceLevel: .moderate,
                citation: "Potegal & Davidson (2003): Öfke eğrisi 5-10 dk zirve; Hartstein 2022: Melatonin %85 baskılanır; Radesky 2023: Çift yönlü ilişki",
                relatedContentType: nil,
                actionableAdvice: "Hasta günde: 20-30 dk bloklar, 19:00 son ekran, ışık azaltma, su/atıştırmalık her 45 dk. Ertesi gün: Güneş 20 dk → yapılandırılmış oyun 25 dk → opsiyonel 20 dk sakin ekran (sadece karar kuralı sağlanıyorsa)."
            ))
        }
        
        // Weekend Morning Context
        if session.context == .weekendMorning {
            insights.append(AcademicInsight(
                title: "Hafta Sonu Sabah Karar Kuralı",
                description: "Social jetlag riski: Dün ≤21:30 yatışsa → sabah ekran VAR (35-40 dk sıralı); >22:00 yatışsa → EKRAN YOK. Mindell (2015): Tutarlı rutin uykuyi iyileştirir. 08:30 kesin kapanış → 09:00 kahvaltı/oyun.",
                evidenceLevel: .moderate,
                citation: "Mindell et al. (2015): Tutarlı rutin doz-bağımlı uyku iyileştirir; Korman (2026): Social jetlag ebeveyn limitiyle önlenir",
                relatedContentType: nil,
                actionableAdvice: "08:30 KESİN kapanış. Karar kuralı: 'Dün gece 21:30 sonrası yattıysa → sabah ekran VAR; 22:00 sonrası yattıysa → YOK'. 09:00 kahvaltı/park/açık hava geçişi."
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
                title: "Co-viewing Eksikliği",
                description: "\(session.contentCategory.rawValue) için co-viewing önerilir. Taylor et al. (2024) meta-analiz: Co-viewing öğrenmeyi küçük ama anlamlı artırır (g=0.198). Video deficit (Strouse & Samson, 2021: g≈-0.53) co-viewing ile kısmen kapatılır.",
                evidenceLevel: .strong,
                citation: "Taylor et al. (2024) meta-analiz: g=0.198; Strouse & Samson (2021): video deficit g≈-0.53",
                relatedContentType: session.contentCategory,
                actionableAdvice: "İzlerken 1 soru sorun: 'Ne oldu?' 'Neden üzgün?' Sonra: 'Bunu evde nasıl deneyebiliriz?' Co-viewing 1 soru bile video deficit'i kısmen kapatır."
            ))
        }
        
        if session.coViewing {
            insights.append(AcademicInsight(
                title: "Co-viewing Pozitif Etkisi",
                description: "Birlikte izleme yapılıyor - harika! Co-viewing video deficit'i kısmen kapatır (g≈-0.53 → g≈-0.30), dil gelişimini destekler, duygusal düzenlemeyi modelleyerek öz-düzenlemeyi destekler.",
                evidenceLevel: .strong,
                citation: "Strouse & Samson (2021); Taylor et al. (2024); Radesky (2016): Co-viewing duygu düzenleme modellemesi",
                relatedContentType: session.contentCategory,
                actionableAdvice: "İzlerken 1 soru sorun, sonrasında 1 cümlelik özet isteyin. 'Bunu evde nasıl deneyebiliriz?' köprüsü kurun."
            ))
        }
    }
    
    // MARK: - Device Analysis
    private func analyzeDevice(_ session: ScreenSession, insights: inout [AcademicInsight]) {
        if session.deviceType == .iPhone || session.deviceType == .iPad {
            // Small screen considerations
            insights.append(AcademicInsight(
                title: "Küçük Ekran (Telefon/Tablet) Kullanımı",
                description: "Küçük ekranlar görsel baskı artırır, görüş mesafesi kısalır (20-20-20 kuralı zorlaşır). Tablet/telefon kullanımında 20 dk'da bir 20 feet (6m) uzağa 20 sn bakma kuralı zorlaştırılır. Mümkünse TV (büyük ekran, 2-3m mesafe) tercih edin.",
                evidenceLevel: .moderate,
                citation: "AAP 2026 ergonomi önerileri; 20-20-20 kuralı göz yorgunluğu için makul",
                relatedContentType: nil,
                actionableAdvice: "Mümkünse TV/YouTube Kids TV uygulaması kullanın. Telefon/tablet kullanımında 20 dk'da bir 'Uzağa bak' molası verin."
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
        let hour = Calendar.current.component(.hour, from: session.startTime)
        let bedtimeHour = Calendar.current.component(.hour, from: child.bedtime)
        let hoursBeforeBed = bedtimeHour - hour
        
        // Screen before bed analysis
        if hoursBeforeBed <= 2 && hoursBeforeBed > 0 {
            warnings.append(Warning(
                title: "Yatmadan Önce Ekran Riski",
                message: "Yatışa \(hoursBeforeBed) saat kala ekran. Hartstein (2022): Akşam ışığı melatonini %85 bastırır (3-4.9 yaş), 50 dk sonra bile %62'sinde alt kalır. AAP 2026: Yatmadan 1 saat önce ekransız ZORUNLU. Bu oturum melatonin baskılayıp uyku geciktirebilir.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Hartstein et al. (2022): %85 melatonini baskılama, 50 dk sonra sürer; AAP 2026: Yatmadan 1 saat ekransız",
                suggestedAction: "Ekranı yatmadan en az 1.5 saat önce bitirin. Bu oturum \(session.endTime.formatted(date: .omitted, time: .shortened))'de bitecek → Melatonin baskılanır. Erken başlatın veya ertesi güne bırakın."
            ))
        }
        
        // Morning screen on weekend
        if Calendar.current.isDateInWeekend(session.startTime) && hour < 9 {
            let wakeHour = Calendar.current.component(.hour, from: Date())
            insights.append(AcademicInsight(
                title: "Hafta Sonu Erken Sabah Ekranı",
                description: "Erken uyanışta ekran (07:30-09:00) social jetlag riski taşır. Karar kuralı: Dün ≤21:30 yatışsa → sabah ekran VAR (35-40 dk); >22:00 yatışsa → EKRAN YOK. 08:30 kesin bitiş.",
                evidenceLevel: .moderate,
                citation: "Mindell 2015 (rutin), Korman 2026 (social jetlag)",
                relatedContentType: nil,
                actionableAdvice: "08:30 KESİN kapanış. Karar kuralı uygulayın: 'Dün gece 21:30 sonrası yattıysa → sabah ekran VAR; 22:00 sonrası yattıysa → YOK'."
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
                message: "Bu oturum YÜKSEK RİSKLİ olarak değerlendirildi. İçerik türü, süre, bağlam ve co-viewing eksikliği birleşerek risk oluşturuyor. Çocuğun mizajı (\(child.temperament.rawValue)) bu riski artırabilir.",
                severity: .critical,
                relatedSessions: [session.id],
                academicBasis: "Kombine risk faktörleri: İçerik + Süre + Bağlam + Co-viewing eksikliği",
                suggestedAction: "Bu oturumu iptal edin veya: 1) Sessiz içerik seçin, 2) Co-viewing YAPIN, 3) Süreyi 15-20 dk'ya indirin, 4) Fizyolojik sıfırlama ekleyin."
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
            let key = session.contentCategory.rawValue
            report.contentBreakdown[key, default: 0] += session.durationMinutes
            
            let deviceKey = session.deviceType.rawValue
            report.deviceBreakdown[deviceKey, default: 0] += session.durationMinutes
            
            let contextKey = session.context.rawValue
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