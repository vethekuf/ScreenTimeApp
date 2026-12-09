import Foundation
import SwiftData
import SwiftUI

@MainActor
class ContentAnalysisService {
    
    private let modelContext: ModelContext
    private var cache: [String: ContentRatingData] = [:]
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    // MARK: - Content Analysis
    func analyzeContent(
        category: ContentCategory,
        title: String,
        childAge: Int,
        forceRefresh: Bool = false
    ) async -> ContentRatingData {
        let cacheKey = "\(category.rawValue)|\(title)|\(childAge)"
        
        if !forceRefresh, let cached = cache[cacheKey] {
            return cached
        }
        
        // Check local database first
        if let existing = await fetchCachedRating(title: title, category: category) {
            cache[cacheKey] = existing
            return existing
        }
        
        // Perform analysis
        let rating = await performAnalysis(category: category, title: title, childAge: childAge)
        
        // Cache result
        cache[cacheKey] = rating
        await saveRating(rating, title: title, category: category)
        
        return rating
    }
    
    // MARK: - Batch Analysis
    func analyzeBatch(
        sessions: [ScreenSession],
        childAge: Int
    ) async -> [UUID: ContentRatingData] {
        var results: [UUID: ContentRatingData] = [:]
        
        // Group by unique content
        let uniqueContents = Dictionary(grouping: sessions) { session in
            "\(session.contentCategory.rawValue)|\(session.specificContent)"
        }
        
        await withTaskGroup(of: (UUID, ContentRatingData).self) { group in
            for (_, sessions) in uniqueContents {
                guard let first = sessions.first else { continue }
                
                group.addTask {
                    let rating = await self.analyzeContent(
                        category: first.contentCategory,
                        title: first.specificContent,
                        childAge: first.childId.hashValue // placeholder
                    )
                    return (first.id, rating)
                }
            }
            
            for await (id, rating) in group {
                results[id] = rating
            }
        }
        
        return results
    }
    
    // MARK: - Auto Content Recognition
    func recognizeContent(from text: String) -> (category: ContentCategory, suggestedTitle: String)? {
        let lower = text.lowercased()
        
        // App detection
        let appPatterns: [(String, ContentCategory)] = [
            ("mentalup", .educationalApps),
            ("lingokids", .educationalApps),
            ("khan academy", .educationalApps),
            ("abc mouse", .educationalApps),
            ("chess", .chessApps),
            ("lichess", .chessApps),
            ("chesskid", .chessApps),
            ("satranç", .chessApps),
            ("yazı", .writingApps),
            ("el yazısı", .writingApps),
            ("yazı eğitimi", .writingApps),
            ("drawing", .writingApps),
        ]
        
        for (keyword, category) in appPatterns {
            if text.lowercased().contains(keyword) {
                return (category, text)
            }
        }
        
        // Video content patterns
        let videoPatterns: [(String, ContentCategory)] = [
            ("niloya", .tvCartoons),
            ("momo", .tvCartoons),
            ("ibi", .tvCartoons),
            ("elif", .tvCartoons),
            ("ege ile gaga", .scienceVideos),
            ("aslan", .scienceVideos),
            ("deney", .scienceVideos),
            ("meraklı minik", .scienceVideos),
            ("bilim", .scienceVideos),
            ("trt çocuk", .tvCartoons),
            ("youtube kids", .controlledYouTubeKids),
            ("netflix", .controlledNetflix),
            ("disney", .controlledNetflix),
            ("youtube", .freeYouTube),
        ]
        
        for (keyword, category) in videoPatterns {
            if text.lowercased().contains(keyword) {
                return (category, text)
            }
        }
        
        return nil
    }
    
    // MARK: - Content Suitability Scoring
    func calculateSuitabilityScore(
        category: ContentCategory,
        flags: [ContentRating.ContentFlag],
        coViewing: Bool,
        childAge: Int,
        durationMinutes: Int
    ) -> Int {
        var score = 100
        
        // Base category score
        switch category {
        case .educationalApps, .scienceVideos, .audiobooks:
            score += 15
        case .writingApps, .chessApps:
            score += 10
        case .controlledYouTubeKids, .controlledNetflix, .tvCartoons:
            score += 0
        case .freeYouTube:
            score -= 40
        case .other:
            score -= 20
        }
        
        // Flags penalty
        for flag in flags {
            switch flag {
            case .violence, .scaryContent, .separationAnxiety:
                score -= 25
            case .fastPace, .addictiveDesign:
                score -= 20
            case .commercialContent, .inappropriateLanguage:
                score -= 15
            case .inappropriateAds, .aiGenerated, .lowEducationalValue:
                score -= 10
            }
        }
        
        // Co-viewing bonus
        if coViewing {
            score += 10
        }
        
        // Duration penalty
        let ageAppropriateMax = childAge <= 4 ? 20 : 30
        if durationMinutes > ageAppropriateMax {
            score -= min(20, (durationMinutes - ageAppropriateMax) * 2)
        }
        
        return max(0, min(100, score))
    }
    
    // MARK: - Content Flag Detection
    func detectFlags(from text: String, category: ContentCategory) -> [ContentRating.ContentFlag] {
        var flags: [ContentRating.ContentFlag] = []
        let lower = text.lowercased()
        
        // Category-based default flags
        if category == .freeYouTube {
            flags.append(.addictiveDesign)
            flags.append(.inappropriateAds)
        }
        
        // Keyword-based detection
        let flagKeywords: [(ContentRating.ContentFlag, [String])] = [
            (.violence, ["şiddet", "kavga", "dövüş", "silah", "öldür", "kan", "savaş", "vur", "tokat"]),
            (.scaryContent, ["korku", "korkutucu", "korku filmi", "hayalet", "vampir", "canavar", "kabusu", "maske"]),
            (.separationAnxiety, ["anne ayrıl", "baba ayrıl", "kaybol", "yalnız kal", "terkedil"]),
            (.fastPace, ["hızlı", "aksiyon", "koşu", "yarış", "race", "action", "fast", "hızlı kesme"]),
            (.commercialContent, ["unboxing", "surprise", "açılım", "paket aç", "hediye", "oyuncak", "toy"]),
            (.inappropriateLanguage, ["küf", "hakaret", "alay", "aşağıla", "kaba"]),
            (.aiGenerated, ["ai", "yapay zeka", "generated", "deepfake", "synthetic"]),
            (.inappropriateAds, ["reklam", "ads", "sponsor", "promosyon"]),
            (.lowEducationalValue, ["sadece eğlence", "sadece oyun", "eğitsiz"]),
        ]
        
        let lower = text.lowercased()
        for (flag, keywords) in flagKeywords {
            if keywords.contains(where: { lower.contains($0) }) {
                if !flags.contains(flag) {
                    flags.append(flag)
                }
            }
        }
        
        // Category-specific flags
        if durationMinutes > 30 && (category == .freeYouTube || category == .controlledYouTubeKids) {
            if !flags.contains(.addictiveDesign) {
                // Only add if auto-play likely
            }
        }
        
        return flags
    }
    
    // MARK: - Static Helper Methods (moved from ModularDataEntryView)
    
    /// Analyze content flags based on category and content title
    static func analyzeContentFlags(category: ContentCategory, content: String) -> [ContentRating.ContentFlag] {
        var flags: [ContentRating.ContentFlag] = []
        let lowerContent = content.lowercased()
        
        // Category-based flags
        if category == .freeYouTube {
            flags.append(.addictiveDesign)
            flags.append(.inappropriateAds)
        }
        
        // Content-based detection
        if lowerContent.contains("unboxing") || lowerContent.contains("surprise") {
            flags.append(.commercialContent)
        }
        if lowerContent.contains("şiddet") || lowerContent.contains("kavga") || lowerContent.contains("korku") {
            flags.append(.violence)
        }
        if lowerContent.contains("hızlı") || lowerContent.contains("aksiyon") {
            flags.append(.fastPace)
        }
        if lowerContent.contains("ai") || lowerContent.contains("yapay zeka") {
            flags.append(.aiGenerated)
        }
        
        return flags
    }
    
    /// Calculate appropriateness score based on category and flags
    static func calculateAppropriatenessScore(category: ContentCategory, flags: [ContentRating.ContentFlag]) -> Int {
        var score = 100
        
        switch category {
        case .freeYouTube: score -= 40
        case .controlledYouTubeKids: score -= 10
        case .controlledNetflix: score -= 10
        case .educationalApps: score += 10
        case .scienceVideos: score += 15
        case .writingApps: score += 10
        case .audiobooks: score += 15
        case .chessApps: score += 5
        case .tvCartoons: score -= 5
        case .other: score -= 20
        }
        
        for flag in flags {
            switch flag {
            case .violence, .scaryContent, .separationAnxiety: score -= 20
            case .fastPace, .addictiveDesign: score -= 15
            case .commercialContent, .inappropriateLanguage: score -= 10
            case .inappropriateAds, .aiGenerated, .lowEducationalValue: score -= 10
            }
        }
        
        return max(0, min(100, score))
    }
    
    /// Get developmental assessment for a category
    static func developmentalAssessment(category: ContentCategory) -> String {
        switch category {
        case .educationalApps, .scienceVideos, .writingApps:
            return "4-5 yaş gelişimine uygun, bilişsel becerileri destekler"
        case .chessApps:
            return "5 yaş için uygun, problem çözme becerisi geliştirir"
        case .audiobooks:
            return "Dil gelişimini destekler, uyku rutinine entegre edilebilir"
        case .controlledYouTubeKids, .tvCartoons:
            return "Co-viewing ile izlenirse duygusal gelişimi destekleyebilir"
        case .freeYouTube:
            return "4-5 yaş için GELİŞİMSEL OLARAK RİSKLİ - Serbest gezinme algoritemik riskler taşır"
        default:
            return "Değerlendirme için içerik ön izleme gerekli"
        }
    }
    
    /// Get recommended age range for a category
    static func recommendedAgeRange(category: ContentCategory) -> String {
        switch category {
        case .educationalApps, .scienceVideos: return "4-8 yaş"
        case .writingApps: return "4-6 yaş"
        case .chessApps: return "5-10 yaş"
        case .audiobooks: return "3-8 yaş"
        case .controlledYouTubeKids, .tvCartoons: return "4-6 yaş (Co-viewing ile)"
        case .freeYouTube: return "13+ (Aile denetiminde)"
        default: return "İçerik özelinde değerlendirme"
        }
    }
    
    /// Get educational value assessment for a category
    static func educationalValueAssessment(category: ContentCategory) -> ContentRating.EducationalValue {
        switch category {
        case .educationalApps, .scienceVideos: return .high
        case .writingApps, .chessApps, .audiobooks: return .medium
        case .controlledYouTubeKids, .tvCartoons: return .low
        case .freeYouTube: return .none
        default: return .none
        }
    }
    
    // MARK: - Private Methods
    private func fetchCachedRating(title: String, category: ContentCategory) async -> ContentRatingData? {
        let descriptor = FetchDescriptor<ContentRatingData>(
            predicate: #Predicate { rating in
                rating.contentFlags.contains(title) && rating.developmentalAppropriateness.contains(category.rawValue)
            }
        )
        return try? modelContext.fetch(descriptor).first
    }
    
    private func performAnalysis(category: ContentCategory, title: String, childAge: Int) async -> ContentRatingData {
        // Simulate async analysis
        try? await Task.sleep(nanoseconds: 300_000_000)
        
        let flags = detectFlags(from: title, category: category)
        let score = calculateSuitabilityScore(
            category: category,
            flags: [],
            coViewing: false,
            childAge: childAge,
            durationMinutes: 30
        )
        
        return ContentRatingData(
            appropriatenessScore: score,
            developmentalAppropriateness: developmentalAssessment(category: category, childAge: childAge),
            flags: flags,
            recommendedAgeRange: recommendedAgeRange(category: category, childAge: childAge),
            coViewingRequired: category.requiresCoViewing,
            educationalValue: educationalValueAssessment(category: category),
            contentFlags: flags.map(\.rawValue),
            source: "AI Analysis v1.0"
        )
    }
    
    private func saveRating(_ rating: ContentRatingData, title: String, category: ContentCategory) async {
        // In a real app, would save to SwiftData
        // For now, just cache
    }
    
    // MARK: - Assessment Helpers (Instance methods with childAge parameter)
    private func developmentalAssessment(category: ContentCategory, childAge: Int) -> String {
        switch category {
        case .educationalApps, .scienceVideos:
            return "\(childAge) yaş gelişimine uygun, bilişsel becerileri (dikkat, problem çözme, bilimsel düşünce) destekler"
        case .writingApps:
            return "\(childAge) yaş için 'kalem tutma, çizgi takibi, harf farkındalığı' hedefleriyle uyumlu (MEB 2019). Yazı öğretimi 1. sınıfta."
        case .chessApps:
            return childAge >= 5 ? "5+ yaş için problem çözme, planlama, sabır becerilerini destekler" : "4 yaş için erken; tahta satranç öncelikli olmalı"
        case .audiobooks:
            return "Dil gelişimini, hayal gücünü, dinleme becerisini destekler. Uyku rutininde etkili."
        case .scienceVideos:
            return "Bilimsel süreç becerileri (gözlem, tahmin, sorgulama) için uygun. Co-viewing ile ev deneyi köprüsü kurun."
        case .controlledYouTubeKids, .tvCartoons:
            return "Co-viewing ile izlenirse duygusal gelişim, değerler eğitimi desteklenebilir. Sakin tempo tercih edilmeli."
        case .freeYouTube:
            return "\(childAge) yaş için GELİŞİMSEL OLARAK RİSKLİ. Algoritma, otomatik oynatma, reklam, Elsagate, AI içerik riskleri."
        default:
            return "İçerik özelinde değerlendirme gerekli. Bölüm bazında ön izleme yapın."
        }
    }
    
    private func recommendedAgeRange(category: ContentCategory, childAge: Int) -> String {
        switch category {
        case .educationalApps, .scienceVideos: return "4-8 yaş"
        case .writingApps: return "4-6 yaş"
        case .chessApps: return "5-10 yaş"
        case .audiobooks: return "3-8 yaş"
        case .controlledYouTubeKids, .tvCartoons: return "4-6 yaş (Co-viewing ile)"
        case .freeYouTube: return "13+ (Aile denetiminde)"
        default: return "İçerik özelinde değerlendirme"
        }
    }
    
    private func educationalValueAssessment(category: ContentCategory) -> ContentRating.EducationalValue {
        switch category {
        case .educationalApps, .scienceVideos: return .high
        case .writingApps, .chessApps, .audiobooks: return .medium
        case .controlledYouTubeKids, .tvCartoons: return .low
        case .freeYouTube: return .none
        default: return .none
        }
    }
}

// MARK: - Content Recognition for Manual Entry
extension ContentAnalysisService {
    func enhanceManualEntry(
        category: ContentCategory,
        title: String
    ) -> (enhancedCategory: ContentCategory, enhancedTitle: String, suggestions: [String]) {
        var suggestions: [String] = []
        var enhancedTitle = title
        var enhancedCategory = category
        
        // Auto-detect if user selected wrong category
        if let detected = recognizeContent(from: title) {
            if detected.category != category {
                enhancedCategory = detected.category
                suggestions.append("İçerik türü '\(detected.category.rawValue)' olarak algılandı. Değiştirmek ister misiniz?")
            }
            enhancedTitle = detected.suggestedTitle
        }
        
        // Add episode/season info suggestions
        if category == .tvCartoons || category == .controlledYouTubeKids || category == .controlledNetflix {
            if !title.contains("Bölüm") && !title.contains("Season") && !title.contains("Ep") {
                suggestions.append("Bölüm numarası ekleyin (örn: 'Niloya - Bölüm 15')")
            }
        }
        
        // Duration suggestion
        suggestions.append("Süre: \(category == .educationalApps ? "10-15 dk" : category == .writingApps ? "5+10 dk" : "15-20 dk") önerilir")
        
        return (enhancedCategory, enhancedTitle, suggestions)
    }
}