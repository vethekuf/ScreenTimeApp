import SwiftUI
import SwiftData
import UserNotifications

@main
struct ScreenTimeApp: App {
    /// Veri deposu açılamazsa uygulama çökmesin diye geçici (bellekte) depoya geçilir
    /// ve kullanıcıya bilgi verilir. Kayıtlı veriler silinmez.
    static var storeLoadError: String?

    /// Birim testleri uygulamayı sunucu olarak açtığında arayüz kurulmaz, kalıcı depo açılmaz.
    static var isRunningUnitTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    var sharedModelContainer: ModelContainer = {
        let schema = AppSchema.schema
        let inMemory = ScreenTimeApp.isRunningUnitTests
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)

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
        guard !ScreenTimeApp.isRunningUnitTests else { return }
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        NotificationManager.registerCategories()
        RecordDefaultsMaintenance.pruneDated(olderThanDays: 7)
    }

    var body: some Scene {
        WindowGroup {
            if ScreenTimeApp.isRunningUnitTests {
                Text("Test")
            } else {
                ContentView()
                    .environmentObject(appSettings)
                    .environment(\.locale, Locale(identifier: "tr_TR"))
                    .preferredColorScheme(appSettings.colorScheme)
            }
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
    /// Akşam kayıt hatırlatması (o gün hiç kayıt yoksa)
    @Published var eveningCheckReminder: Bool { didSet { defaults.set(eveningCheckReminder, forKey: Keys.eveningCheck) } }
    /// Akşam hatırlatmasının saati, günün dakikası (varsayılan 20:30 = 1230)
    @Published var eveningReminderMinute: Int { didSet { defaults.set(eveningReminderMinute, forKey: Keys.eveningMinute) } }
    /// Aile Medya Planı hatırlatmaları
    @Published var mediaPlanReminders: Bool { didSet { defaults.set(mediaPlanReminders, forKey: Keys.mediaPlan) } }
    /// Ekran kaydından sonra "Ekrandan sonra ne yaptı?" sorusu
    @Published var askAfterScreen: Bool { didSet { defaults.set(askAfterScreen, forKey: Keys.askAfterScreen) } }

    static let defaultEveningMinute = 20 * 60 + 30

    enum Keys {
        static let themeMode = "themeMode"
        static let notificationsEnabled = "notificationsEnabled"
        static let dailySummary = "notif.dailySummary"
        static let weeklySummary = "notif.weeklySummary"
        static let morningTip = "notif.morningTip"
        static let bedtime = "bedtimeWarnings"
        static let eveningCheck = "notif.eveningCheck"
        static let eveningMinute = "notif.eveningMinute"
        static let mediaPlan = "notif.mediaPlan"
        static let askAfterScreen = "record.askAfterScreen"

        /// "Tüm Verileri Temizle" ile silinen cihaz anahtarları.
        /// Tanıtım ve sürüm notu anahtarları ("onboarding.completed.v1", "whatsNew.lastShownVersion") bilerek SİLİNMEZ.
        static let allResettable = [
            themeMode, notificationsEnabled, dailySummary, weeklySummary, morningTip, bedtime,
            eveningCheck, eveningMinute, mediaPlan, askAfterScreen,
            "launchTip.shownIDs", "launchTip.lastID", "launchTip.lastActiveAt",
            "deviceGuide.completed", "quickTemplates.seeded.v1",
            "timer.running", "motivation.seenBadges", "record.lastMode", "home.permissionCardDismissed", "home.deniedCardDismissed",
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
        eveningCheckReminder = defaults.object(forKey: Keys.eveningCheck) as? Bool ?? true
        eveningReminderMinute = defaults.object(forKey: Keys.eveningMinute) as? Int ?? AppSettingsManager.defaultEveningMinute
        mediaPlanReminders = defaults.object(forKey: Keys.mediaPlan) as? Bool ?? true
        askAfterScreen = defaults.object(forKey: Keys.askAfterScreen) as? Bool ?? true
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
            bedtime: bedtimeWarnings,
            eveningCheck: eveningCheckReminder,
            eveningMinute: eveningReminderMinute,
            mediaPlan: mediaPlanReminders
        )
    }

    /// Tüm tercihleri varsayılana döndürür ve cihazdaki uygulama anahtarlarını siler.
    func resetAll() {
        for key in Keys.allResettable { defaults.removeObject(forKey: key) }
        RecordDefaultsMaintenance.removeAll(defaults: defaults)
        themeMode = "system"
        notificationsEnabled = true
        dailySummaryReminder = true
        weeklySummaryReminder = true
        morningTipReminder = true
        bedtimeWarnings = true
        eveningCheckReminder = true
        eveningReminderMinute = AppSettingsManager.defaultEveningMinute
        mediaPlanReminders = true
        askAfterScreen = true
        // didSet anahtarları yeniden yazdığı için varsayılanlar cihazda kalır; bu beklenen davranıştır.
    }
}
