import Foundation

/// Yerel bildirim kimlikleri, rotaları, kategori ve eylem adları için tek kaynak.
/// `rescheduleAll` yalnızca `managedPrefixes` ile başlayan bekleyen bildirimleri siler.
enum NotificationID {
    /// Eski kurulumlarda bekleyen istekler bu adlarla durur: DEĞİŞTİRMEYİN.
    static let dailyReport = "daily_report"
    static let weeklyReport = "weekly_report"
    static let dailyTip = "daily_tip"

    static let bedtimePrefix = "bedtime_"
    static func bedtime(_ childId: UUID) -> String { bedtimePrefix + childId.uuidString }

    /// Akşam kayıt hatırlatması: günde en fazla 1
    static let eveningPrefix = "evening_log_"
    static func evening(day: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: day)
        let y = c.year ?? 0
        let m = c.month ?? 0
        let d = c.day ?? 0
        let text = String(y) + (m < 10 ? "0" : "") + String(m) + (d < 10 ? "0" : "") + String(d)
        return eveningPrefix + text
    }

    /// Aile Medya Planı ekransız zaman hatırlatmaları
    static let mediaPlanPrefix = "mediaplan_"
    static func mediaPlan(windowId: UUID, weekday: Int?) -> String {
        let suffix: String
        if let weekday { suffix = String(weekday) } else { suffix = "all" }
        return mediaPlanPrefix + windowId.uuidString + "_" + suffix
    }

    /// İzleme sayacı bildirimi. Yeniden planlamada SİLİNMEZ (yönetilen önek değil).
    static let timerPrefix = "timer_"
    static func timer(_ childId: UUID) -> String { timerPrefix + childId.uuidString }

    /// rescheduleAll'un silip yeniden kurduğu bildirimler
    static let managedPrefixes: [String] = [dailyReport, weeklyReport, dailyTip, bedtimePrefix, eveningPrefix, mediaPlanPrefix]

    static func isManaged(_ identifier: String) -> Bool {
        managedPrefixes.contains { identifier.hasPrefix($0) }
    }

    /// userInfo["route"] değerleri
    enum Route {
        static let daily = "daily"
        static let weekly = "weekly"
        static let tip = "tip"
        static let home = "home"
        static let evening = "evening"
        static let mediaPlan = "mediaPlan"
    }

    enum Category {
        static let eveningCheck = "EVENING_CHECK"
    }

    enum Action {
        static let addRecord = "ADD_RECORD"
        static let markScreenFree = "MARK_SCREEN_FREE"
    }

    /// userInfo anahtarları
    enum Key {
        static let route = "route"
        /// Virgülle ayrılmış çocuk UUID'leri
        static let childIds = "childIds"
    }
}
