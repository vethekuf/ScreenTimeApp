import Foundation
import SwiftData

/// AnalysisReport.extrasJSON içeriği. Eksik anahtarlar varsayılana düşer (ileriye dönük uyumlu).
/// Yeni alan eklerken: CodingKeys'e ekleyin ve init(from:) içinde decodeIfPresent kullanın.
struct ReportExtras: Codable, Equatable {
    var screenFreeMinutes: Int = 0
    var screenFreeActivityCount: Int = 0
    /// "Ekransız gün" sayılan gün sayısı
    var screenFreeDayCount: Int = 0
    /// En az bir kaydı (ekran, ekransız etkinlik ya da ekransız gün işareti) olan gün sayısı
    var recordedDayCount: Int = 0
    /// ScreenFreeCategory.rawValue -> dk
    var screenFreeByCategory: [String: Int] = [:]
    /// DevelopmentArea.rawValue -> dk
    var developmentBalance: [String: Int] = [:]
    var balanceSuggestion: String = ""
    /// Hemen önceki eşit uzunluktaki dönem
    var previousScreenMinutes: Int? = nil
    var previousScreenFreeMinutes: Int? = nil
    /// ScreenPlace.rawValue -> dk
    var placeMinutes: [String: Int] = [:]
    /// ScreenReason.rawValue -> kayıt sayısı
    var reasonCounts: [String: Int] = [:]
    var mealSessionCount: Int = 0
    var nearBedtimeSessionCount: Int = 0
    /// Dönemdeki takvim günü sayısı
    var periodDayCount: Int = 0
    /// Toplam ekran dk / kayıtlı gün sayısı (kayıtsız günler paydaya girmez)
    var averageScreenMinutesPerRecordedDay: Int = 0

    init() {}

    enum CodingKeys: String, CodingKey {
        case screenFreeMinutes, screenFreeActivityCount, screenFreeDayCount, recordedDayCount
        case screenFreeByCategory, developmentBalance, balanceSuggestion
        case previousScreenMinutes, previousScreenFreeMinutes
        case placeMinutes, reasonCounts, mealSessionCount, nearBedtimeSessionCount
        case periodDayCount, averageScreenMinutesPerRecordedDay
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        screenFreeMinutes = try c.decodeIfPresent(Int.self, forKey: .screenFreeMinutes) ?? 0
        screenFreeActivityCount = try c.decodeIfPresent(Int.self, forKey: .screenFreeActivityCount) ?? 0
        screenFreeDayCount = try c.decodeIfPresent(Int.self, forKey: .screenFreeDayCount) ?? 0
        recordedDayCount = try c.decodeIfPresent(Int.self, forKey: .recordedDayCount) ?? 0
        screenFreeByCategory = try c.decodeIfPresent([String: Int].self, forKey: .screenFreeByCategory) ?? [:]
        developmentBalance = try c.decodeIfPresent([String: Int].self, forKey: .developmentBalance) ?? [:]
        balanceSuggestion = try c.decodeIfPresent(String.self, forKey: .balanceSuggestion) ?? ""
        previousScreenMinutes = try c.decodeIfPresent(Int.self, forKey: .previousScreenMinutes)
        previousScreenFreeMinutes = try c.decodeIfPresent(Int.self, forKey: .previousScreenFreeMinutes)
        placeMinutes = try c.decodeIfPresent([String: Int].self, forKey: .placeMinutes) ?? [:]
        reasonCounts = try c.decodeIfPresent([String: Int].self, forKey: .reasonCounts) ?? [:]
        mealSessionCount = try c.decodeIfPresent(Int.self, forKey: .mealSessionCount) ?? 0
        nearBedtimeSessionCount = try c.decodeIfPresent(Int.self, forKey: .nearBedtimeSessionCount) ?? 0
        periodDayCount = try c.decodeIfPresent(Int.self, forKey: .periodDayCount) ?? 0
        averageScreenMinutesPerRecordedDay = try c.decodeIfPresent(Int.self, forKey: .averageScreenMinutesPerRecordedDay) ?? 0
    }
}

extension AnalysisReport {
    var extras: ReportExtras {
        get {
            guard let json = extrasJSON, let data = json.data(using: .utf8),
                  let value = try? JSONDecoder().decode(ReportExtras.self, from: data) else { return ReportExtras() }
            return value
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                extrasJSON = String(data: data, encoding: .utf8)
            }
        }
    }

    /// Önizleme raporu hiç insert edilmediği için context'i yoktur.
    var isPersisted: Bool { modelContext != nil }
}
