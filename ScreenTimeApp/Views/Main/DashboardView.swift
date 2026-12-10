import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var router: AppRouter
    @Query private var children: [ChildProfile]
    @Query private var sessions: [ScreenSession]
    @State private var selectedChild: ChildProfile?
    @State private var activeSheet: DashboardSheet?

    enum DashboardSheet: String, Identifiable {
        case addSession, addChild, deviceGuide
        var id: String { rawValue }
    }

    private var todaySessions: [ScreenSession] {
        let calendar = Calendar.current
        let today = Date()
        return sessions.filter { session in
            calendar.isDate(session.startTime, inSameDayAs: today) &&
            (selectedChild == nil || session.childId == selectedChild?.id)
        }.sorted { $0.startTime > $1.startTime }
    }

    private var todayMinutesByChild: [UUID: Int] {
        let calendar = Calendar.current
        var result: [UUID: Int] = [:]
        for session in sessions where calendar.isDateInToday(session.startTime) {
            result[session.childId, default: 0] += session.durationMinutes
        }
        return result
    }

    private var todayTotalMinutes: Int {
        todaySessions.reduce(0) { $0 + $1.durationMinutes }
    }

    private var todayLimit: Int {
        selectedChild?.dailyLimitMinutes ?? 60
    }

    private var progress: Double {
        guard todayLimit > 0 else { return 0 }
        return min(1.0, Double(todayTotalMinutes) / Double(todayLimit))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if children.isEmpty {
                        WelcomeCard { activeSheet = .addChild }
                    } else {
                        ChildSelectorView(selectedChild: $selectedChild, children: children, todayMinutes: todayMinutesByChild)
                    }

                    ProgressRingView(
                        progress: progress,
                        current: todayTotalMinutes,
                        limit: todayLimit
                    )

                    QuickStatsView(sessions: todaySessions)

                    TodaysSessionsView(sessions: todaySessions)

                    QuickActionsView(
                        onAddSession: { activeSheet = .addSession },
                        onWeeklyReport: { router.openReport(.weekly, section: 0) },
                        onContentAnalysis: { router.openReport(.weekly, section: 1) },
                        onDeviceGuide: { activeSheet = .deviceGuide }
                    )

                    UpcomingReportsView { type in
                        router.openReport(type)
                    }
                }
                .padding()
            }
            .navigationTitle("ScreenTime Analiz")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            activeSheet = .addChild
                        } label: {
                            Label("Çocuk Ekle", systemImage: "person.badge.plus")
                        }
                        Button {
                            router.go(to: .settings)
                        } label: {
                            Label("Ayarlar", systemImage: "gearshape")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .onAppear {
                if selectedChild == nil { selectedChild = children.first }
            }
            .onChange(of: children.count) { _, _ in
                if selectedChild == nil || !children.contains(where: { $0.id == selectedChild?.id }) {
                    selectedChild = children.first
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .addSession:
                    NavigationStack {
                        ModularDataEntryView(isPresentedAsSheet: true) { activeSheet = nil }
                    }
                case .addChild:
                    ChildProfileEditorView()
                case .deviceGuide:
                    DeviceSetupGuideView()
                }
            }
        }
    }
}

// MARK: - Welcome
struct WelcomeCard: View {
    let onAddChild: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Hoş geldiniz", systemImage: "hand.wave.fill")
                .font(.headline)
            Text("Başlamak için çocuğunuzun profilini oluşturun. Ardından izleme kayıtları ekleyerek günlük ve haftalık raporları görebilirsiniz.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button(action: onAddChild) {
                Label("Çocuk Ekle", systemImage: "person.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
// MARK: - Child Selector
struct ChildSelectorView: View {
    @Binding var selectedChild: ChildProfile?
    let children: [ChildProfile]
    var todayMinutes: [UUID: Int]? = nil
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(children) { child in
                    ChildCardView(child: child, isSelected: selectedChild?.id == child.id, todayMinutes: todayMinutes?[child.id] ?? (todayMinutes == nil ? nil : 0)) {
                        selectedChild = child
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

struct ChildCardView: View {
    let child: ChildProfile
    let isSelected: Bool
    var todayMinutes: Int? = nil
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: child.avatarName)
                    .font(.system(size: 40))
                    .foregroundStyle(isSelected ? .white : .blue)
                
                Text(child.name)
                    .font(.headline)
                    .foregroundStyle(isSelected ? .white : .primary)
                
                Text("\(child.age) yaş")
                    .font(.caption)
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
                
                if let todayMinutes {
                    Text("Bugün: \(todayMinutes) dk")
                        .font(.caption2)
                        .foregroundStyle(isSelected ? .white.opacity(0.7) : .secondary)
                }
            }
            .frame(width: 120, height: 130)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? Color.blue : Color(.systemGray6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Progress Ring
struct ProgressRingView: View {
    let progress: Double
    let current: Int
    let limit: Int
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemGray5), lineWidth: 16)
                .frame(width: 160, height: 160)
            
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    progressColor,
                    style: StrokeStyle(lineWidth: 16, lineCap: .round)
                )
                .frame(width: 160, height: 160)
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.5), value: progress)
            
            VStack(spacing: 4) {
                Text("\(Int(progress * 100))%")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(progressColor)
                
                Text("\(current)/\(limit) dk")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(height: 180)
    }
    
    private var progressColor: Color {
        if progress >= 1.0 { return .red }
        else if progress >= 0.8 { return .orange }
        else { return .green }
    }
}

// MARK: - Quick Stats
struct QuickStatsView: View {
    let sessions: [ScreenSession]
    
    private var coViewingCount: Int {
        sessions.filter(\.coViewing).count
    }
    
    private var averageSessionDuration: Int {
        guard !sessions.isEmpty else { return 0 }
        return sessions.reduce(0) { $0 + $1.durationMinutes } / sessions.count
    }
    
    private var riskText: String {
        let highRisk = sessions.filter { $0.riskLevel == .high }.count
        if highRisk > 0 { return "Yüksek" }
        let mediumRisk = sessions.filter { $0.riskLevel == .medium }.count
        if mediumRisk > 0 { return "Orta" }
        return "Düşük"
    }
    
    private var riskIcon: String {
        let highRisk = sessions.filter { $0.riskLevel == .high }.count
        if highRisk > 0 { return "exclamationmark.octagon.fill" }
        let mediumRisk = sessions.filter { $0.riskLevel == .medium }.count
        if mediumRisk > 0 { return "exclamationmark.triangle.fill" }
        return "checkmark.circle.fill"
    }
    
    private var riskColor: Color {
        let highRisk = sessions.filter { $0.riskLevel == .high }.count
        if highRisk > 0 { return .red }
        let mediumRisk = sessions.filter { $0.riskLevel == .medium }.count
        if mediumRisk > 0 { return .orange }
        return .green
    }
    
    var body: some View {
        HStack(spacing: 16) {
            StatCard(
                title: "Oturumlar",
                value: "\(sessions.count)",
                icon: "film.stack",
                color: .blue
            )
            
            StatCard(
                title: "Birlikte",
                value: "\(sessions.filter(\.coViewing).count)",
                icon: "eye.fill",
                color: .green
            )
            
            StatCard(
                title: "Ort. Süre",
                value: "\(averageSessionDuration) dk",
                icon: "clock",
                color: .orange
            )
            
            StatCard(
                title: "Risk",
                value: riskText,
                icon: riskIcon,
                color: riskColor
            )
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Today's Sessions
struct TodaysSessionsView: View {
    let sessions: [ScreenSession]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Bugünkü İzlemeler")
                    .font(.headline)
                Spacer()
                if sessions.isEmpty {
                    Text("Henüz kayıt yok")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            if sessions.isEmpty {
                EmptyStateView()
            } else {
                ForEach(sessions) { session in
                    SessionRowView(session: session)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct SessionRowView: View {
    let session: ScreenSession
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(session.contentCategory.color)
                    .frame(width: 44, height: 44)
                
                Image(systemName: session.contentCategory.icon)
                    .foregroundStyle(.white)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(session.specificContent)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Label("\(session.durationMinutes) dk", systemImage: "clock")
                    Label(session.deviceType.displayName, systemImage: session.deviceType.icon)
                    
                    if session.coViewing {
                        Image(systemName: "eye.fill")
                            .foregroundStyle(.green)
                    }
                    
                    RiskBadge(risk: session.riskLevel)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(session.startTime.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                if session.coViewing {
                    Image(systemName: "eye.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

struct RiskBadge: View {
    let risk: RiskLevel
    
    var body: some View {
        Text(risk.rawValue)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(riskColor.opacity(0.2))
            .foregroundStyle(riskColor)
            .clipShape(Capsule())
    }
    
    private var riskColor: Color {
        switch risk {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        case .unknown: return .gray
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "film.stack")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            
            Text("Henüz izleme kaydı yok")
                .font(.headline)
            
            Text("İlk kaydı eklemek için aşağıdaki “İzleme Ekle” düğmesine dokunun")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - Quick Actions
struct QuickActionsView: View {
    let onAddSession: () -> Void
    let onWeeklyReport: () -> Void
    let onContentAnalysis: () -> Void
    let onDeviceGuide: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hızlı İşlemler")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                QuickActionButton(title: "İzleme Ekle", icon: "plus.circle.fill", color: .blue, action: onAddSession)
                QuickActionButton(title: "Haftalık Rapor", icon: "chart.bar.fill", color: .green, action: onWeeklyReport)
                QuickActionButton(title: "İçerik Analizi", icon: "magnifyingglass.circle.fill", color: .orange, action: onContentAnalysis)
                QuickActionButton(title: "Cihaz Güvenliği", icon: "lock.shield.fill", color: .purple, action: onDeviceGuide)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title)
                    .foregroundStyle(color)
                
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Upcoming Reports
struct UpcomingReportsView: View {
    let onOpen: (AnalysisReport.ReportType) -> Void

    private var nextSunday20: Date {
        var comps = DateComponents()
        comps.weekday = 1 // Pazar
        comps.hour = 20
        comps.minute = 0
        return Calendar.current.nextDate(after: Date(), matching: comps, matchingPolicy: .nextTime) ?? Date()
    }

    private var nextDaily21: Date {
        let cal = Calendar.current
        let today21 = cal.date(bySettingHour: 21, minute: 0, second: 0, of: Date()) ?? Date()
        return today21 > Date() ? today21 : (cal.date(byAdding: .day, value: 1, to: today21) ?? today21)
    }

    private func relative(_ date: Date) -> String {
        let cal = Calendar.current
        let time = date.formatted(date: .omitted, time: .shortened)
        if cal.isDateInToday(date) { return "Bugün \(time)" }
        if cal.isDateInTomorrow(date) { return "Yarın \(time)" }
        return date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "tr_TR"))) + " \(time)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Raporlar")
                .font(.headline)
            Text("Bir rapora dokunarak son döneme ait analizi hemen görüntüleyin.")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                ReportCard(title: "Günlük Özet", subtitle: "Bugün · hatırlatma: \(relative(nextDaily21))", icon: "moon.stars.fill", color: .blue) {
                    onOpen(.daily)
                }
                ReportCard(title: "Haftalık Analiz", subtitle: "Son 7 gün · hatırlatma: \(relative(nextSunday20))", icon: "calendar.badge.clock", color: .green) {
                    onOpen(.weekly)
                }
                ReportCard(title: "15 Günlük Eğilim", subtitle: "Son 15 gün", icon: "chart.line.uptrend.xyaxis", color: .orange) {
                    onOpen(.biweekly)
                }
                ReportCard(title: "Aylık Değerlendirme", subtitle: "Son 30 gün", icon: "calendar", color: .purple) {
                    onOpen(.monthly)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ReportCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}