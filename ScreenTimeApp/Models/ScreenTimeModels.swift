import Foundation
import SwiftData
import SwiftUI

@Model
final class ScreenSession {
    @Attribute(.unique) var id: UUID
    var familyId: UUID
    var childId: UUID
    var startTime: Date
    var endTime: Date
    var durationMinutes: Int
    var contentCategory: ContentCategory
    var specificContent: String
    var deviceType: DeviceType
    var context: SessionContext
    var coViewing: Bool
    var parentNotes: String
    var contentRating: ContentRatingData?
    var academicFlags: [String]
    var wasManualEntry: Bool
    var createdAt: Date
    var updatedAt: Date
    var syncedAt: Date?

    // MARK: - v1.2 bağlam alanları. Eski kayıtlarda nil. Adlar SABİT (değiştirmeyin).
    var placeRaw: String? = nil
    var duringMeal: Bool? = nil
    var nearBedtime: Bool? = nil
    var reasonRaw: String? = nil

    init(
        startTime: Date,
        endTime: Date,
        contentCategory: ContentCategory,
        specificContent: String,
        deviceType: DeviceType,
        context: SessionContext,
        coViewing: Bool = false,
        parentNotes: String = "",
        childId: UUID,
        familyId: UUID = UUID(),
        contentRating: ContentRatingData? = nil,
        wasManualEntry: Bool = true
    ) {
        self.id = UUID()
        self.familyId = familyId
        self.childId = childId
        self.startTime = startTime
        self.endTime = endTime
        self.durationMinutes = max(0, Int(endTime.timeIntervalSince(startTime) / 60))
        self.contentCategory = contentCategory
        self.specificContent = specificContent
        self.deviceType = deviceType
        self.context = context
        self.coViewing = coViewing
        self.parentNotes = parentNotes
        self.contentRating = contentRating
        self.academicFlags = []
        self.wasManualEntry = wasManualEntry
        self.createdAt = Date()
        self.updatedAt = Date()
        self.syncedAt = nil
    }
    
    /// Kaydın verilen zaman aralığına düşen dakikası (gece yarısını geçen kayıtlar doğru güne bölünür).
    func minutes(from start: Date, to end: Date) -> Int {
        let s = max(startTime, start)
        let e = min(endTime, end)
        guard e > s else { return 0 }
        return Int(e.timeIntervalSince(s) / 60)
    }

    /// Kayıt verilen aralıkla kesişiyor mu?
    func overlaps(from start: Date, to end: Date) -> Bool {
        startTime < end && endTime > start
    }

    /// Başlangıç/bitiş değiştiğinde süreyi yeniden hesaplar.
    func recalculateDuration() {
        durationMinutes = max(0, Int(endTime.timeIntervalSince(startTime) / 60))
    }

    var durationFormatted: String {
        if durationMinutes < 60 {
            return "\(durationMinutes) dk"
        } else {
            let hours = durationMinutes / 60
            let minutes = durationMinutes % 60
            return "\(hours) sa \(minutes) dk"
        }
    }
    
    /// Kayıt riski: içerik türünden başlar, zorlayıcı durum (ör. öfke nöbeti) bir kademe artırır,
    /// birlikte izleme bir kademe azaltır. Hesap ekrandaki "risk" satırıyla aynıdır.
    var riskLevel: RiskLevel {
        RiskLevel.combined(category: contentCategory, context: context, coViewing: coViewing)
    }
}

extension RiskLevel {
    static func combined(category: ContentCategory, context: SessionContext, coViewing: Bool) -> RiskLevel {
        let base = category.riskLevel
        if base == .unknown && context.riskLevel != .high { return .unknown }
        var level = base == .unknown ? 1 : base.rank
        if context.riskLevel == .high { level += 1 }
        if coViewing { level -= 1 }
        return RiskLevel.fromRank(level)
    }

    var rank: Int {
        switch self {
        case .low: return 0
        case .medium, .unknown: return 1
        case .high: return 2
        }
    }

    static func fromRank(_ rank: Int) -> RiskLevel {
        switch rank {
        case ..<1: return .low
        case 1: return .medium
        default: return .high
        }
    }

    var icon: String {
        switch self {
        case .high: return "exclamationmark.triangle.fill"
        case .medium: return "exclamationmark.circle.fill"
        case .low: return "checkmark.circle.fill"
        case .unknown: return "questionmark.circle.fill"
        }
    }
}

@Model
final class ContentRatingData {
    var id: UUID
    var appropriatenessScore: Int // 0-100
    var developmentalAppropriateness: String
    var flags: [ContentRating.ContentFlag]
    var recommendedAgeRange: String
    var coViewingRequired: Bool
    var educationalValueRaw: String
    var contentFlags: [String]
    var analyzedAt: Date
    var source: String // "AI Analysis", "Parent Review", "Database"
    
    var educationalValue: ContentRating.EducationalValue {
        ContentRating.EducationalValue(rawValue: educationalValueRaw) ?? .none
    }
    
    init(
        appropriatenessScore: Int,
        developmentalAppropriateness: String,
        flags: [ContentRating.ContentFlag],
        recommendedAgeRange: String,
        coViewingRequired: Bool,
        educationalValue: ContentRating.EducationalValue,
        contentFlags: [String],
        source: String
    ) {
        self.id = UUID()
        self.appropriatenessScore = appropriatenessScore
        self.developmentalAppropriateness = developmentalAppropriateness
        self.flags = flags
        self.recommendedAgeRange = recommendedAgeRange
        self.coViewingRequired = coViewingRequired
        self.educationalValueRaw = educationalValue.rawValue
        self.contentFlags = contentFlags
        self.analyzedAt = Date()
        self.source = source
    }
}

@Model
final class ChildProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var birthDate: Date
    var gender: String
    var avatarName: String
    var dailyLimitMinutes: Int
    var bedtime: Date // Sadece saat/dakika
    var wakeTime: Date
    var napTime: Date?
    var courses: [CourseSchedule]
    var preferredContentTypes: [ContentCategory]
    var temperament: TemperamentType
    var createdAt: Date
    var updatedAt: Date
    var syncedAt: Date?
    
    var age: Int {
        max(0, Calendar.current.dateComponents([.year], from: birthDate, to: Date()).year ?? 0)
    }

    var ageInMonths: Int {
        max(0, Calendar.current.dateComponents([.month], from: birthDate, to: Date()).month ?? 0)
    }

    /// Ekranda gösterilen yaş: 2 yaşından küçüklerde ay olarak.
    var ageText: String {
        if age < 2 { return "\(ageInMonths) aylık" }
        return "\(age) yaş"
    }

    /// Ekran süresi için önerilen günlük üst sınır (dk).
    /// 2 yaş altı: görüntülü görüşme dışında ekran önerilmez (AAP 2016; DSÖ 2019).
    /// 2-5 yaş: en fazla 60 dk. Daha büyükler: ebeveynin belirlediği limit.
    var guidelineMaxMinutes: Int? {
        if age < 2 { return 0 }
        if age <= 5 { return 60 }
        return nil
    }

    /// Uyarılarda kullanılan sınır: ebeveyn limiti ile kılavuz sınırının küçüğü.
    var effectiveDailyLimit: Int {
        if let guide = guidelineMaxMinutes { return min(guide, dailyLimitMinutes) }
        return dailyLimitMinutes
    }

    /// Yatış saatinin gün içindeki dakikası (0-1439)
    var bedtimeMinuteOfDay: Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: bedtime)
        return (c.hour ?? 20) * 60 + (c.minute ?? 30)
    }
    
    init(
        name: String,
        birthDate: Date,
        gender: String,
        dailyLimitMinutes: Int = 30,
        temperament: TemperamentType = .balanced
    ) {
        self.id = UUID()
        self.name = name
        self.birthDate = birthDate
        self.gender = gender
        self.avatarName = "person.circle.fill"
        self.dailyLimitMinutes = dailyLimitMinutes
        self.bedtime = Calendar.current.date(from: DateComponents(hour: 20, minute: 30)) ?? Date()
        self.wakeTime = Calendar.current.date(from: DateComponents(hour: 7, minute: 0)) ?? Date()
        self.courses = []
        self.preferredContentTypes = []
        self.temperament = temperament
        self.createdAt = Date()
        self.updatedAt = Date()
        self.syncedAt = nil
    }
}

enum TemperamentType: String, CaseIterable, Codable {
    case easy = "Kolay/Uyumlu"
    case difficult = "Zor/Reaktif"
    case slowToWarmUp = "Isınması Gereken"
    case balanced = "Dengeli"
    case highEnergy = "Yüksek Enerjili"
    case sensitive = "Hassas"
    
    /// Ekranda gösterilen ad (kayıtlı değer `rawValue` değişmez)
    var displayName: String {
        switch self {
        case .easy: return "Kolay Uyum Sağlayan"
        case .difficult: return "Tepkileri Yoğun"
        case .slowToWarmUp: return "Isınması Zaman Alan"
        case .balanced: return "Dengeli"
        case .highEnergy: return "Enerjisi Yüksek"
        case .sensitive: return "Hassas"
        }
    }

    var description: String {
        switch self {
        case .easy: return "Yeni durumlara kolay uyum sağlar, rutinden hoşlanır"
        case .difficult: return "Değişikliklere zor alışır, tepkileri güçlü olabilir"
        case .slowToWarmUp: return "Yeni durumlarda çekingen, zamanla açılır"
        case .balanced: return "Tepkileri dengeli, uyum sağlar"
        case .highEnergy: return "Sürekli hareket eder, ilgisi yoğundur"
        case .sensitive: return "Uyaranlara hassas, ayrıntıları fark eder"
        }
    }
}

@Model
final class CourseSchedule {
    @Attribute(.unique) var id: UUID
    var name: String
    var dayOfWeek: Int // 1=Pazartesi ... 7=Pazar
    var startTime: Date
    var endTime: Date
    var location: String
    var travelTimeMinutes: Int
    var childId: UUID
    var isActive: Bool
    var createdAt: Date
    var syncedAt: Date?
    
    /// Kurs bitişi + eve dönüş yolu (alan: "Eve dönüş yolu")
    var estimatedReturnTime: Date {
        endTime.addingTimeInterval(TimeInterval(travelTimeMinutes * 60))
    }
    
    init(name: String, dayOfWeek: Int, startTime: Date, endTime: Date, location: String, travelTimeMinutes: Int, childId: UUID) {
        self.id = UUID()
        self.name = name
        self.dayOfWeek = dayOfWeek
        self.startTime = startTime
        self.endTime = endTime
        self.location = location
        self.travelTimeMinutes = travelTimeMinutes
        self.childId = childId
        self.isActive = true
        self.createdAt = Date()
        self.syncedAt = nil
    }
}

@Model
final class AnalysisReport {
    @Attribute(.unique) var id: UUID
    var childId: UUID
    var periodStart: Date
    var periodEnd: Date
    var reportType: ReportType
    var totalScreenTimeMinutes: Int
    var averageDailyMinutes: Double
    var contentBreakdown: [String: Int] // Category -> minutes
    var deviceBreakdown: [String: Int]
    var contextBreakdown: [String: Int]
    var coViewingRate: Double
    var averageSessionDuration: Double
    var riskDistribution: [String: Int] // RiskLevel -> count
    var sleepCorrelation: SleepCorrelationData?
    var academicInsights: [AcademicInsight]
    var recommendations: [Recommendation]
    var warnings: [Warning]
    var generatedAt: Date
    var syncedAt: Date?

    /// v1.2 ek rapor verileri (ekransız etkinlik, gelişim dengesi, karşılaştırma...). JSON: ReportExtras. Ad SABİT.
    var extrasJSON: String? = nil

    enum ReportType: String, Codable, CaseIterable {
        case daily = "Günlük"
        case threeDays = "3 Günlük"
        case weekly = "7 Günlük (Haftalık)"
        case biweekly = "15 Günlük"
        case monthly = "Aylık"
        
        var days: Int {
            switch self {
            case .daily: return 1
            case .threeDays: return 3
            case .weekly: return 7
            case .biweekly: return 15
            case .monthly: return 30
            }
        }

        /// Ekranda gösterilen ad (kayıtlı değer `rawValue` değişmez)
        var displayTitle: String {
            switch self {
            case .daily: return "Günlük"
            case .threeDays: return "3 Günlük"
            case .weekly: return "Haftalık"
            case .biweekly: return "15 Günlük"
            case .monthly: return "Aylık"
            }
        }

        /// Seçim düğmesindeki açıklama
        var periodDescription: String {
            switch self {
            case .daily: return "Bugün"
            default: return "Son \(days) gün"
            }
        }
    }

    /// Dönemdeki izleme sayısı
    var sessionCount: Int {
        riskDistribution.values.reduce(0, +)
    }
    
    init(
        childId: UUID,
        periodStart: Date,
        periodEnd: Date,
        reportType: ReportType
    ) {
        self.id = UUID()
        self.childId = childId
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.reportType = reportType
        self.totalScreenTimeMinutes = 0
        self.averageDailyMinutes = 0
        self.contentBreakdown = [:]
        self.deviceBreakdown = [:]
        self.contextBreakdown = [:]
        self.coViewingRate = 0
        self.averageSessionDuration = 0
        self.riskDistribution = [:]
        self.academicInsights = []
        self.recommendations = []
        self.warnings = []
        self.generatedAt = Date()
        self.syncedAt = nil
    }
}

struct SleepCorrelationData: Codable {
    var averageBedtime: Date
    var averageWakeTime: Date
    var averageSleepDurationMinutes: Int
    var screenTimeBeforeBedMinutes: Int
    var correlation: String // "Pozitif", "Negatif", "Yok"
    var notes: String
}

struct AcademicInsight: Codable, Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let evidenceLevel: AcademicFinding.EvidenceLevel
    let citation: String
    let relatedContentType: ContentCategory?
    let actionableAdvice: String
}

struct Recommendation: Codable, Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let priority: Priority
    let category: String
    let actionItems: [String]
    let evidenceBased: Bool
    let citation: String?
    
    enum Priority: String, Codable, CaseIterable {
        case critical = "Kritik"
        case high = "Yüksek"
        case medium = "Orta"
        case low = "Düşük"
    }
}

struct Warning: Codable, Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let severity: Severity
    let relatedSessions: [UUID]
    let academicBasis: String
    let suggestedAction: String
    
    enum Severity: String, Codable, CaseIterable {
        case info = "Bilgi"
        case warning = "Uyarı"
        case critical = "Kritik"
    }
}

@Model
final class DailyTip {
    @Attribute(.unique) var id: UUID
    var message: String
    var category: TipCategory
    var targetAgeRange: String
    var evidenceLevel: AcademicFinding.EvidenceLevel
    var citation: String
    var isRead: Bool
    var shownAt: Date?
    var priority: Int // 1-500
    var syncedAt: Date?
    
    enum TipCategory: String, CaseIterable, Codable {
        case sleep = "Uyku"
        case development = "Gelişim"
        case behavior = "Davranış"
        case content = "İçerik Seçimi"
        case coViewing = "Birlikte İzleme"
        case transition = "Geçiş Ritüelleri"
        case limits = "Sınır Koyma"
        case instrumentalUse = "Araç Olarak Kullanım"
        case siblingDynamics = "Kardeş Dinamikleri"
        case parentConsistency = "Ebeveyn Tutarlılığı"
        case digitalPacifier = "Dijital Emzik"
        case cognitiveDevelopment = "Bilişsel Gelişim"
        case emotionalRegulation = "Duygu Düzenleme"
        case physicalActivity = "Fiziksel Aktivite"
        case general = "Genel"
    }
    
    init(
        message: String,
        category: TipCategory,
        targetAgeRange: String = "4-6 yaş",
        evidenceLevel: AcademicFinding.EvidenceLevel = .moderate,
        citation: String,
        priority: Int
    ) {
        self.id = UUID()
        self.message = message
        self.category = category
        self.targetAgeRange = targetAgeRange
        self.evidenceLevel = evidenceLevel
        self.citation = citation
        self.isRead = false
        self.shownAt = nil
        self.priority = priority
        self.syncedAt = nil
    }
}

@Model
final class AppSettings {
    @Attribute(.unique) var id: UUID
    var notificationsEnabled: Bool
    var dailyReportTime: Date
    var weeklyReportDay: Int // 1=Pazartesi
    var language: String
    var themeMode: String
    var dataRetentionDays: Int
    var autoAnalysisEnabled: Bool
    var coViewingReminders: Bool
    var bedtimeWarnings: Bool
    var instrumentalUseWarnings: Bool
    var siblingConflictAlerts: Bool
    var createdAt: Date
    var updatedAt: Date
    var syncedAt: Date?
    
    init() {
        self.id = UUID()
        self.notificationsEnabled = true
        self.dailyReportTime = Calendar.current.date(from: DateComponents(hour: 21, minute: 0)) ?? Date()
        self.weeklyReportDay = 1
        self.language = "tr"
        self.themeMode = "system"
        self.dataRetentionDays = 365
        self.autoAnalysisEnabled = true
        self.coViewingReminders = true
        self.bedtimeWarnings = true
        self.instrumentalUseWarnings = true
        self.siblingConflictAlerts = true
        self.createdAt = Date()
        self.updatedAt = Date()
        self.syncedAt = nil
    }
}