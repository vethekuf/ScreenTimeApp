import Foundation
import SwiftData

@MainActor
class AcademicAnalysisEngine {
    
    private let modelContext: ModelContext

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
        let isWeekend = Calendar.current.isDateInWeekend(session.startTime)
        let limit = child.effectiveDailyLimit

        // AAP (2016) / DSÖ (2019): 2 yaş altı ekran önerilmez, 2-5 yaş günde en fazla 60 dk
        if child.age < 2 {
            warnings.append(Warning(
                title: "2 Yaş Altında Ekran",
                message: "2 yaş altında görüntülü görüşme dışında ekran önerilmez. Bu kayıt \(duration) dakika.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "AAP (2016) Media and Young Minds; DSÖ (2019) 5 yaş altı kılavuzu",
                suggestedAction: "Ekran yerine birlikte kitap bakma, şarkı ve oyunla zaman geçirin."
            ))
        } else if limit > 0 && duration > limit {
            let basis = child.guidelineMaxMinutes != nil && child.dailyLimitMinutes > limit
                ? "\(child.ageText) için önerilen günlük üst sınır \(limit) dakikadır"
                : "belirlediğiniz günlük limit \(limit) dakikadır"
            warnings.append(Warning(
                title: "Tek Seferde Günlük Sınırı Aşan İzleme",
                message: "Bu izleme \(duration) dakika sürdü; \(basis).",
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

        // Kelime başından eşleşir ("yarış" → "yarışma" evet, "grace" → "race" hayır)
        let fastPacedKeywords = ["aksiyon", "hızlı", "kavga", "yarış", "race", "fight"]
        let words = session.specificContent
            .lowercased(with: Locale(identifier: "tr_TR"))
            .components(separatedBy: CharacterSet.letters.inverted)
            .filter { !$0.isEmpty }
        if words.contains(where: { word in fastPacedKeywords.contains(where: { word.hasPrefix($0) }) }) {
            warnings.append(Warning(
                title: "Hızlı Tempolu İçerik",
                message: "Bir deneyde 9 dakikalık hızlı tempolu çizgi film izleyen 4 yaş çocukların, hemen sonrasında dikkat ve öz denetim görevlerindeki performansı daha düşük bulundu.",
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

        // Eski "öfke nöbeti" bağlamı ve yeni "Sakinleştirme" amacı aynı uyarıda birleşir
        // (başlık aynı olduğu için dönem içinde tekilleştirilir).
        if context == .tantrum || session.reason == .calming {
            warnings.append(Warning(
                title: "Sakinleştirmek İçin Ekran",
                message: "Çocuğu sakinleştirmek için sık sık cihaz vermek, 3-5 yaş çocuklarda sonraki aylarda duygusal tepkiselliğin artmasıyla ilişkili bulundu (ilişki, neden-sonuç değildir).",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Radesky ve ark. (2023) JAMA Pediatrics 177(1):62-70",
                suggestedAction: "Önce duyguyu adlandırın, birlikte nefes alın veya sarılın; ekranı sakinleştirme aracı olarak kullanmamaya çalışın."
            ))
        }

        if session.duringMeal == true {
            warnings.append(Warning(
                title: "Yemek Sırasında Ekran",
                message: "Bu izleme yemek sırasında yapılmış. Televizyon izlerken yemek, çocuklarda daha düşük beslenme kalitesiyle ilişkili bulunmuştur; sofrada konuşma fırsatı da azalır.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Avery, Anderson ve McCullough (2017) Maternal & Child Nutrition; AAP (2016)",
                suggestedAction: "Yemek masasını ekransız alan yapın; yemekte günün nasıl geçtiğini sorun."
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

    // MARK: - Time of Day Analysis
    private func analyzeTimeOfDay(
        _ session: ScreenSession,
        child: ChildProfile,
        insights: inout [AcademicInsight],
        warnings: inout [Warning]
    ) {
        let calendar = Calendar.current
        let bedMinute = child.bedtimeMinuteOfDay
        let wakeComps = calendar.dateComponents([.hour, .minute], from: child.wakeTime)
        let wakeMinute = (wakeComps.hour ?? 7) * 60 + (wakeComps.minute ?? 0)

        // Kaydın başladığı gün ve bir önceki gecenin yatış penceresi kontrol edilir
        var minutesBefore = 0
        var minutesAfter = 0
        var minutesLeftBeforeBed: Int?
        for offset in [-1, 0] {
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: session.startTime)) else { continue }
            let bed = day.addingTimeInterval(TimeInterval(bedMinute * 60))
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            var wake = nextDay.addingTimeInterval(TimeInterval(wakeMinute * 60))
            if wake <= bed { wake = bed.addingTimeInterval(8 * 3600) }
            let before = session.minutes(from: bed.addingTimeInterval(-3600), to: bed)
            minutesBefore += before
            minutesAfter += session.minutes(from: bed, to: wake)
            if before > 0 && session.endTime <= bed {
                minutesLeftBeforeBed = Int(bed.timeIntervalSince(session.endTime) / 60)
            }
        }

        if minutesAfter > 0 {
            warnings.append(Warning(
                title: "Yatış Saatinden Sonra Ekran",
                message: "Bu kaydın \(minutesAfter) dakikası çocuğun yatış saatinden sonraya denk geliyor. Okul öncesi çocuklar akşam ışığına çok duyarlıdır; parlak ekran ışığı uyku hormonunu baskılayıp uykuya geçişi geciktirebilir.",
                severity: .critical,
                relatedSessions: [session.id],
                academicBasis: "Hartstein ve ark. (2022) J Pineal Res 72(2):e12780; AAP (2016)",
                suggestedAction: "Ekranı yatmadan en az 1 saat önce bitirin; son saati kitap ve sakin oyunla geçirin."
            ))
        } else if minutesBefore > 0 {
            let left = minutesLeftBeforeBed.map { "yatış saatine \($0) dakika kala bitti" } ?? "yatıştan önceki son saate denk geldi"
            warnings.append(Warning(
                title: "Yatmadan Hemen Önce Ekran",
                message: "Ekran \(left). Okul öncesi çocuklar akşam ışığına çok duyarlıdır; parlak ekran ışığı uyku hormonunu baskılayıp uykuya geçişi geciktirebilir.",
                severity: .warning,
                relatedSessions: [session.id],
                academicBasis: "Hartstein ve ark. (2022) J Pineal Res 72(2):e12780; AAP (2016)",
                suggestedAction: "Ekranı yatmadan en az 1 saat önce bitirin; son saati kitap ve sakin oyunla geçirin."
            ))
        } else if session.nearBedtime == true {
            // Saat hesabı yakalamasa da ebeveyn "yatmadan önce" işaretlediyse aynı uyarı (aynı başlık → tekilleşir)
            warnings.append(Warning(
                title: "Yatmadan Hemen Önce Ekran",
                message: "Bu kayıt yatmadan hemen önce olarak işaretlendi. Okul öncesi çocuklar akşam ışığına çok duyarlıdır; parlak ekran ışığı uyku hormonunu baskılayıp uykuya geçişi geciktirebilir.",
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
                title: "Yüksek Riskli İzleme",
                message: "İçerik türü ve ekranın verildiği durum birlikte değerlendirildiğinde bu izleme yüksek riskli görünüyor.",
                severity: .critical,
                relatedSessions: [session.id],
                academicBasis: "AAP (2016); Lillard ve Peterson (2011); Radesky ve ark. (2023)",
                suggestedAction: "Benzer durumlarda daha sakin bir içerik seçin, süreyi kısaltın ve mümkünse birlikte izleyin."
            ))
        }
    }
}

struct SessionAnalysisResult {
    let sessionId: UUID
    let insights: [AcademicInsight]
    let warnings: [Warning]
    let recommendations: [Recommendation]
    let overallRisk: RiskLevel
}