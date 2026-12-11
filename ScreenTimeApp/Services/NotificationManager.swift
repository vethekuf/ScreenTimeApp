import Foundation
import UserNotifications
import SwiftUI

/// Bildirim tercihleri (Ayarlar ekranındaki anahtarlar)
struct NotificationPreferences {
    var enabled: Bool
    var dailySummary: Bool
    var weeklySummary: Bool
    var morningTip: Bool
    var bedtime: Bool
}

/// Uygulamanın kurduğu yerel bildirimler. Hepsi bu cihazda oluşturulur; internete bir şey gönderilmez.
@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    /// Telefonun bildirim izni durumu (Ayarlar'da gösterilir)
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private init() {}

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

    /// Bekleyen tüm bildirimleri siler ve tercihlere göre yeniden kurar.
    func rescheduleAll(preferences: NotificationPreferences, children: [ChildProfile]) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        await refreshAuthorizationStatus()
        guard preferences.enabled, isAuthorized else { return }

        if preferences.dailySummary {
            add(id: "daily_report",
                title: "Günün Ekran Özeti",
                body: "Bugünkü ekran süresi özetini görmek için dokunun.",
                route: "daily",
                hour: 21, minute: 0)
        }
        if preferences.weeklySummary {
            add(id: "weekly_report",
                title: "Haftalık Ekran Özeti",
                body: "Son 7 günün özetini ve önerileri görmek için dokunun.",
                route: "weekly",
                weekday: 1, hour: 20, minute: 0) // 1 = Pazar
        }
        if preferences.morningTip {
            add(id: "daily_tip",
                title: "Günün Bilgisi",
                body: "Çocuklar ve ekran kullanımı hakkında kaynaklı kısa bir bilgi sizi bekliyor.",
                route: "tip",
                hour: 9, minute: 0)
        }
        if preferences.bedtime {
            for child in children {
                let warnAt = (child.bedtimeMinuteOfDay - 30 + 1440) % 1440
                add(id: "bedtime_\(child.id.uuidString)",
                    title: "\(child.name): yatış saatine 30 dakika",
                    body: "Ekranları kapatıp kitap veya sakin bir oyunla güne veda etme zamanı.",
                    route: "home",
                    hour: warnAt / 60, minute: warnAt % 60)
            }
        }
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    private func add(id: String, title: String, body: String, route: String,
                     weekday: Int? = nil, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = ["route": route]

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
        let route = response.notification.request.content.userInfo["route"] as? String ?? "home"
        Task { @MainActor in
            AppRouter.shared.handleNotificationRoute(route)
        }
        completionHandler()
    }
}
