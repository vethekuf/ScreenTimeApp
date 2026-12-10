import SwiftUI
import SwiftData
import BackgroundTasks

@main
struct ScreenTimeApp: App {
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
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
    
    init() {
        registerBackgroundTasks()
    }
    
    @StateObject private var appSettings = AppSettingsManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appSettings)
                .environment(\.locale, Locale(identifier: "tr_TR"))
                .preferredColorScheme(appSettings.colorScheme)
        }
        .modelContainer(sharedModelContainer)
    }
    
    private func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.screentime.analiz.sync", using: nil) { task in
            self.handleSync(task as! BGAppRefreshTask)
        }
        
        BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.screentime.analiz.dailyreport", using: nil) { task in
            self.handleDailyReport(task as! BGAppRefreshTask)
        }
    }
    
    private func handleSync(_ task: BGAppRefreshTask) {
        task.expirationHandler = {
            // Cancel sync if needed
        }
        
        Task { @MainActor in
            let syncEngine = SyncEngine(modelContext: sharedModelContainer.mainContext)
            await syncEngine.syncIfNeeded()
            scheduleSync()
            task.setTaskCompleted(success: true)
        }
    }
    
    private func handleDailyReport(_ task: BGAppRefreshTask) {
        task.expirationHandler = {
            // Cancel report generation if needed
        }
        
        Task { @MainActor in
            // Generate daily reports for all children
            await generateDailyReports()
            scheduleDailyReport()
            task.setTaskCompleted(success: true)
        }
    }
    
    private func scheduleSync() {
        let request = BGAppRefreshTaskRequest(identifier: "com.screentime.analiz.sync")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 minutes
        try? BGTaskScheduler.shared.submit(request)
    }
    
    private func scheduleDailyReport() {
        let request = BGAppRefreshTaskRequest(identifier: "com.screentime.analiz.dailyreport")
        var components = DateComponents()
        components.hour = 21
        components.minute = 0
        request.earliestBeginDate = Calendar.current.nextDate(after: Date(), matching: components, matchingPolicy: .nextTime)!
        try? BGTaskScheduler.shared.submit(request)
    }
    
    @MainActor
    private func generateDailyReports() async {
        let modelContainer = sharedModelContainer
        let context = ModelContext(modelContainer)
        
        let childDescriptor = FetchDescriptor<ChildProfile>()
        let children = (try? context.fetch(childDescriptor)) ?? []
        
        for child in children {
            let reportGenerator = ReportGenerator(modelContext: context)
            let report = await reportGenerator.generateReport(for: child, type: .daily)
            context.insert(report)
        }
        
        try? context.save()
    }
}

@MainActor
class AppSettingsManager: ObservableObject {
    @AppStorage("themeMode") var themeMode: String = "system"
    
    /// "light" / "dark" / "system" değerlerinden SwiftUI renk şemasına çevirir
    var colorScheme: ColorScheme? {
        switch themeMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
    @AppStorage("language") var language: String = "tr"
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = true
    @AppStorage("dailyReportTime") var dailyReportTime: Double = Date().timeIntervalSince1970
    @AppStorage("weeklyReportDay") var weeklyReportDay: Int = 1
    @AppStorage("autoAnalysisEnabled") var autoAnalysisEnabled: Bool = true
    @AppStorage("coViewingReminders") var coViewingReminders: Bool = true
    @AppStorage("bedtimeWarnings") var bedtimeWarnings: Bool = true
    @AppStorage("instrumentalUseWarnings") var instrumentalUseWarnings: Bool = true
    @AppStorage("siblingConflictAlerts") var siblingConflictAlerts: Bool = true
}