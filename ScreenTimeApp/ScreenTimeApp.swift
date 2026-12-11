import SwiftUI
import SwiftData
import UserNotifications

@main
struct ScreenTimeApp: App {
    /// Veri deposu açılamazsa uygulama çökmesin diye geçici (bellekte) depoya geçilir
    /// ve kullanıcıya bilgi verilir. Kayıtlı veriler silinmez.
    static var storeLoadError: String?

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ScreenSession.self,
            ChildProfile.self,
            CourseSchedule.self,
            AnalysisReport.self,
            DailyTip.self,
            AppSettings.self,
            ContentRatingData.self,
            QuickTemplateModel.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            print("Veri deposu açılamadı: \(error)")
            ScreenTimeApp.storeLoadError = error.localizedDescription
            let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            do {
                return try ModelContainer(for: schema, configurations: [memory])
            } catch {
                fatalError("Geçici veri deposu da oluşturulamadı: \(error)")
            }
        }
    }()

    @StateObject private var appSettings = AppSettingsManager()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appSettings)
                .environment(\.locale, Locale(identifier: "tr_TR"))
                .preferredColorScheme(appSettings.colorScheme)
        }
        .modelContainer(sharedModelContainer)
    }
}

/// Uygulama ayarlarının tek kaynağı. Değerler cihazda (UserDefaults) saklanır.
final class AppSettingsManager: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var themeMode: String { didSet { defaults.set(themeMode, forKey: Keys.themeMode) } }
    @Published var notificationsEnabled: Bool { didSet { defaults.set(notificationsEnabled, forKey: Keys.notificationsEnabled) } }
    @Published var dailySummaryReminder: Bool { didSet { defaults.set(dailySummaryReminder, forKey: Keys.dailySummary) } }
    @Published var weeklySummaryReminder: Bool { didSet { defaults.set(weeklySummaryReminder, forKey: Keys.weeklySummary) } }
    @Published var morningTipReminder: Bool { didSet { defaults.set(morningTipReminder, forKey: Keys.morningTip) } }
    @Published var bedtimeWarnings: Bool { didSet { defaults.set(bedtimeWarnings, forKey: Keys.bedtime) } }

    enum Keys {
        static let themeMode = "themeMode"
        static let notificationsEnabled = "notificationsEnabled"
        static let dailySummary = "notif.dailySummary"
        static let weeklySummary = "notif.weeklySummary"
        static let morningTip = "notif.morningTip"
        static let bedtime = "bedtimeWarnings"

        /// "Tüm Verileri Temizle" ile silinen cihaz anahtarları
        static let allResettable = [
            themeMode, notificationsEnabled, dailySummary, weeklySummary, morningTip, bedtime,
            "launchTip.shownIDs", "launchTip.lastID", "deviceGuide.completed", "quickTemplates.seeded.v1",
            // eski sürümlerden kalan anahtarlar
            "language", "dailyReportTime", "weeklyReportDay", "autoAnalysisEnabled",
            "coViewingReminders", "instrumentalUseWarnings", "siblingConflictAlerts"
        ]
    }

    init() {
        themeMode = defaults.string(forKey: Keys.themeMode) ?? "system"
        notificationsEnabled = defaults.object(forKey: Keys.notificationsEnabled) as? Bool ?? true
        dailySummaryReminder = defaults.object(forKey: Keys.dailySummary) as? Bool ?? true
        weeklySummaryReminder = defaults.object(forKey: Keys.weeklySummary) as? Bool ?? true
        morningTipReminder = defaults.object(forKey: Keys.morningTip) as? Bool ?? true
        bedtimeWarnings = defaults.object(forKey: Keys.bedtime) as? Bool ?? true
    }

    /// "light" / "dark" / "system" değerlerinden SwiftUI renk şemasına çevirir
    var colorScheme: ColorScheme? {
        switch themeMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    var notificationPreferences: NotificationPreferences {
        NotificationPreferences(
            enabled: notificationsEnabled,
            dailySummary: dailySummaryReminder,
            weeklySummary: weeklySummaryReminder,
            morningTip: morningTipReminder,
            bedtime: bedtimeWarnings
        )
    }

    /// Tüm tercihleri varsayılana döndürür ve cihazdaki uygulama anahtarlarını siler.
    func resetAll() {
        for key in Keys.allResettable { defaults.removeObject(forKey: key) }
        themeMode = "system"
        notificationsEnabled = true
        dailySummaryReminder = true
        weeklySummaryReminder = true
        morningTipReminder = true
        bedtimeWarnings = true
    }
}
