import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var appSettings: AppSettingsManager
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query(sort: \ScreenSession.startTime, order: .reverse) private var sessions: [ScreenSession]
    @State private var activeSheet: DashboardSheet?
    @State private var editingSession: ScreenSession?

    enum DashboardSheet: String, Identifiable {
        case addSession, addChild, deviceGuide
        var id: String { rawValue }
    }

    private var selectedChild: ChildProfile? {
        children.first(where: { $0.id == router.selectedChildId }) ?? children.first
    }

    private var selectedChildBinding: Binding<ChildProfile?> {
        Binding(
            get: { selectedChild },
            set: { router.selectedChildId = $0?.id }
        )
    }

    private var dayStart: Date { Calendar.current.startOfDay(for: Date()) }
    private var dayEnd: Date { Calendar.current.date(byAdding: .day, value: 1, to: dayStart) ?? Date() }

    /// Bugünle kesişen kayıtlar (gece yarısını geçenler dahil)
    private var todaySessions: [ScreenSession] {
        guard let child = selectedChild else { return [] }
        return sessions.filter { $0.childId == child.id && $0.overlaps(from: dayStart, to: dayEnd) }
    }

    private var todayMinutesByChild: [UUID: Int] {
        var result: [UUID: Int] = [:]
        for session in sessions where session.overlaps(from: dayStart, to: dayEnd) {
            result[session.childId, default: 0] += session.minutes(from: dayStart, to: dayEnd)
        }
        return result
    }

    private var todayTotalMinutes: Int {
        todaySessions.reduce(0) { $0 + $1.minutes(from: dayStart, to: dayEnd) }
    }

    private var todayLimit: Int {
        selectedChild?.dailyLimitMinutes ?? 30
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if children.isEmpty {
                        WelcomeCard { activeSheet = .addChild }
                    } else {
                        ChildSelectorView(selectedChild: selectedChildBinding, children: children, todayMinutes: todayMinutesByChild)
                    }

                    ProgressRingView(
                        current: todayTotalMinutes,
                        limit: todayLimit,
                        guidelineMax: selectedChild?.guidelineMaxMinutes
                    )

                    QuickStatsView(sessions: todaySessions)

                    TodaysSessionsView(sessions: todaySessions) { session in
                        editingSession = session
                    }

                    QuickActionsView(
                        onAddSession: { activeSheet = .addSession },
                        onWeeklyReport: { router.openReport(.weekly, section: 0, childId: selectedChild?.id) },
                        onContentAnalysis: { router.openReport(.weekly, section: 1, childId: selectedChild?.id) },
                        onDeviceGuide: { activeSheet = .deviceGuide }
                    )

                    UpcomingReportsView(
                        dailyReminderOn: appSettings.notificationsEnabled && appSettings.dailySummaryReminder,
                        weeklyReminderOn: appSettings.notificationsEnabled && appSettings.weeklySummaryReminder
                    ) { type in
                        router.openReport(type, childId: selectedChild?.id)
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
                            .accessibilityLabel("Diğer işlemler")
                    }
                }
            }
            .onAppear { syncSelection() }
            .onChange(of: children.map(\.id)) { _, _ in syncSelection() }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .addSession:
                    NavigationStack {
                        ModularDataEntryView(isPresentedAsSheet: true, initialChildId: selectedChild?.id) { activeSheet = nil }
                    }
                case .addChild:
                    ChildProfileEditorView()
                case .deviceGuide:
                    DeviceSetupGuideView()
                }
            }
            .sheet(item: $editingSession) { session in
                SessionEditorView(session: session)
            }
        }
    }

    /// Seçili çocuk silindiyse veya hiç seçilmediyse ilk çocuğa geçer.
    private func syncSelection() {
        if router.selectedChildId == nil || !children.contains(where: { $0.id == router.selectedChildId }) {
            router.selectedChildId = children.first?.id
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
                    .font(.largeTitle)
                    .foregroundStyle(isSelected ? .white : .blue)
                    .accessibilityHidden(true)
                
                Text(child.name)
                    .font(.headline)
                    .foregroundStyle(isSelected ? .white : .primary)
                
                Text(child.ageText)
                    .font(.caption)
                    .foregroundStyle(isSelected ? Color.white : Color.secondary)
                
                if let todayMinutes {
                    Text("Bugün: \(todayMinutes) dk")
                        .font(.caption2)
                        .foregroundStyle(isSelected ? Color.white : Color.secondary)
                }
            }
            .frame(minWidth: 110, minHeight: 120)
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
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Progress Ring
struct ProgressRingView: View {
    let current: Int
    let limit: Int
    /// Yaşa göre kılavuz üst sınırı (2 yaş altı: 0, 2-5 yaş: 60). Limit bundan büyükse not gösterilir.
    var guidelineMax: Int? = nil

    private var ratio: Double {
        guard limit > 0 else { return 0 }
        return Double(current) / Double(limit)
    }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 16)
                    .frame(width: 160, height: 160)

                Circle()
                    .trim(from: 0, to: min(1, ratio))
                    .stroke(progressColor, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .frame(width: 160, height: 160)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.5), value: ratio)

                VStack(spacing: 4) {
                    Text("%\(Int((ratio * 100).rounded()))")
                        .font(.largeTitle.weight(.bold))
                        .fontDesign(.rounded)
                        .foregroundStyle(progressColor)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)

                    Text("\(current)/\(limit) dk")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if ratio >= 1 {
                        Text(current > limit ? "Limit \(current - limit) dk aşıldı" : "Limit doldu")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.red)
                    }
                }
                .frame(width: 130)
            }
            .frame(height: 180)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bugün \(current) dakika, günlük limit \(limit) dakika, yüzde \(Int((ratio * 100).rounded()))")

            if let guidelineMax, guidelineMax < limit {
                Text(guidelineMax == 0
                     ? "2 yaş altında görüntülü görüşme dışında ekran önerilmez (AAP, DSÖ)."
                     : "Bu yaş için önerilen üst sınır günde \(guidelineMax) dk (AAP, DSÖ).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var progressColor: Color {
        if ratio >= 1.0 { return .red }
        else if ratio >= 0.8 { return .orange }
        else { return .green }
    }
}

// MARK: - Quick Stats
struct QuickStatsView: View {
    let sessions: [ScreenSession]

    private var averageSessionDuration: Int {
        guard !sessions.isEmpty else { return 0 }
        return sessions.reduce(0) { $0 + $1.durationMinutes } / sessions.count
    }

    /// Günün en yüksek riskli kaydı
    private var highestRisk: RiskLevel {
        if sessions.contains(where: { $0.riskLevel == .high }) { return .high }
        if sessions.contains(where: { $0.riskLevel == .medium }) { return .medium }
        if sessions.isEmpty || sessions.allSatisfy({ $0.riskLevel == .unknown }) { return sessions.isEmpty ? .low : .unknown }
        return .low
    }

    var body: some View {
        HStack(spacing: 12) {
            StatCard(title: "İzleme", value: "\(sessions.count)", icon: "film.stack", color: .blue)
            StatCard(title: "Birlikte", value: "\(sessions.filter(\.coViewing).count)", icon: "person.2.fill", color: .green)
            StatCard(title: "Ort. Süre", value: "\(averageSessionDuration) dk", icon: "clock", color: .orange)
            StatCard(title: "En Yüksek Risk", value: sessions.isEmpty ? "—" : highestRisk.rawValue, icon: highestRisk.icon, color: sessions.isEmpty ? .gray : highestRisk.color)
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
                .font(.title3)
                .foregroundStyle(color)
                .accessibilityHidden(true)

            Text(value)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Today's Sessions
struct TodaysSessionsView: View {
    let sessions: [ScreenSession]
    var onEdit: ((ScreenSession) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Bugünkü İzlemeler")
                    .font(.headline)
                Spacer()
                if !sessions.isEmpty, onEdit != nil {
                    Text("Düzenlemek için dokunun")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if sessions.isEmpty {
                EmptyStateView()
            } else {
                ForEach(sessions) { session in
                    if let onEdit {
                        Button {
                            onEdit(session)
                        } label: {
                            SessionRowView(session: session)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Kaydı düzenlemek veya silmek için açar")
                    } else {
                        SessionRowView(session: session)
                    }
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
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(session.specificContent)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Label("\(session.durationMinutes) dk", systemImage: "clock")
                    Label(session.deviceType.displayName, systemImage: session.deviceType.icon)
                    if session.coViewing {
                        Label("Birlikte", systemImage: "person.2.fill")
                            .foregroundStyle(.green)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(session.startTime.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                RiskBadge(risk: session.riskLevel)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        .accessibilityElement(children: .combine)
    }
}

struct RiskBadge: View {
    let risk: RiskLevel

    var body: some View {
        Label("Risk: \(risk.rawValue)", systemImage: risk.icon)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(risk.color.opacity(0.15))
            .foregroundStyle(risk.color)
            .clipShape(Capsule())
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "film.stack")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Text("Bugün henüz izleme kaydı yok")
                .font(.headline)

            Text("Kayıt eklemek için aşağıdaki “İzleme Ekle” düğmesine dokunun.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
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
                QuickActionButton(title: "İçerik Dağılımı", icon: "chart.pie.fill", color: .orange, action: onContentAnalysis)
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
    var dailyReminderOn: Bool = true
    var weeklyReminderOn: Bool = true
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
        if cal.isDateInToday(date) { return "bugün \(time)" }
        if cal.isDateInTomorrow(date) { return "yarın \(time)" }
        return date.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "tr_TR"))) + " \(time)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Raporlar")
                .font(.headline)
            Text("Bir rapora dokunarak seçili çocuğun özetini hemen görüntüleyin.")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                ReportCard(title: "Günlük Özet",
                           subtitle: "Bugün" + (dailyReminderOn ? " · hatırlatma \(relative(nextDaily21))" : ""),
                           icon: "moon.stars.fill", color: .blue) {
                    onOpen(.daily)
                }
                ReportCard(title: "Haftalık Özet",
                           subtitle: "Son 7 gün" + (weeklyReminderOn ? " · hatırlatma \(relative(nextSunday20))" : ""),
                           icon: "calendar.badge.clock", color: .green) {
                    onOpen(.weekly)
                }
                ReportCard(title: "15 Günlük Özet", subtitle: "Son 15 gün", icon: "calendar.day.timeline.left", color: .orange) {
                    onOpen(.biweekly)
                }
                ReportCard(title: "Aylık Özet", subtitle: "Son 30 gün", icon: "calendar", color: .purple) {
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