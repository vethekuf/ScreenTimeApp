import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var appSettings: AppSettingsManager
    @Query private var children: [ChildProfile]
    @Query private var settings: [AppSettings]
    @State private var selectedTab = 0
    @State private var showDailyTip = false
    @State private var dailyTip: DailyTip?
    @State private var showAddSession = false
    @State private var showChildProfile = false
    @StateObject private var notificationManager = NotificationManager.shared
    @State private var analysisEngine: AcademicAnalysisEngine?
    
    private var appSettingsData: AppSettings {
        settings.first ?? AppSettings()
    }
    
    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                // MARK: - Home Dashboard
                DashboardView()
                    .tabItem {
                        Label("Ana Sayfa", systemImage: "house.fill")
                    }
                    .tag(0)
                
                // MARK: - Add Session
                NavigationStack {
                    ModularDataEntryView()
                }
                .tabItem {
                    Label("İzleme Ekle", systemImage: "plus.circle.fill")
                }
                .tag(1)
                
                // MARK: - Reports
                ReportsView()
                    .tabItem {
                        Label("Raporlar", systemImage: "chart.bar.fill")
                    }
                    .tag(2)
                
                // MARK: - Children & Settings
                ChildrenSettingsView()
                    .tabItem {
                        Label("Ayarlar", systemImage: "gearshape.fill")
                    }
                    .tag(3)
            }
            .accentColor(.blue)
            .onAppear {
                if analysisEngine == nil {
                    analysisEngine = AcademicAnalysisEngine(modelContext: modelContext)
                }
                setupNotifications()
                showDailyTipOnLaunch()
            }
            .sheet(isPresented: $showDailyTip) {
                if let tip = dailyTip {
                    DailyTipDetailView(tip: tip)
                }
            }
            .sheet(isPresented: $showAddSession) {
                NavigationStack {
                    ModularDataEntryView()
                }
            }
            .sheet(isPresented: $showChildProfile) {
                ChildProfileEditorView()
            }
        }
    }
    
    private func setupNotifications() {
        notificationManager.requestAuthorization()
        if appSettings.notificationsEnabled {
            notificationManager.scheduleDailyReport()
            notificationManager.scheduleWeeklyReport()
            notificationManager.scheduleDailyTip()
        }
    }
    
    private func showDailyTipOnLaunch() {
        guard !children.isEmpty, let engine = analysisEngine else { return }
        let child = children.first!
        let tip = engine.getDailyTip(for: child)
        if let tip = tip, !tip.isRead {
            dailyTip = tip
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                showDailyTip = true
            }
        }
    }
}
