import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject var appSettings: AppSettingsManager
    @StateObject private var router = AppRouter()
    @StateObject private var notificationManager = NotificationManager.shared

    @State private var launchTip: LaunchTip?
    @State private var didShowLaunchTip = false
    @State private var backgroundedAt: Date?

    /// Uygulama bu kadar süre arka planda kaldıktan sonra dönüldüğünde yeni ipucu gösterilir.
    private let tipReturnThreshold: TimeInterval = 30 * 60

    var body: some View {
        TabView(selection: $router.selectedTab) {
            DashboardView()
                .tabItem { Label("Ana Sayfa", systemImage: "house.fill") }
                .tag(AppRouter.Tab.home)

            NavigationStack {
                ModularDataEntryView()
            }
            .tabItem { Label("İzleme Ekle", systemImage: "plus.circle.fill") }
            .tag(AppRouter.Tab.addSession)

            ReportsView()
                .tabItem { Label("Raporlar", systemImage: "chart.bar.fill") }
                .tag(AppRouter.Tab.reports)

            ChildrenSettingsView()
                .tabItem { Label("Ayarlar", systemImage: "gearshape.fill") }
                .tag(AppRouter.Tab.settings)
        }
        .tint(.blue)
        .environmentObject(router)
        .task {
            QuickTemplateModel.seedDefaultsIfNeeded(in: modelContext)
            setupNotifications()
            if !didShowLaunchTip {
                didShowLaunchTip = true
                try? await Task.sleep(nanoseconds: 700_000_000)
                showNextTip()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                backgroundedAt = Date()
            case .active:
                if let since = backgroundedAt,
                   Date().timeIntervalSince(since) >= tipReturnThreshold,
                   launchTip == nil {
                    showNextTip()
                }
                backgroundedAt = nil
            default:
                break
            }
        }
        .sheet(item: $launchTip) { tip in
            let service = LaunchTipService.shared
            LaunchTipView(
                tip: tip,
                progressText: "İpucu \(service.shownCount) / \(service.allTips.count)"
            )
        }
    }

    private func showNextTip() {
        launchTip = LaunchTipService.shared.nextTip()
    }

    private func setupNotifications() {
        notificationManager.requestAuthorization()
        if appSettings.notificationsEnabled {
            notificationManager.scheduleDailyReport()
            notificationManager.scheduleWeeklyReport()
            notificationManager.scheduleDailyTip()
        }
    }
}
