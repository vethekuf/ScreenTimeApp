import SwiftUI
import SwiftData
import UIKit

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject var appSettings: AppSettingsManager
    @ObservedObject private var router = AppRouter.shared
    @ObservedObject private var notificationManager = NotificationManager.shared
    @ObservedObject private var launchSheets = LaunchSheetCoordinator.shared
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]

    @State private var showStoreError = ScreenTimeApp.storeLoadError != nil
    @State private var toast: UndoToastData?
    @State private var lastMarkedChildIds: [UUID] = []

    /// Çocuk adı veya yatış saati değişince bildirimler yeniden kurulur.
    private var childrenSignature: String {
        children.map { "\($0.id.uuidString)|\($0.name)|\($0.bedtimeMinuteOfDay)" }.joined(separator: ",")
    }

    private var selectedChildAgeMonths: Int? {
        if let id = router.selectedChildId, let child = children.first(where: { $0.id == id }) {
            return child.ageInMonths
        }
        return children.first?.ageInMonths
    }

    var body: some View {
        TabView(selection: $router.selectedTab) {
            DashboardView()
                .tabItem { Label("Bugün", systemImage: "sun.max.fill") }
                .tag(AppRouter.Tab.home)

            NavigationStack {
                RecordEntryView()
            }
            .tabItem { Label("Kayıt Ekle", systemImage: "plus.circle.fill") }
            .tag(AppRouter.Tab.addSession)

            ReportsView()
                .tabItem { Label("Raporlar", systemImage: "chart.bar.fill") }
                .tag(AppRouter.Tab.reports)

            FamilyTabView()
                .tabItem { Label("Aile", systemImage: "figure.2.and.child.holdinghands") }
                .tag(AppRouter.Tab.family)

            ChildrenSettingsView()
                .tabItem { Label("Ayarlar", systemImage: "gearshape.fill") }
                .tag(AppRouter.Tab.settings)
        }
        .tint(.blue)
        .overlay(alignment: .bottom) {
            UndoToast(data: $toast) { undoLastMark() }
                .padding(.bottom, 56)
        }
        .sheet(item: $launchSheets.current, onDismiss: { launchSheets.sheetDismissed() }) { item in
            launchSheet(item)
        }
        .fullScreenCover(isPresented: $launchSheets.showOnboarding) {
            OnboardingView {
                launchSheets.onboardingFinished()
                Task { await rescheduleNotifications() }
            }
            .environmentObject(appSettings)
        }
        .environmentObject(router)
        .task {
            QuickTemplateModel.seedDefaultsIfNeeded(in: modelContext)
            // Bildirim izni burada SORULMAZ: tanıtımın 3. sayfasında veya Ayarlar'da istenir.
            await rescheduleNotifications()
            try? await Task.sleep(nanoseconds: 700_000_000)
            launchSheets.evaluateOnLaunch(hasChildren: !children.isEmpty,
                                          ageMonths: selectedChildAgeMonths,
                                          isAnotherScreenPresented: isAnotherScreenPresented)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                launchSheets.noteBackground()
            case .active:
                launchSheets.evaluateOnReturn(ageMonths: selectedChildAgeMonths,
                                              isAnotherScreenPresented: isAnotherScreenPresented)
                Task {
                    await notificationManager.refreshAuthorizationStatus()
                    await notificationManager.dataDidChange(in: modelContext)
                }
            default:
                break
            }
        }
        .onChange(of: router.tipRequestCount) { _, _ in
            launchSheets.showTipNow(ageMonths: selectedChildAgeMonths,
                                    isAnotherScreenPresented: isAnotherScreenPresented)
        }
        .onChange(of: childrenSignature) { _, _ in
            Task { await rescheduleNotifications() }
        }
        .onChange(of: router.screenFreeMarkRequest) { _, request in
            if let request { handleMarkRequest(request) }
        }
        .alert("Kayıtlı veriler açılamadı", isPresented: $showStoreError) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Uygulama bu oturumda geçici modda çalışıyor; yeni eklenen kayıtlar kapatınca kaybolur. Mevcut verileriniz silinmedi. Lütfen uygulamayı güncelleyin veya yeniden başlatın.")
        }
    }

    @ViewBuilder
    private func launchSheet(_ item: LaunchSheetCoordinator.Item) -> some View {
        switch item {
        case .whatsNew:
            WhatsNewView(isSheet: true)
        case .tip(let tip, let progressText):
            LaunchTipView(tip: tip, progressText: progressText)
        }
    }

    private func rescheduleNotifications() async {
        await notificationManager.rescheduleAll(preferences: appSettings.notificationPreferences,
                                                children: children,
                                                context: modelContext)
    }

    // MARK: - Ekransız gün isteği (bildirim eylemi vb.)

    private func handleMarkRequest(_ request: AppRouter.ScreenFreeMarkRequest) {
        router.screenFreeMarkRequest = nil
        var ids = request.childIds
        if ids.isEmpty, let fallback = router.selectedChildId ?? children.first?.id {
            ids = [fallback]
        }
        var marked: [UUID] = []
        var skippedNames: [String] = []
        for id in ids {
            guard let child = children.first(where: { $0.id == id }) else { continue }
            guard ScreenFreeDayService.canMark(childId: id, day: Date(), childAgeMonths: child.ageInMonths, in: modelContext) else {
                skippedNames.append(child.name)
                continue
            }
            do {
                try ScreenFreeDayService.mark(childId: id, day: Date(), in: modelContext)
                marked.append(id)
            } catch {
                skippedNames.append(child.name)
            }
        }
        lastMarkedChildIds = marked
        if !marked.isEmpty {
            let message = marked.count == 1
                ? "Bugün ekransız gün olarak işaretlendi 🌱"
                : "Bugün \(marked.count) çocuk için ekransız gün olarak işaretlendi 🌱"
            toast = UndoToastData(message: message)
            Task { await notificationManager.dataDidChange(in: modelContext) }
        } else if !skippedNames.isEmpty {
            toast = UndoToastData(message: "Bugün ekran kaydı olduğu için ekransız gün olarak işaretlenmedi.",
                                  undoTitle: nil)
        }
    }

    private func undoLastMark() {
        for id in lastMarkedChildIds {
            try? ScreenFreeDayService.unmark(childId: id, day: Date(), in: modelContext)
        }
        lastMarkedChildIds = []
        Task { await notificationManager.dataDidChange(in: modelContext) }
    }

    /// Başka bir pencere açıkken (ör. kayıt ekleme) ipucu açılmaz; bir sonraki fırsata kalır.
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
