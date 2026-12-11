import SwiftUI
import SwiftData
import UIKit

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject var appSettings: AppSettingsManager
    @ObservedObject private var router = AppRouter.shared
    @ObservedObject private var notificationManager = NotificationManager.shared
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]

    @State private var launchTip: LaunchTip?
    @State private var didShowLaunchTip = false
    @State private var backgroundedAt: Date?
    @State private var showStoreError = ScreenTimeApp.storeLoadError != nil

    /// Uygulama bu kadar süre arka planda kaldıktan sonra dönüldüğünde yeni ipucu gösterilir.
    private let tipReturnThreshold: TimeInterval = 30 * 60
    private let lastActiveKey = "launchTip.lastActiveAt"

    /// Çocuk adı veya yatış saati değişince bildirimler yeniden kurulur.
    private var childrenSignature: String {
        children.map { "\($0.id.uuidString)|\($0.name)|\($0.bedtimeMinuteOfDay)" }.joined(separator: ",")
    }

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
        .sheet(item: $launchTip) { tip in
            let service = LaunchTipService.shared
            LaunchTipView(
                tip: tip,
                progressText: "Bilgi \(min(service.shownCount + 1, service.allTips.count)) / \(service.allTips.count)"
            )
            .onAppear { service.markShown(tip) }
        }
        .environmentObject(router)
        .task {
            QuickTemplateModel.seedDefaultsIfNeeded(in: modelContext)
            await notificationManager.requestAuthorizationIfNeeded()
            await rescheduleNotifications()
            if !didShowLaunchTip {
                didShowLaunchTip = true
                // Soğuk açılışta da 30 dakika kuralı geçerli
                let lastActive = UserDefaults.standard.object(forKey: lastActiveKey) as? Date
                if lastActive == nil || Date().timeIntervalSince(lastActive!) >= tipReturnThreshold {
                    try? await Task.sleep(nanoseconds: 700_000_000)
                    showNextTipIfPossible()
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                backgroundedAt = Date()
                UserDefaults.standard.set(Date(), forKey: lastActiveKey)
            case .active:
                if let since = backgroundedAt,
                   Date().timeIntervalSince(since) >= tipReturnThreshold {
                    showNextTipIfPossible()
                }
                backgroundedAt = nil
                Task { await notificationManager.refreshAuthorizationStatus() }
            default:
                break
            }
        }
        .onChange(of: router.tipRequestCount) { _, _ in
            showNextTipIfPossible()
        }
        .onChange(of: childrenSignature) { _, _ in
            Task { await rescheduleNotifications() }
        }
        .alert("Kayıtlı veriler açılamadı", isPresented: $showStoreError) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Uygulama bu oturumda geçici modda çalışıyor; yeni eklenen kayıtlar kapatınca kaybolur. Mevcut verileriniz silinmedi. Lütfen uygulamayı güncelleyin veya yeniden başlatın.")
        }
    }

    private func rescheduleNotifications() async {
        await notificationManager.rescheduleAll(preferences: appSettings.notificationPreferences, children: children)
    }

    /// Başka bir pencere açıkken (ör. kayıt ekleme) ipucu açılmaz; bir sonraki fırsata kalır.
    private func showNextTipIfPossible() {
        guard launchTip == nil, !isAnotherScreenPresented else { return }
        launchTip = LaunchTipService.shared.nextTip()
    }

    private var isAnotherScreenPresented: Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            for window in scene.windows where window.isKeyWindow {
                if window.rootViewController?.presentedViewController != nil { return true }
            }
        }
        return false
    }
}
