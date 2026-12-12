import SwiftUI
import SwiftData
import UIKit
import UserNotifications

/// "Bugün" sekmesi: günün özeti, hızlı kayıt, sayaç, günün akışı ve günün ipucu.
/// AppRouter.pendingAction'ın TEK tüketicisidir.
struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var router = AppRouter.shared
    @EnvironmentObject private var appSettings: AppSettingsManager
    @ObservedObject private var timerStore = ScreenTimerStore.shared
    @ObservedObject private var notificationManager = NotificationManager.shared
    @ObservedObject private var launchSheets = LaunchSheetCoordinator.shared

    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query private var sessions: [ScreenSession]
    @Query private var activities: [ScreenFreeActivity]
    @Query private var marks: [ScreenFreeDayMark]
    @Query private var mediaPlans: [MediaPlan]

    @AppStorage("home.permissionCardDismissed") private var permissionCardDismissed = false
    @AppStorage("home.deniedCardDismissed") private var deniedCardDismissed = false

    @State private var activeSheet: DashboardSheet?
    @State private var toast: UndoToastData?
    @State private var undoAction: HomeUndoAction?
    @State private var timerCancelChildId: UUID?
    @State private var errorMessage: String?
    @State private var cachedStreak = 0
    @State private var fullFormOpenedAt: Date?

    /// Bugün ekranı son 120 günü yükler (seri ve kutlama için yeterli; rozet sayfası tüm geçmişi kullanır).
    static let historyDays = 120

    init() {
        let cutoff = Calendar.current.date(byAdding: .day, value: -DashboardView.historyDays,
                                           to: Calendar.current.startOfDay(for: Date())) ?? Date.distantPast
        _sessions = Query(filter: #Predicate<ScreenSession> { $0.endTime >= cutoff },
                          sort: \ScreenSession.startTime, order: .reverse)
        _activities = Query(filter: #Predicate<ScreenFreeActivity> { $0.startTime >= cutoff },
                            sort: \ScreenFreeActivity.startTime, order: .reverse)
        _marks = Query(filter: #Predicate<ScreenFreeDayMark> { $0.day >= cutoff },
                       sort: \ScreenFreeDayMark.day, order: .reverse)
        _mediaPlans = Query(sort: \MediaPlan.createdAt)
    }

    enum DashboardSheet: Identifiable {
        case addSession(childId: UUID?)
        case addChild
        case quickScreen(childId: UUID, start: Date, end: Date)
        case detailedSession(childId: UUID, prefill: SessionPrefill)
        case screenFree(childId: UUID?)
        case editSession(ScreenSession)
        case editActivity(ScreenFreeActivity)
        case tip(LaunchTip)
        case celebration(CatalogBadge)

        var id: String {
            switch self {
            case .addSession: return "addSession"
            case .addChild: return "addChild"
            case .quickScreen(let childId, let start, _): return "quick-" + childId.uuidString + "-" + String(start.timeIntervalSince1970)
            case .detailedSession(let childId, _): return "detailed-" + childId.uuidString
            case .screenFree: return "screenFree"
            case .editSession(let session): return "session-" + session.id.uuidString
            case .editActivity(let activity): return "activity-" + activity.id.uuidString
            case .tip(let tip): return "tip-" + tip.id
            case .celebration(let badge): return "badge-" + badge.id
            }
        }
    }

    private enum HomeUndoAction {
        case session(ScreenSession)
        case activity(ScreenFreeActivity)
    }

    // MARK: - Türetilmiş veriler

    private var selectedChild: ChildProfile? {
        children.first(where: { $0.id == router.selectedChildId }) ?? children.first
    }

    private var selectedChildBinding: Binding<ChildProfile?> {
        Binding(get: { selectedChild }, set: { router.selectedChildId = $0?.id })
    }

    private var ageMonths: Int? { selectedChild?.ageInMonths }

    private var todaySummary: DaySummary? {
        guard let child = selectedChild else { return nil }
        return DaySummaryService.summary(day: Date(), childId: child.id, sessions: sessions,
                                         activities: activities, marks: marks,
                                         dailyLimit: child.effectiveDailyLimit, ageMonths: child.ageInMonths)
    }

    private var timeline: [DayTimelineEntry] {
        guard let child = selectedChild else { return [] }
        return DaySummaryService.timeline(day: Date(), childId: child.id, sessions: sessions, activities: activities)
    }

    private var todayMinutesByChild: [UUID: Int] {
        var result: [UUID: Int] = [:]
        for child in children {
            let summary = DaySummaryService.summary(day: Date(), childId: child.id, sessions: sessions,
                                                    activities: activities, marks: marks,
                                                    ageMonths: child.ageInMonths)
            result[child.id] = summary.screenMinutes
        }
        return result
    }

    private var lastSessionSummary: String? {
        guard let child = selectedChild,
              let last = sessions.first(where: { $0.childId == child.id }) else { return nil }
        return last.specificContent + " · " + DaySummaryService.formatDuration(last.durationMinutes)
            + " · " + last.deviceType.displayName
    }

    private var recentActivities: [RecentScreenFree] {
        guard let child = selectedChild else { return [] }
        let weekAgo = Date().addingTimeInterval(-14 * 86_400)
        let recentOnes = activities.filter { $0.childId == child.id && $0.startTime >= weekAgo }
        return ScreenFreeCatalog.recent(from: recentOnes, childId: child.id, limit: 4)
    }

    private var timerEntries: [HomeTimerEntry] {
        children.compactMap { child in
            guard let started = timerStore.startedAt(childId: child.id) else { return nil }
            return HomeTimerEntry(childId: child.id, childName: child.name, startedAt: started)
        }
    }

    private var streakSignature: String {
        let childPart = selectedChild?.id.uuidString ?? "-"
        // Tüm kayıtlar arasındaki en büyük updatedAt: eski bir kayıt düzenlenince de yenilenir.
        let latestSession = sessions.map { $0.updatedAt.timeIntervalSince1970 }.max() ?? 0
        let latestActivity = activities.map { $0.updatedAt.timeIntervalSince1970 }.max() ?? 0
        return "\(childPart)|\(sessions.count)|\(activities.count)|\(marks.count)|\(mediaPlans.count)|\(latestSession)|\(latestActivity)"
    }

    private var showPermissionCard: Bool {
        !children.isEmpty && !permissionCardDismissed && notificationManager.authorizationStatus == .notDetermined
    }

    private var showDeniedCard: Bool {
        !children.isEmpty && !deniedCardDismissed && notificationManager.authorizationStatus == .denied
    }

    // MARK: - Görünüm

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if children.isEmpty {
                        WelcomeCard { activeSheet = .addChild }
                    } else {
                        if children.count >= 2 {
                            ChildSelectorView(selectedChild: selectedChildBinding, children: children,
                                              todayMinutes: todayMinutesByChild)
                        } else if let child = selectedChild {
                            Text(child.name + " · " + child.ageText)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if !timerEntries.isEmpty {
                            HomeTimerCard(entries: timerEntries,
                                          onStop: { stopTimer(childId: $0) },
                                          onCancel: { timerCancelChildId = $0 })
                        }

                        if showPermissionCard {
                            permissionCard
                        } else if showDeniedCard {
                            deniedCard
                        }

                        if let summary = todaySummary {
                            HomeDaySummaryCard(summary: summary,
                                               child: selectedChild,
                                               streak: cachedStreak,
                                               // "Ekransız gün" düğmesi yalnızca Hızlı Kayıt kartında gösterilir
                                               canMarkScreenFree: false,
                                               onMarkScreenFree: { markScreenFreeToday() },
                                               onStreakTap: { router.openFamily(.badges(childId: selectedChild?.id)) })

                            HomeQuickRecordCard(
                                lastSessionSummary: lastSessionSummary,
                                recentActivities: recentActivities,
                                showScreenFreeDayButton: !summary.isMarkedScreenFree && summary.screenMinutes == 0,
                                isTimerRunning: selectedChild.map { timerStore.isRunning(childId: $0.id) } ?? false,
                                onRepeatLast: { repeatLast(childId: nil) },
                                onQuickMinutes: { openQuickScreen(minutes: $0) },
                                onStartTimer: { startTimer(childId: nil) },
                                onAddScreenFree: { openScreenFree(childId: nil) },
                                onMarkScreenFreeDay: { markScreenFreeToday() },
                                onRecentActivity: { addRecentActivity($0) }
                            )
                        }

                        DayTimelineView(entries: timeline,
                                        ageMonths: ageMonths,
                                        onSelect: { select($0) },
                                        onAddScreen: { activeSheet = .addSession(childId: selectedChild?.id) },
                                        onAddScreenFree: { openScreenFree(childId: nil) })

                        if let tip = tipOfTheDay {
                            HomeTipCard(tip: tip) { activeSheet = .tip(tip) }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Bugün")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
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
            .overlay(alignment: .bottom) {
                UndoToast(data: $toast) { performUndo() }
            }
            .onAppear {
                syncSelection()
                consumePendingAction()
            }
            .onChange(of: children.map(\.id)) { _, _ in syncSelection() }
            .onChange(of: router.pendingAction) { _, _ in consumePendingAction() }
            .task(id: streakSignature) { refreshMotivation() }
            .sheet(item: $activeSheet, onDismiss: { fullFormOpenedAt = nil }) { sheet in
                sheetContent(sheet)
            }
            .confirmationDialog("Sayaç silinsin mi?",
                                isPresented: Binding(get: { timerCancelChildId != nil },
                                                     set: { if !$0 { timerCancelChildId = nil } }),
                                titleVisibility: .visible,
                                presenting: timerCancelChildId) { childId in
                Button("Sayacı Sil", role: .destructive) {
                    timerStore.cancel(childId: childId)
                    timerCancelChildId = nil
                }
                Button("Devam Et", role: .cancel) { timerCancelChildId = nil }
            } message: { _ in
                Text("Kayıt oluşturulmaz.")
            }
            .alert("İşlem tamamlanamadı",
                   isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: DashboardSheet) -> some View {
        switch sheet {
        case .addSession(let childId):
            NavigationStack {
                ModularDataEntryView(isPresentedAsSheet: true, initialChildId: childId ?? selectedChild?.id) {
                    fullFormFinished()
                }
            }
            .onAppear { if fullFormOpenedAt == nil { fullFormOpenedAt = Date() } }
        case .addChild:
            ChildProfileEditorView()
        case .quickScreen(let childId, let start, let end):
            QuickScreenSheet(childId: childId, start: start, end: end,
                             onSaved: { session in quickScreenSaved(session) },
                             onDetailed: { prefill in switchToDetailed(childId: childId, prefill: prefill) })
                .presentationDetents([.medium, .large])
        case .detailedSession(let childId, let prefill):
            NavigationStack {
                ModularDataEntryView(isPresentedAsSheet: true, initialChildId: childId, prefill: prefill) {
                    fullFormFinished()
                }
            }
            .onAppear { if fullFormOpenedAt == nil { fullFormOpenedAt = Date() } }
        case .screenFree(let childId):
            NavigationStack {
                ScreenFreeEntryView(childId: childId ?? selectedChild?.id, isPresentedAsSheet: true) {
                    activeSheet = nil
                }
            }
        case .editSession(let session):
            SessionEditorView(session: session)
        case .editActivity(let activity):
            ScreenFreeActivityEditorView(activity: activity)
        case .tip(let tip):
            LaunchTipView(tip: tip, progressText: nil)
        case .celebration(let badge):
            MotivationBadgeCelebrationView(badge: badge) {
                activeSheet = nil
            }
            .presentationDetents([.medium])
        }
    }

    private var permissionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Akşam hatırlatmaları ister misiniz?", systemImage: "bell.badge.fill")
                .font(.subheadline.weight(.semibold))
            Text("O gün hiç kayıt yoksa akşam bir kez nazik bir hatırlatma gönderebiliriz. Bildirimler yalnızca bu telefonda oluşturulur.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { permissionButtons }
                VStack(alignment: .leading, spacing: 8) { permissionButtons }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// Bildirim izni reddedilmişse bir kez gösterilen, kapatılabilir kart
    private var deniedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label("Hatırlatmalar kapalı", systemImage: "bell.slash.fill")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button {
                    deniedCardDismissed = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Kartı kapat")
            }
            Text("Akşam hatırlatmalarını almak isterseniz telefonun Ayarlar'ından bildirimlere izin verebilirsiniz.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                deniedCardDismissed = true
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Label("Ayarlar'ı Aç", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)
            .accessibilityHint("Telefonun Ayarlar uygulamasında bu uygulamanın sayfasını açar")
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var permissionButtons: some View {
        Button {
            permissionCardDismissed = true
            Task {
                await notificationManager.requestAuthorizationIfNeeded()
                await notificationManager.rescheduleAll(preferences: appSettings.notificationPreferences,
                                                        children: children, context: modelContext)
            }
        } label: {
            Text("İzin Ver")
        }
        .buttonStyle(.borderedProminent)
        Button {
            permissionCardDismissed = true
        } label: {
            Text("Şimdi Değil")
        }
        .buttonStyle(.bordered)
    }

    // MARK: - Günün ipucu

    private var tipOfTheDay: LaunchTip? {
        let all = LaunchTipService.shared.allTips
        guard !all.isEmpty else { return nil }
        let fitting = all.filter { $0.fits(ageMonths: ageMonths) }
        let pool = fitting.isEmpty ? all : fitting
        let dayIndex = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return pool[dayIndex % pool.count]
    }

    // MARK: - Eylemler

    /// Seçili çocuk silindiyse veya hiç seçilmediyse ilk çocuğa geçer.
    private func syncSelection() {
        if router.selectedChildId == nil || !children.contains(where: { $0.id == router.selectedChildId }) {
            router.selectedChildId = children.first?.id
        }
    }

    private func resolveChildId(_ childId: UUID?) -> UUID? {
        if let childId, children.contains(where: { $0.id == childId }) { return childId }
        return selectedChild?.id
    }

    private func consumePendingAction() {
        guard router.pendingAction != nil, let action = router.takePendingAction() else { return }
        switch action {
        case .addScreenFree(let childId):
            openScreenFree(childId: childId)
        case .startTimer(let childId):
            startTimer(childId: childId)
        case .repeatLastSession(let childId):
            repeatLast(childId: childId)
        }
    }

    private func select(_ entry: DayTimelineEntry) {
        switch entry {
        case .screen(let session):
            activeSheet = .editSession(session)
        case .screenFree(let activity):
            activeSheet = .editActivity(activity)
        }
    }

    private func openQuickScreen(minutes: Int) {
        guard let childId = selectedChild?.id else { return }
        let end = Date()
        let start = end.addingTimeInterval(-TimeInterval(minutes * 60))
        activeSheet = .quickScreen(childId: childId, start: start, end: end)
    }

    private func openScreenFree(childId: UUID?) {
        guard !children.isEmpty else {
            activeSheet = .addChild
            return
        }
        activeSheet = .screenFree(childId: resolveChildId(childId))
    }

    private func quickScreenSaved(_ session: ScreenSession) {
        activeSheet = nil
        undoAction = .session(session)
        toast = UndoToastData(message: session.specificContent + " · "
                              + DaySummaryService.formatDuration(session.durationMinutes) + " kaydedildi")
        // QuickScreenSheet kaydederken dataDidChange'i kendisi çağırır.
    }

    /// Tam form (sheet kipinde) kapandığında: açıldıktan sonra kayıt eklendiyse toast gösterilir.
    /// onFinished iptalde de çağrıldığı için yeni kayıt veritabanından kontrol edilir.
    private func fullFormFinished() {
        let openedAt = fullFormOpenedAt ?? Date()
        fullFormOpenedAt = nil
        activeSheet = nil
        let since = openedAt
        var descriptor = FetchDescriptor<ScreenSession>(predicate: #Predicate<ScreenSession> { $0.createdAt >= since },
                                                        sortBy: [SortDescriptor(\ScreenSession.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        if let session = (try? modelContext.fetch(descriptor))?.first {
            undoAction = nil
            toast = UndoToastData(message: session.specificContent + " · "
                                  + DaySummaryService.formatDuration(session.durationMinutes) + " kaydedildi",
                                  undoTitle: nil)
        }
    }

    /// Kısa sayfadan tam forma geçiş: önce sayfa kapanır, sonra tam form açılır.
    private func switchToDetailed(childId: UUID, prefill: SessionPrefill) {
        activeSheet = nil
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            activeSheet = .detailedSession(childId: childId, prefill: prefill)
        }
    }

    private func repeatLast(childId: UUID?) {
        guard let id = resolveChildId(childId) else { return }
        do {
            if let session = try QuickRecordService.repeatLast(childId: id, in: modelContext) {
                undoAction = .session(session)
                toast = UndoToastData(message: session.specificContent + " · "
                                      + DaySummaryService.formatDuration(session.durationMinutes) + " kaydedildi")
                notifyDataChanged()
            } else {
                toast = UndoToastData(message: "Tekrarlanacak bir kayıt bulunamadı.", undoTitle: nil)
            }
        } catch {
            errorMessage = "Kayıt şu an kaydedilemedi. Lütfen tekrar deneyin."
        }
    }

    private func startTimer(childId: UUID?) {
        guard let id = resolveChildId(childId) else {
            if children.isEmpty { activeSheet = .addChild }
            return
        }
        if timerStore.isRunning(childId: id) {
            toast = UndoToastData(message: "Bu çocuk için sayaç zaten açık.", undoTitle: nil)
            return
        }
        let name = children.first(where: { $0.id == id })?.name ?? "Çocuk"
        timerStore.start(childId: id, childName: name)
        toast = UndoToastData(message: name + " için sayaç başladı", undoTitle: nil)
    }

    private func stopTimer(childId: UUID) {
        guard let range = timerStore.stop(childId: childId) else {
            toast = UndoToastData(message: "Sayaç 1 dakikadan kısa sürdü; kayıt oluşturulmadı.", undoTitle: nil)
            return
        }
        // 3 saati aşan aralıkta QuickScreenSheet uyarıyı ve saat düzenleyiciyi kendisi açar.
        activeSheet = .quickScreen(childId: childId, start: range.start, end: range.end)
    }

    private func markScreenFreeToday() {
        guard let id = selectedChild?.id else { return }
        // İşaretleme, geri alma ve bilgi şeridi ContentView'daki ortak akışla yapılır.
        router.requestMarkScreenFreeToday(childIds: [id])
    }

    /// "Son etkinliği tekrarla" çipi: aynı etkinliği şimdi biten bir kayıt olarak ekler (Geri Al ile).
    private func addRecentActivity(_ item: RecentScreenFree) {
        guard let child = selectedChild else { return }
        let unknown = item.durationUnknown || item.minutes <= 0
        let minutes = unknown ? 0 : item.minutes
        let start = Date().addingTimeInterval(-TimeInterval(max(minutes, 1) * 60))
        let activity = ScreenFreeActivity(childId: child.id, startTime: start, durationMinutes: minutes,
                                          category: item.category, activityKey: item.key, title: item.title,
                                          durationUnknown: unknown)
        modelContext.insert(activity)
        do {
            try modelContext.save()
            undoAction = .activity(activity)
            toast = UndoToastData(message: item.title + (unknown ? "" : " · " + DaySummaryService.formatDuration(minutes)) + " kaydedildi")
            notifyDataChanged()
        } catch {
            modelContext.delete(activity)
            errorMessage = "Etkinlik şu an kaydedilemedi. Lütfen tekrar deneyin."
        }
    }

    private func performUndo() {
        guard let action = undoAction else { return }
        undoAction = nil
        do {
            switch action {
            case .session(let session):
                try QuickRecordService.undo(session, in: modelContext)
            case .activity(let activity):
                modelContext.delete(activity)
                try modelContext.save()
            }
            notifyDataChanged()
            UIAccessibility.post(notification: .announcement, argument: "Kayıt geri alındı")
        } catch {
            errorMessage = "Kayıt geri alınamadı. Günün Akışı'ndan silebilirsiniz."
        }
    }

    private func notifyDataChanged() {
        let context = modelContext
        Task { await NotificationManager.shared.dataDidChange(in: context) }
    }

    // MARK: - Motivasyon (seri + rozet kutlaması)

    private func refreshMotivation() {
        guard let child = selectedChild else {
            cachedStreak = 0
            return
        }
        let days = DaySummaryService.summaries(lastDays: DashboardView.historyDays, childId: child.id,
                                               sessions: sessions, activities: activities, marks: marks,
                                               dailyLimit: child.effectiveDailyLimit, ageMonths: child.ageInMonths)
        cachedStreak = MotivationService.recordStreak(days: days, today: Date())

        let earned = MotivationService.earnedBadgeIds(childId: child.id, ageMonths: child.ageInMonths,
                                                      sessions: sessions, activities: activities, marks: marks,
                                                      hasMediaPlan: !mediaPlans.isEmpty)
        let fresh = MotivationService.newlyEarned(earned, childId: child.id)
        guard !fresh.isEmpty,
              activeSheet == nil,
              launchSheets.current == nil,
              !launchSheets.showOnboarding,
              MotivationService.canCelebrateToday() else { return }
        let ordered = MotivationService.applicableBadges(ageMonths: child.ageInMonths).filter { fresh.contains($0.id) }
        guard let first = ordered.first else { return }
        MotivationService.markSeen(fresh, childId: child.id)
        MotivationService.noteCelebrated()
        activeSheet = .celebration(first)
    }
}

// MARK: - Günün İpucu kartı
struct HomeTipCard: View {
    private let tip: LaunchTip
    private let action: () -> Void

    init(tip: LaunchTip, action: @escaping () -> Void) {
        self.tip = tip
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Günün İpucu", systemImage: "lightbulb.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                Text(tip.displayTitle)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if tip.displayTitle != tip.cause {
                    Text(tip.cause)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                HStack(spacing: 8) {
                    EvidenceBadge(tier: tip.tier)
                    Spacer(minLength: 0)
                    Text("Devamını oku")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.blue)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Günün ipucu: " + tip.displayTitle + ". " + tip.tier.title)
        .accessibilityHint("İpucunun tamamını açar")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Welcome
struct WelcomeCard: View {
    let onAddChild: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Hoş geldiniz", systemImage: "hand.wave.fill")
                .font(.headline)
            Text("Başlamak için çocuğunuzun profilini oluşturun. Kayıtlar yalnızca bu telefonda saklanır.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button(action: onAddChild) {
                Label("Çocuk Ekle", systemImage: "person.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Child Selector (ReportsView da kullanır; imza değişmez)
struct ChildSelectorView: View {
    @Binding var selectedChild: ChildProfile?
    let children: [ChildProfile]
    var todayMinutes: [UUID: Int]? = nil

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(children) { child in
                    ChildCardView(child: child, isSelected: selectedChild?.id == child.id,
                                  todayMinutes: todayMinutes?[child.id] ?? (todayMinutes == nil ? nil : 0)) {
                        selectedChild = child
                    }
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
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
            HStack(spacing: 8) {
                Image(systemName: SafeSymbol.name(child.avatarName, fallback: "person.circle.fill"))
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.white : Color.blue)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(child.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? Color.white : Color.primary)
                        .lineLimit(1)
                    Text(child.ageText)
                        .font(.caption2)
                        .foregroundStyle(isSelected ? Color.white : Color.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(isSelected ? Color.blue : Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                Capsule().stroke(isSelected ? Color.blue : Color.secondary.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var accessibilityText: String {
        var text = child.name + ", " + child.ageText
        if let todayMinutes {
            text += ", bugün " + DaySummaryService.formatDuration(todayMinutes) + " ekran"
        }
        return text
    }
}

// MARK: - Session Row (ChildrenSettingsView da kullanır; imza değişmez)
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
        .accessibilityElement(children: .combine)
    }
}

struct RiskBadge: View {
    let risk: RiskLevel

    var body: some View {
        Label("Dikkat: \(risk.rawValue)", systemImage: iconName)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(risk.color.opacity(0.15))
            .foregroundStyle(risk.color)
            .clipShape(Capsule())
    }

    private var iconName: String {
        switch risk {
        case .low: return "checkmark.circle.fill"
        case .medium: return "exclamationmark.circle.fill"
        case .high: return "exclamationmark.triangle.fill"
        case .unknown: return "questionmark.circle"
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
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "film.stack")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Text("Bugün henüz kayıt yok")
                .font(.headline)

            Text("Kayıt eklemek için alttaki “Kayıt Ekle” sekmesine dokunun.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
}
