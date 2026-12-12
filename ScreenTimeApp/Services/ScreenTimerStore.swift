import Foundation
import UserNotifications

/// Uygulama içi izleme sayacı. Çocuk başına en fazla 1 sayaç.
/// Kalıcılık: UserDefaults "timer.running" = JSON [çocukUUID: başlangıç (timeIntervalSince1970)];
/// uygulama kapansa da sayaç sürer.
@MainActor
final class ScreenTimerStore: ObservableObject {
    static let shared = ScreenTimerStore()

    static let storageKey = "timer.running"
    /// Bu kadar dakika sonra (izin varsa) "Sayaç hâlâ açık" bildirimi
    static let reminderMinutes = 30
    /// Bundan kısa sayaç kayıt oluşturmaz
    static let minimumSeconds: TimeInterval = 60

    @Published private(set) var running: [UUID: Date] = [:]

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.running = Self.load(from: defaults)
    }

    func isRunning(childId: UUID) -> Bool {
        running[childId] != nil
    }

    func startedAt(childId: UUID) -> Date? {
        running[childId]
    }

    /// Zaten çalışıyorsa bir şey yapmaz.
    func start(childId: UUID, childName: String? = nil) {
        guard running[childId] == nil else { return }
        let now = Date()
        running[childId] = now
        save()
        scheduleReminder(childId: childId, childName: childName, startedAt: now)
    }

    /// Durdurur ve formu doldurmak için aralığı döner. Süre 60 sn'den kısaysa nil (kayıt oluşturulmaz).
    /// Çalışmıyorsa nil.
    func stop(childId: UUID) -> (start: Date, end: Date)? {
        guard let start = running[childId] else { return nil }
        running[childId] = nil
        save()
        cancelReminder(childId: childId)
        let end = Date()
        guard end.timeIntervalSince(start) >= Self.minimumSeconds else { return nil }
        return (start, end)
    }

    func cancel(childId: UUID) {
        guard running[childId] != nil else { return }
        running[childId] = nil
        save()
        cancelReminder(childId: childId)
    }

    /// Silinen çocukların sayaçlarını temizler.
    func removeAll(except childIds: Set<UUID>) {
        let stale = running.keys.filter { !childIds.contains($0) }
        guard !stale.isEmpty else { return }
        for id in stale {
            running[id] = nil
            cancelReminder(childId: id)
        }
        save()
    }

    // MARK: - Kalıcılık

    private static func load(from defaults: UserDefaults) -> [UUID: Date] {
        guard let text = defaults.string(forKey: storageKey),
              let data = text.data(using: .utf8),
              let raw = try? JSONDecoder().decode([String: Double].self, from: data) else { return [:] }
        var result: [UUID: Date] = [:]
        for (key, value) in raw {
            if let id = UUID(uuidString: key) {
                result[id] = Date(timeIntervalSince1970: value)
            }
        }
        return result
    }

    private func save() {
        if running.isEmpty {
            defaults.removeObject(forKey: Self.storageKey)
            return
        }
        var raw: [String: Double] = [:]
        for (id, date) in running {
            raw[id.uuidString] = date.timeIntervalSince1970
        }
        if let data = try? JSONEncoder().encode(raw), let text = String(data: data, encoding: .utf8) {
            defaults.set(text, forKey: Self.storageKey)
        }
    }

    // MARK: - Bildirim (isteğe bağlı; izin yoksa sessizce kurulmaz)

    private func scheduleReminder(childId: UUID, childName: String?, startedAt: Date) {
        let enabled = defaults.object(forKey: AppSettingsManager.Keys.notificationsEnabled) as? Bool ?? true
        guard enabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Sayaç \(Self.reminderMinutes) dakikadır açık"
        if let childName, !childName.isEmpty {
            content.body = "\(childName) için izleme bitti mi? Bitti ise sayacı durdurup kaydedebilirsiniz."
        } else {
            content.body = "İzleme bitti mi? Bitti ise sayacı durdurup kaydedebilirsiniz."
        }
        content.sound = .default
        content.userInfo = [NotificationID.Key.route: NotificationID.Route.home]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(Self.reminderMinutes * 60), repeats: false)
        let request = UNNotificationRequest(identifier: NotificationID.timer(childId), content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("Sayaç bildirimi kurulamadı: \(error)") }
        }
    }

    private func cancelReminder(childId: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [NotificationID.timer(childId)])
    }
}
