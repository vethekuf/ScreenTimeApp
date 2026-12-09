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
        self.durationMinutes = Int(endTime.timeIntervalSince(startTime) / 60)
        self.contentCategory = contentCategory
        self.specificContent = specificContent
        self.deviceType = deviceType
        self.context = context
        self.coViewing = coViewing
        self.parentNotes = parentNotes
        self.contentRating = nil
        self.academicFlags = []
        self.wasManualEntry = wasManualEntry
        self.createdAt = Date()
        self.updatedAt = Date()
        self.syncedAt = nil
    }
    
    var isHistoricalEntry: Bool {
        startTime < Date().addingTimeInterval(-300) // 5 dakikadan eski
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
    
    var riskLevel: RiskLevel {
        var baseRisk = contentCategory.riskLevel
        
        // Co-viewing riski azaltır
        if coViewing && baseRisk != .low {
            switch baseRisk {
            case .high: return .medium
            case .medium: return .low
            default: return .low
            }
        }
        
        // Context riskini ekle
        if context.riskLevel == .high {
            switch baseRisk {
            case .low: return .medium
            case .medium: return .high
            case .high: return .high
            default: return .high
            }
        }
        
        return baseRisk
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
        Calendar.current.dateComponents([.year], from: birthDate, to: Date()).year ?? 0
    }
    
    var ageInMonths: Int {
        Calendar.current.dateComponents([.month], from: birthDate, to: Date()).month ?? 0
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
    
    var description: String {
        switch self {
        case .easy: return "Yeni durumlara kolay uyum sağlar, rutinden hoşlanır"
        case .difficult: return "Değişimlere direnc gösterir, yoğun tepkiler verir"
        case .slowToWarmUp: return "Yeni durumlarda çekingen, zamanla ısınır"
        case .balanced: return "Dengeli reaksiyonlar, uyum sağlar"
        case .highEnergy: return "Sürekli hareket eder, yoğun ilgi alanları"
        case .sensitive: return "Uyarılmalara hassas, detayları fark eder"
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
    
    static let defaultSettings = AppSettings()
    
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