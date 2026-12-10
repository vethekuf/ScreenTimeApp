import Foundation
import UserNotifications
import SwiftUI
import SwiftData

@MainActor
class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    
    private var modelContext: ModelContext?
    
    private init() {}
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("Notification permission granted")
                Task { @MainActor in
                    self.setupNotificationCategories()
                }
            } else if let error = error {
                print("Notification permission error: \(error)")
            }
        }
    }
    
    private func setupNotificationCategories() {
        let viewScheduleAction = UNNotificationAction(
            identifier: "VIEW_SCHEDULE",
            title: "Programı Gör",
            options: [.foreground]
        )
        
        let remindLaterAction = UNNotificationAction(
            identifier: "REMIND_LATER",
            title: "15 dk Sonra Hatırlat",
            options: []
        )
        
        let dismissAction = UNNotificationAction(
            identifier: "DISMISS",
            title: "Tamam",
            options: [.destructive]
        )
        
        let siblingCategory = UNNotificationCategory(
            identifier: "SIBLING_REMINDER",
            actions: [viewScheduleAction, remindLaterAction, dismissAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        
        let dailyReportCategory = UNNotificationCategory(
            identifier: "DAILY_REPORT",
            actions: [viewScheduleAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )
        
        let weeklyReportCategory = UNNotificationCategory(
            identifier: "WEEKLY_REPORT",
            actions: [viewScheduleAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )
        
        let bedtimeCategory = UNNotificationCategory(
            identifier: "BEDTIME_WARNING",
            actions: [dismissAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        
        let instrumentalCategory = UNNotificationCategory(
            identifier: "INSTRUMENTAL_USE",
            actions: [remindLaterAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )
        
        let dailyTipCategory = UNNotificationCategory(
            identifier: "DAILY_TIP",
            actions: [viewScheduleAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )
        
        UNUserNotificationCenter.current().setNotificationCategories([
            siblingCategory,
            dailyReportCategory,
            weeklyReportCategory,
            bedtimeCategory,
            instrumentalCategory,
            dailyTipCategory
        ])
    }
    
    func scheduleDailyReport() {
        let content = UNMutableNotificationContent()
        content.title = "📊 Günlük Ekran Raporu"
        content.body = "Bugünkü ekran kullanımı özeti hazır. Açarak detayları gör."
        content.sound = .default
        content.categoryIdentifier = "DAILY_REPORT"
        
        var dateComponents = DateComponents()
        dateComponents.hour = 21
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "daily_report", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Daily report notification error: \(error)")
            }
        }
    }
    
    func scheduleWeeklyReport() {
        let content = UNMutableNotificationContent()
        content.title = "📈 Haftalık Ekran Analizi"
        content.body = "Bu haftaki ekran kullanım trendleri ve öneriler hazır. Raporu görmek için dokunun."
        content.sound = .default
        content.categoryIdentifier = "WEEKLY_REPORT"
        
        var dateComponents = DateComponents()
        dateComponents.weekday = 1 // Sunday
        dateComponents.hour = 20
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "weekly_report", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Weekly report notification error: \(error)")
            }
        }
    }
    
    func scheduleDailyTip() {
        let content = UNMutableNotificationContent()
        content.title = "💡 Günlük İpucu"
        content.body = "Bugünün bilimsel ipucu hazır. Uygulamayı açarak okuyabilirsiniz."
        content.sound = .default
        content.categoryIdentifier = "DAILY_TIP"
        
        var dateComponents = DateComponents()
        dateComponents.hour = 9
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "daily_tip", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Daily tip notification error: \(error)")
            }
        }
    }
    
    func scheduleBedtimeWarning(childName: String, bedtime: Date, minutesBefore: Int = 60) {
        let content = UNMutableNotificationContent()
        content.title = "🌙 \(childName) için yatış süresi yaklaşıyor"
        content.body = "\(minutesBefore) dakika sonra yatış vakti. Ekranları kapatma zamanı."
        content.sound = .default
        content.categoryIdentifier = "BEDTIME_WARNING"
        
        let calendar = Calendar.current
        let bedtimeComponents = calendar.dateComponents([.hour, .minute], from: bedtime)
        var triggerComponents = DateComponents()
        triggerComponents.hour = bedtimeComponents.hour
        triggerComponents.minute = bedtimeComponents.minute
        triggerComponents.minute = (bedtimeComponents.minute ?? 0) - minutesBefore
        
        // Adjust hour if minutes go negative
        if (triggerComponents.minute ?? 0) < 0 {
            triggerComponents.minute! += 60
            triggerComponents.hour = (bedtimeComponents.hour ?? 0) - 1
        }
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "bedtime_warning_\(childName)", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Bedtime warning notification error: \(error)")
            }
        }
    }
    
    func scheduleInstrumentalUseWarning(childName: String, durationMinutes: Int = 20) {
        let content = UNMutableNotificationContent()
        content.title = "⏱️ Ekran süresi doldu"
        content.body = "\(childName) \(durationMinutes) dakikadır ekran başında. Söylediğiniz süre doldu; birlikte bir sonraki etkinliğe geçme zamanı."
        content.sound = .default
        content.categoryIdentifier = "INSTRUMENTAL_USE"
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(durationMinutes * 60), repeats: false)
        let request = UNNotificationRequest(identifier: "instrumental_use_\(childName)", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Instrumental use warning notification error: \(error)")
            }
        }
    }
    
    // MARK: - Sibling Conflict Alert (Full Implementation)
    
    /// Schedule sibling conflict alert based on child's course schedule and typical conflict times
    /// - Parameter child: ChildProfile containing course times and sibling info
    func scheduleSiblingConflictAlert(for child: ChildProfile) {
        // Cancel existing sibling reminders for this child
        cancelNotification(identifier: "sibling_conflict_reminder_\(child.id)")
        cancelNotification(identifier: "sibling_conflict_reminder_morning_\(child.id)")
        cancelNotification(identifier: "sibling_conflict_reminder_afternoon_\(child.id)")
        cancelNotification(identifier: "sibling_conflict_reminder_evening_\(child.id)")
        
        let content = UNMutableNotificationContent()
        content.title = "👶 Kardeş Sırası Hatırlatması"
        content.body = buildSiblingReminderBody(for: child)
        content.sound = .default
        content.categoryIdentifier = "SIBLING_REMINDER"
        content.userInfo = ["childId": child.id.uuidString, "childName": child.name]
        
        // Get smart schedule times based on child's courses
        let scheduleTimes = calculateSmartSiblingAlertTimes(for: child)
        
        for (index, time) in scheduleTimes.enumerated() {
            var dateComponents = DateComponents()
            dateComponents.hour = time.hour
            dateComponents.minute = time.minute
            
            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            let identifier = "sibling_conflict_reminder_\(index == 0 ? "" : "\(index)_")\(child.id)"
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            
            UNUserNotificationCenter.current().add(request) { error in
                if let error = error {
                    print("Sibling conflict reminder notification error: \(error)")
                } else {
                    print("Scheduled sibling conflict alert for \(child.name) at \(time.hour):\(String(format: "%02d", time.minute))")
                }
            }
        }
    }
    
    /// Build personalized reminder body based on child's profile
    private func buildSiblingReminderBody(for child: ChildProfile) -> String {
        var body = "Profil değiştirme ritüelini unutmayın: 'Profil kilidi aç → Seç → Başla → Bitir → Kilitle → Sıra kardeşte'"
        
        if let sibling = siblings(of: child).first {
            body += "\n\n\(sibling.name) de bekliyor."
        }

        // Add course info if available
        let courses = child.courses
        if !courses.isEmpty {
            let nextCourse = courses
                .filter { $0.endTime > Date() }
                .sorted { $0.startTime < $1.startTime }
                .first
            
            if let course = nextCourse {
                let formatter = DateFormatter()
                formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "tr_TR")
                body += "\n\n📅 Sonraki kurs: \(course.name), saat \(formatter.string(from: course.startTime))"
            }
        }
        
        return body
    }
    
    /// Calculate smart alert times based on child's course schedule and typical conflict windows
    private func calculateSmartSiblingAlertTimes(for child: ChildProfile) -> [(hour: Int, minute: Int)] {
        var times: [(hour: Int, minute: Int)] = []
        
        // Default typical conflict times
        let defaultTimes = [
            (hour: 7, minute: 30),   // Morning rush / before school
            (hour: 12, minute: 30),  // Lunch / after school
            (hour: 15, minute: 30),  // After school activities
            (hour: 17, minute: 30),  // Before dinner - prime conflict time
            (hour: 19, minute: 0),   // Evening wind-down
        ]
        
        // If child has scheduled courses, use those to determine conflict windows
        let courses = child.courses
        if !courses.isEmpty {
            let calendar = Calendar.current
            let now = Date()
            
            // Get today's courses
            let todayCourses = courses.filter { course in
                calendar.isDate(course.startTime, inSameDayAs: now)
            }
            
            // Add alerts 30 minutes before each course ends (transition time)
            for course in todayCourses {
                let alertTime = calendar.date(byAdding: .minute, value: -30, to: course.endTime) ?? course.endTime
                let components = calendar.dateComponents([.hour, .minute], from: alertTime)
                if let hour = components.hour, let minute = components.minute {
                    times.append((hour: hour, minute: minute))
                }
            }
            
            // Add alert 15 minutes after each course starts (settling in time)
            for course in todayCourses {
                let alertTime = calendar.date(byAdding: .minute, value: 15, to: course.startTime) ?? course.startTime
                let components = calendar.dateComponents([.hour, .minute], from: alertTime)
                if let hour = components.hour, let minute = components.minute {
                    times.append((hour: hour, minute: minute))
                }
            }
        }
        
        // If no course-based times, use defaults
        if times.isEmpty {
            times = defaultTimes
        }
        
        // Deduplicate and sort
        let uniqueTimes = Array(Set(times.map { "\($0.hour):\($0.minute)" }))
            .compactMap { str -> (hour: Int, minute: Int)? in
                let parts = str.split(separator: ":")
                guard parts.count == 2,
                      let hour = Int(parts[0]),
                      let minute = Int(parts[1]) else { return nil }
                return (hour: hour, minute: minute)
            }
            .sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
        
        // Limit to max 5 notifications per day to avoid spam
        return Array(uniqueTimes.prefix(5))
    }
    
    /// Schedule sibling conflict alerts for all children with siblings
    func scheduleAllSiblingConflictAlerts(children: [ChildProfile]) {
        // Kardeş hatırlatması yalnızca birden fazla çocuk varsa anlamlıdır
        guard children.count > 1 else { return }
        for child in children {
            scheduleSiblingConflictAlert(for: child)
        }
    }

    /// Aynı ailedeki diğer çocuk profilleri (kardeşler)
    private func siblings(of child: ChildProfile) -> [ChildProfile] {
        guard let context = modelContext else { return [] }
        let all = (try? context.fetch(FetchDescriptor<ChildProfile>())) ?? []
        return all.filter { $0.id != child.id }
    }
    
    /// Handle notification action responses
    func handleNotificationAction(identifier: String, response: UNNotificationResponse) {
        switch response.actionIdentifier {
        case "VIEW_SCHEDULE":
            // Navigate to schedule view - would need router/coordinator
            print("VIEW_SCHEDULE tapped for \(response.notification.request.identifier)")
            NotificationCenter.default.post(
                name: .navigateToSchedule,
                object: nil,
                userInfo: response.notification.request.content.userInfo
            )
            
        case "REMIND_LATER":
            // Reschedule for 15 minutes later
            if let childIdStr = response.notification.request.content.userInfo["childId"] as? String,
               let childId = UUID(uuidString: childIdStr),
               let context = modelContext {
                let descriptor = FetchDescriptor<ChildProfile>(
                    predicate: #Predicate { $0.id == childId }
                )
                if let child = try? context.fetch(descriptor).first {
                    scheduleReminderIn15Minutes(for: child)
                }
            }
            
        case "DISMISS":
            print("Notification dismissed")
            
        default:
            break
        }
    }
    
    private func scheduleReminderIn15Minutes(for child: ChildProfile) {
        let content = UNMutableNotificationContent()
        content.title = "👶 Kardeş Sırası Hatırlatması (Tekrar)"
        content.body = buildSiblingReminderBody(for: child)
        content.sound = .default
        content.categoryIdentifier = "SIBLING_REMINDER"
        content.userInfo = ["childId": child.id.uuidString, "childName": child.name]
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 15 * 60, repeats: false)
        let request = UNNotificationRequest(
            identifier: "sibling_conflict_reminder_later_\(child.id)_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Remind later notification error: \(error)")
            }
        }
    }
    
    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
    
    func cancelNotification(identifier: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
    
    func cancelNotifications(for child: ChildProfile) {
        let identifiers = [
            "sibling_conflict_reminder_\(child.id)",
            "sibling_conflict_reminder_morning_\(child.id)",
            "sibling_conflict_reminder_afternoon_\(child.id)",
            "sibling_conflict_reminder_evening_\(child.id)",
            "bedtime_warning_\(child.name)",
            "instrumental_use_\(child.name)"
        ]
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
    
    func getPendingNotifications() async -> [UNNotificationRequest] {
        return await UNUserNotificationCenter.current().pendingNotificationRequests()
    }
}

// MARK: - Notification Names
extension Notification.Name {
    static let navigateToSchedule = Notification.Name("navigateToSchedule")
    static let navigateToChildProfile = Notification.Name("navigateToChildProfile")
}