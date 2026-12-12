import Foundation
import UserNotifications
import SwiftUI
import SwiftData

/// Bildirim tercihleri (Ayarlar ekranındaki anahtarlar)
struct NotificationPreferences {
    var enabled: Bool
    var dailySummary: Bool
    var weeklySummary: Bool
    var morningTip: Bool
    var bedtime: Bool
    /// Akşam kayıt hatırlatması (o gün hiç kayıt yoksa)
    var eveningCheck: Bool = true
    /// Akşam hatırlatmasının günün dakikası olarak saati (varsayılan 20:30)
    var eveningMinute: Int = 20 * 60 + 30
    /// Aile Medya Planı ekransız zaman hatırlatmaları
    var mediaPlan: Bool = true

    /// Ayarlar ekranı dışından (ör. kayıt eklendiğinde) cihazdaki kayıtlı tercihleri okur.
    static func fromDefaults(_ defaults: UserDefaults = .standard) -> NotificationPreferences {
        func bool(_ key: String) -> Bool { defaults.object(forKey: key) as? Bool ?? true }
        let minute = defaults.object(forKey: AppSettingsManager.Keys.eveningMinute) as? Int ?? (20 * 60 + 30)
        return NotificationPreferences(
            enabled: bool(AppSettingsManager.Keys.notificationsEnabled),
            dailySummary: bool(AppSettingsManager.Keys.dailySummary),
            weeklySummary: bool(AppSettingsManager.Keys.weeklySummary),
            morningTip: bool(AppSettingsManager.Keys.morningTip),
            bedtime: bool(AppSettingsManager.Keys.bedtime),
            eveningCheck: bool(AppSettingsManager.Keys.eveningCheck),
            eveningMinute: min(max(minute, 0), 1439),
            mediaPlan: bool(AppSettingsManager.Keys.mediaPlan)
        )
    }
}

/// Uygulamanın kurduğu yerel bildirimler. Hepsi bu cihazda oluşturulur; internete bir şey gönderilmez.
@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    /// Telefonun bildirim izni durumu (Ayarlar'da gösterilir)
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    /// Akşam hatırlatması için planlanan gün sayısı (bugün dahil)
    private let eveningDaysAhead = 7

    private init() {}

    // MARK: - Kategoriler

    /// Uygulama açılışında bir kez çağrılır (test modunda çağrılmaz).
    nonisolated static func registerCategories() {
        let addRecord = UNNotificationAction(identifier: NotificationID.Action.addRecord,
                                             title: "Kayıt ekle",
                                             options: [.foreground])
        let markFree = UNNotificationAction(identifier: NotificationID.Action.markScreenFree,
                                            title: "Ekransız gündü 🌱",
                                            options: [.foreground])
        let evening = UNNotificationCategory(identifier: NotificationID.Category.eveningCheck,
                                             actions: [addRecord, markFree],
                                             intentIdentifiers: [],
                                             options: [])
        UNUserNotificationCenter.current().setNotificationCategories([evening])
    }

    // MARK: - İzin

    /// İzin daha önce sorulmadıysa sorar, sonra durumu günceller.
    func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        }
        await refreshAuthorizationStatus()
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorized || authorizationStatus == .provisional || authorizationStatus == .ephemeral
    }

    // MARK: - Planlama

    /// Uygulamanın yönettiği bekleyen bildirimleri siler ve tercihlere göre yeniden kurar.
    /// Sayaç bildirimleri (timer_) silinmez. `context` verilirse akşam ve medya planı hatırlatmaları da kurulur.
    func rescheduleAll(preferences: NotificationPreferences, children: [ChildProfile],
                       context: ModelContext? = nil) async {
        await removePending { NotificationID.isManaged($0) }
        await refreshAuthorizationStatus()
        guard preferences.enabled, isAuthorized else { return }

        if preferences.dailySummary {
            add(id: NotificationID.dailyReport,
                title: "Günün Ekran Özeti",
                body: "Bugünkü ekran süresi özetini görmek için dokunun.",
                route: NotificationID.Route.daily,
                hour: 21, minute: 0)
        }
        if preferences.weeklySummary {
            add(id: NotificationID.weeklyReport,
                title: "Haftalık Ekran Özeti",
                body: "Son 7 günün özetini ve önerileri görmek için dokunun.",
                route: NotificationID.Route.weekly,
                weekday: 1, hour: 20, minute: 0) // 1 = Pazar
        }
        if preferences.morningTip {
            add(id: NotificationID.dailyTip,
                title: "Günün Bilgisi",
                body: "Çocuklar ve ekran kullanımı hakkında kaynaklı kısa bir bilgi sizi bekliyor.",
                route: NotificationID.Route.tip,
                hour: 9, minute: 0)
        }
        if preferences.bedtime {
            for child in children {
                let warnAt = (child.bedtimeMinuteOfDay - 30 + 1440) % 1440
                add(id: NotificationID.bedtime(child.id),
                    title: "\(child.name): yatış saatine 30 dakika",
                    body: "Ekranları kapatıp kitap veya sakin bir oyunla güne veda etme zamanı.",
                    route: NotificationID.Route.home,
                    hour: warnAt / 60, minute: warnAt % 60)
            }
        }
        if let context {
            scheduleEveningChecks(preferences: preferences, children: children, context: context)
            scheduleMediaPlanReminders(preferences: preferences, context: context)
        }
    }

    /// Kayıt eklendi / silindi / plan değişti: yalnızca akşam ve medya planı hatırlatmalarını yeniden kurar.
    /// Kayıt değiştiren her ekran bunu çağırır.
    func dataDidChange(in context: ModelContext) async {
        await removePending { $0.hasPrefix(NotificationID.eveningPrefix) || $0.hasPrefix(NotificationID.mediaPlanPrefix) }
        await refreshAuthorizationStatus()
        let preferences = NotificationPreferences.fromDefaults()
        guard preferences.enabled, isAuthorized else { return }
        let children = (try? context.fetch(FetchDescriptor<ChildProfile>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        scheduleEveningChecks(preferences: preferences, children: children, context: context)
        scheduleMediaPlanReminders(preferences: preferences, context: context)
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    // MARK: - Akşam hatırlatması

    /// Önümüzdeki günler için, o gün hiç kaydı olmayan çocuklara günde en fazla bir bildirim kurar.
    private func scheduleEveningChecks(preferences: NotificationPreferences, children: [ChildProfile],
                                       context: ModelContext) {
        guard preferences.eveningCheck, !children.isEmpty else { return }
        let calendar = Calendar.current
        let now = Date()
        let today = calendar.startOfDay(for: now)
        guard let rangeEnd = calendar.date(byAdding: .day, value: eveningDaysAhead, to: today),
              let rangeStart = calendar.date(byAdding: .day, value: -1, to: today) else { return }

        let sessions = (try? context.fetch(FetchDescriptor<ScreenSession>(
            predicate: #Predicate<ScreenSession> { $0.endTime >= rangeStart && $0.startTime < rangeEnd }))) ?? []
        let activities = (try? context.fetch(FetchDescriptor<ScreenFreeActivity>(
            predicate: #Predicate<ScreenFreeActivity> { $0.startTime >= rangeStart && $0.startTime < rangeEnd }))) ?? []
        let marks = (try? context.fetch(FetchDescriptor<ScreenFreeDayMark>(
            predicate: #Predicate<ScreenFreeDayMark> { $0.day >= rangeStart && $0.day < rangeEnd }))) ?? []

        for offset in 0..<eveningDaysAhead {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let missing = children.filter { child in
                !DaySummaryService.summary(day: day, childId: child.id, sessions: sessions,
                                           activities: activities, marks: marks,
                                           ageMonths: child.ageInMonths, calendar: calendar).hasAnyRecord
            }
            guard !missing.isEmpty else { continue }

            var minuteOfDay = preferences.eveningMinute
            for child in missing {
                let beforeBed = child.bedtimeMinuteOfDay - 30
                if beforeBed >= 18 * 60 && beforeBed < minuteOfDay {
                    minuteOfDay = beforeBed
                }
            }
            guard let fireDate = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60,
                                               second: 0, of: day),
                  fireDate > now else { continue }

            let names = Self.joinedNames(missing.map { $0.name })
            let content = UNMutableNotificationContent()
            if missing.count == 1 {
                content.title = "Bugünün kaydı eksik görünüyor"
                content.body = names + " için bugün henüz kayıt yok. Ekransız bir gün müydü?"
            } else {
                content.title = "Bugünün kayıtları eksik görünüyor"
                content.body = names + " için bugün henüz kayıt yok."
            }
            content.sound = .default
            content.categoryIdentifier = NotificationID.Category.eveningCheck
            content.threadIdentifier = "evening"
            content.userInfo = [
                NotificationID.Key.route: NotificationID.Route.evening,
                NotificationID.Key.childIds: missing.map { $0.id.uuidString }.joined(separator: ",")
            ]

            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let id = NotificationID.evening(day: day, calendar: calendar)
            let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request) { error in
                if let error { print("Akşam hatırlatması kurulamadı (\(id)): \(error)") }
            }
        }
    }

    /// "Ada", "Ada ve Can", "Ada, Can ve Ece"
    static func joinedNames(_ names: [String]) -> String {
        guard let last = names.last else { return "" }
        if names.count == 1 { return last }
        return names.dropLast().joined(separator: ", ") + " ve " + last
    }

    // MARK: - Aile Medya Planı

    private func scheduleMediaPlanReminders(preferences: NotificationPreferences, context: ModelContext) {
        guard preferences.mediaPlan else { return }
        let plans = (try? context.fetch(FetchDescriptor<MediaPlan>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        guard let plan = plans.first, plan.remindersEnabled else { return }

        for window in plan.quietWindows.filter({ $0.remind }).prefix(6) {
            let minuteOfDay = min(max(window.startMinute, 0), 1439)
            let label = window.label.trimmingCharacters(in: .whitespacesAndNewlines)
            let title = label.isEmpty ? "Ekransız zaman 🌿" : "Ekransız zaman: " + label + " 🌿"
            let body = "Ailece belirlediğiniz ekransız zaman başladı."
            if window.weekdays.isEmpty {
                add(id: NotificationID.mediaPlan(windowId: window.id, weekday: nil),
                    title: title, body: body, route: NotificationID.Route.mediaPlan,
                    hour: minuteOfDay / 60, minute: minuteOfDay % 60)
            } else {
                for weekday in Set(window.weekdays).sorted() where (1...7).contains(weekday) {
                    add(id: NotificationID.mediaPlan(windowId: window.id, weekday: weekday),
                        title: title, body: body, route: NotificationID.Route.mediaPlan,
                        weekday: weekday, hour: minuteOfDay / 60, minute: minuteOfDay % 60)
                }
            }
        }
    }

    // MARK: - Yardımcılar

    private func removePending(where shouldRemove: @escaping (String) -> Bool) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map { $0.identifier }.filter(shouldRemove)
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private func add(id: String, title: String, body: String, route: String,
                     weekday: Int? = nil, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = [NotificationID.Key.route: route]

        var components = DateComponents()
        components.weekday = weekday
        components.hour = hour
        components.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("Bildirim kurulamadı (\(id)): \(error)") }
        }
    }
}

/// Bildirime dokunulduğunda ilgili ekranı açar; uygulama açıkken gelen bildirimi de gösterir.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        let route = info[NotificationID.Key.route] as? String ?? NotificationID.Route.home
        let idsText = info[NotificationID.Key.childIds] as? String ?? ""
        let childIds = idsText.split(separator: ",").compactMap { UUID(uuidString: String($0)) }
        let action = response.actionIdentifier
        Task { @MainActor in
            AppRouter.shared.handleNotificationAction(action, route: route, childIds: childIds)
        }
        completionHandler()
    }
}
