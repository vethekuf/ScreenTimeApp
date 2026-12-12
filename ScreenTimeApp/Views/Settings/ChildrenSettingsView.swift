import SwiftUI
import SwiftData
import UserNotifications
import UIKit

/// Bir çocuğu ve ona bağlı tüm verileri (kayıtlar, içerik puanları, raporlar, kurslar) siler.
enum ChildDataCleaner {
    @MainActor
    static func delete(_ child: ChildProfile, in context: ModelContext) throws {
        let childId = child.id
        if let sessions = try? context.fetch(FetchDescriptor<ScreenSession>(predicate: #Predicate { $0.childId == childId })) {
            for session in sessions {
                if let rating = session.contentRating { context.delete(rating) }
                context.delete(session)
            }
        }
        if let reports = try? context.fetch(FetchDescriptor<AnalysisReport>(predicate: #Predicate { $0.childId == childId })) {
            reports.forEach { context.delete($0) }
        }
        for course in child.courses {
            context.delete(course)
        }
        if let orphanCourses = try? context.fetch(FetchDescriptor<CourseSchedule>(predicate: #Predicate { $0.childId == childId })) {
            orphanCourses.forEach { context.delete($0) }
        }
        if let activities = try? context.fetch(FetchDescriptor<ScreenFreeActivity>(predicate: #Predicate { $0.childId == childId })) {
            activities.forEach { context.delete($0) }
        }
        if let marks = try? context.fetch(FetchDescriptor<ScreenFreeDayMark>(predicate: #Predicate { $0.childId == childId })) {
            marks.forEach { context.delete($0) }
        }
        context.delete(child)
        try context.save()
        if AppRouter.shared.selectedChildId == childId {
            AppRouter.shared.selectedChildId = nil
        }
    }
}

struct ChildrenSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appSettings: AppSettingsManager
    @ObservedObject private var notificationManager = NotificationManager.shared
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query(sort: \ScreenSession.startTime, order: .reverse) private var sessions: [ScreenSession]
    @State private var showAddChild = false
    @State private var exportURL: ExportFile?
    @State private var showClearConfirm = false
    @State private var showExportEmpty = false
    @State private var childPendingDelete: ChildProfile?
    @State private var showChildDeleteDialog = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                childrenSection
                templatesSection
                recordPreferencesSection
                notificationsSection
                appearanceSection
                dataSection
                aboutSection
            }
            .navigationTitle("Ayarlar")
            .sheet(isPresented: $showAddChild) {
                ChildProfileEditorView()
            }
            .sheet(item: $exportURL) { file in
                ShareSheet(items: [file.url])
            }
            .alert("Dışa aktarılacak kayıt yok", isPresented: $showExportEmpty) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Önce izleme kaydı ekleyin.")
            }
            .alert("İşlem tamamlanamadı", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            // Silinecek profil kapanışa parametre olarak verilir (presenting:); böylece diyalog kapanırken
            // durumun temizlenmesi silme işlemini boşa düşürmez.
            .confirmationDialog(
                "Profil silinsin mi?",
                isPresented: $showChildDeleteDialog,
                titleVisibility: .visible,
                presenting: childPendingDelete
            ) { child in
                Button("Profili ve Kayıtlarını Sil", role: .destructive) {
                    deleteChild(child)
                    childPendingDelete = nil
                }
                Button("Vazgeç", role: .cancel) { childPendingDelete = nil }
            } message: { child in
                Text("\(child.name) profiline ait tüm izleme kayıtları, ekransız etkinlikler, raporlar ve kurslar da kalıcı olarak silinir. Bu işlem geri alınamaz.")
            }
            .confirmationDialog("Tüm veriler silinsin mi?", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("Tümünü Kalıcı Olarak Sil", role: .destructive) { clearAllData() }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Çocuk profilleri, izleme kayıtları, raporlar, kurslar, şablonlar, ayarlar ve dışa aktarılmış geçici dosyalar bu cihazdan kalıcı olarak silinir. Hızlı şablonlar varsayılan hâline döner. Bu işlem geri alınamaz.")
            }
        }
    }

    // MARK: - Bölümler

    private var childrenSection: some View {
        Section {
            if children.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.badge.plus")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text("Henüz çocuk profili yok")
                        .font(.headline)
                    Text("İzleme kaydı ekleyebilmek için en az bir çocuk profili oluşturun.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button {
                        showAddChild = true
                    } label: {
                        Label("İlk Çocuğu Ekle", systemImage: "plus.circle.fill")
                            .fontWeight(.semibold)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .listRowBackground(Color.clear)
            } else {
                ForEach(children) { child in
                    NavigationLink {
                        ChildDetailView(child: child)
                    } label: {
                        ChildSettingsRowView(child: child)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            childPendingDelete = child
                            showChildDeleteDialog = true
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                    }
                }

                Button {
                    showAddChild = true
                } label: {
                    Label("Çocuk Ekle", systemImage: "plus.circle.fill")
                }
            }
        } header: {
            Text("Çocuk Profilleri")
        } footer: {
            if !children.isEmpty {
                Text("Silmek için profili sola kaydırın veya profile girip “Profili Sil”e dokunun.")
            }
        }
    }

    /// Kayıt ekranlarıyla ilgili tercihler
    private var recordPreferencesSection: some View {
        Section {
            Toggle(isOn: $appSettings.askAfterScreen) {
                settingLabel("“Ekrandan sonra ne yaptı?” sorusu", "Ekran kaydından sonra isteğe bağlı kısa soru")
            }
        } header: {
            Text("Kayıt Tercihleri")
        } footer: {
            Text("Cihaz Güvenlik Rehberi artık Aile sekmesinde.")
        }
    }

    /// Akşam hatırlatma saati (günün dakikası <-> Date)
    private var eveningTimeBinding: Binding<Date> {
        Binding(
            get: {
                let minute = appSettings.eveningReminderMinute
                return Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
            },
            set: { newValue in
                let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                appSettings.eveningReminderMinute = (c.hour ?? 20) * 60 + (c.minute ?? 30)
                Task { await rescheduleNotifications() }
            }
        )
    }

    private var templatesSection: some View {
        Section {
            NavigationLink {
                QuickTemplatesSettingsView()
            } label: {
                Label("Hızlı Şablonlar", systemImage: "bolt.fill")
            }
        } header: {
            Text("İzleme Ekleme")
        } footer: {
            Text("Sık tekrar eden izlemeler için şablon ekleyin, düzenleyin veya silin.")
        }
    }

    private var notificationsSection: some View {
        Section {
            Toggle("Bildirimler", isOn: binding(\.notificationsEnabled))

            if appSettings.notificationsEnabled {
                Toggle(isOn: binding(\.dailySummaryReminder)) {
                    settingLabel("Günlük özet hatırlatması", "Her akşam 21:00")
                }
                Toggle(isOn: binding(\.weeklySummaryReminder)) {
                    settingLabel("Haftalık özet hatırlatması", "Pazar 20:00")
                }
                Toggle(isOn: binding(\.morningTipReminder)) {
                    settingLabel("Günün bilgisi", "Her sabah 09:00")
                }
                Toggle(isOn: binding(\.bedtimeWarnings)) {
                    settingLabel("Yatış saati hatırlatması", "Her çocuğun yatış saatinden 30 dk önce")
                }
                Toggle(isOn: binding(\.eveningCheckReminder)) {
                    settingLabel("Akşam kayıt hatırlatması", "O gün hiç kayıt yoksa bir kez hatırlatır")
                }
                if appSettings.eveningCheckReminder {
                    DatePicker("Hatırlatma saati", selection: eveningTimeBinding, displayedComponents: .hourAndMinute)
                }
                Toggle(isOn: binding(\.mediaPlanReminders)) {
                    settingLabel("Aile medya planı hatırlatmaları", "Planınızdaki ekransız zamanlar başlarken")
                }
            }

            if appSettings.notificationsEnabled && notificationManager.authorizationStatus == .notDetermined {
                Button {
                    Task {
                        await notificationManager.requestAuthorizationIfNeeded()
                        await rescheduleNotifications()
                    }
                } label: {
                    Label("Hatırlatmalara İzin Ver", systemImage: "bell.badge")
                }
            }

            if appSettings.notificationsEnabled && notificationManager.authorizationStatus == .denied {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Bildirim izni kapalı", systemImage: "bell.slash.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    Text("Hatırlatmaların gelmesi için telefonun Ayarlar uygulamasından bu uygulamaya bildirim izni verin.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Telefon Ayarlarını Aç") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(.subheadline)
                }
                .padding(.vertical, 4)
            }
        } header: {
            Text("Bildirimler")
        } footer: {
            Text("Hatırlatmalar bu telefonda oluşturulur; internete bir şey gönderilmez.")
        }
        .task { await notificationManager.refreshAuthorizationStatus() }
    }

    private var appearanceSection: some View {
        Section {
            Picker("Tema", selection: $appSettings.themeMode) {
                Text("Sistem").tag("system")
                Text("Açık").tag("light")
                Text("Koyu").tag("dark")
            }
        } header: {
            Text("Görünüm")
        }
    }

    private var dataSection: some View {
        Section {
            Button {
                exportAll()
            } label: {
                Label("Verileri Dışa Aktar (CSV)", systemImage: "square.and.arrow.up")
            }

            Button(role: .destructive) {
                showClearConfirm = true
            } label: {
                Label("Tüm Verileri Temizle", systemImage: "trash")
            }
        } header: {
            Text("Veri Yönetimi")
        } footer: {
            Text("Tüm bilgiler yalnızca bu cihazda saklanır. Dışa aktarılan dosya, yalnızca sizin seçtiğiniz uygulamayla paylaşılır.")
        }
    }

    private var aboutSection: some View {
        Section {
            NavigationLink {
                PrivacyPolicyView()
            } label: {
                Label("Gizlilik Politikası", systemImage: "hand.raised.fill")
            }
            NavigationLink {
                TermsOfUseView()
            } label: {
                Label("Kullanım Şartları", systemImage: "doc.text.fill")
            }
            NavigationLink {
                AcademicSourcesView()
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Akademik Kaynaklar", systemImage: "books.vertical.fill")
                    Text("AAP (2016), DSÖ (2019), Kanada Pediatri Derneği (2017) ve hakemli dergilerde yayımlanmış çalışmalar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            NavigationLink {
                WhatsNewView(isSheet: false)
            } label: {
                Label("Neler Değişti", systemImage: "sparkles")
            }
            Button {
                LaunchSheetCoordinator.shared.requestOnboardingReplay()
            } label: {
                Label("Tanıtımı Yeniden Göster", systemImage: "play.rectangle")
            }
            HStack {
                Label("Sürüm", systemImage: "info.circle")
                Spacer()
                Text(ReleaseNotes.versionText)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        } header: {
            Text("Hakkında")
        } footer: {
            AppSignature()
                .padding(.top, 24)
                .padding(.bottom, 8)
        }
    }

    // MARK: - Yardımcılar

    private func settingLabel(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    /// Anahtar değişince ayar kaydedilir ve bildirimler yeniden kurulur.
    private func binding(_ keyPath: ReferenceWritableKeyPath<AppSettingsManager, Bool>) -> Binding<Bool> {
        Binding(
            get: { appSettings[keyPath: keyPath] },
            set: { newValue in
                appSettings[keyPath: keyPath] = newValue
                Task {
                    if newValue { await notificationManager.requestAuthorizationIfNeeded() }
                    await rescheduleNotifications()
                }
            }
        )
    }

    private func rescheduleNotifications() async {
        await notificationManager.rescheduleAll(preferences: appSettings.notificationPreferences,
                                                children: children,
                                                context: modelContext)
    }

    /// Bir modelin tüm kayıtlarını tek tek siler (toplu silme yerine; ilişkisiz modellerde güvenli yol).
    private func deleteAll<T: PersistentModel>(_ type: T.Type) throws {
        let items = try modelContext.fetch(FetchDescriptor<T>())
        for item in items { modelContext.delete(item) }
    }

    private func deleteChild(_ child: ChildProfile) {
        do {
            try ChildDataCleaner.delete(child, in: modelContext)
        } catch {
            errorMessage = "Profil silinemedi: \(error.localizedDescription)"
        }
    }

    private func exportAll() {
        guard !sessions.isEmpty else {
            showExportEmpty = true
            return
        }
        let names = Dictionary(children.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        if let url = ExportHelper.exportAllSessions(sessions, childNames: names) {
            exportURL = ExportFile(url: url)
        } else {
            errorMessage = "Dışa aktarma dosyası oluşturulamadı."
        }
    }

    private func clearAllData() {
        do {
            try deleteAll(ContentRatingData.self)
            try deleteAll(ScreenSession.self)
            try deleteAll(AnalysisReport.self)
            try deleteAll(CourseSchedule.self)
            try deleteAll(ScreenFreeActivity.self)
            try deleteAll(ScreenFreeDayMark.self)
            try deleteAll(MediaPlan.self)
            try deleteAll(ChildProfile.self)
            try deleteAll(DailyTip.self)
            try deleteAll(QuickTemplateModel.self)
            try deleteAll(AppSettings.self)
            try modelContext.save()
        } catch {
            errorMessage = "Veriler tamamen silinemedi: \(error.localizedDescription)"
        }

        // Dışa aktarılmış geçici dosyalar
        let tmp = FileManager.default.temporaryDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) {
            for file in files where ["csv", "txt", "pdf"].contains(file.pathExtension.lowercased()) {
                try? FileManager.default.removeItem(at: file)
            }
        }

        // Cihazdaki tercihler ve ipucu geçmişi
        appSettings.resetAll()
        AppRouter.shared.selectedChildId = nil
        notificationManager.cancelAll()
        QuickTemplateModel.seedDefaultsIfNeeded(in: modelContext)
        Task {
            await notificationManager.rescheduleAll(preferences: appSettings.notificationPreferences, children: [])
        }
    }
}

struct ExportFile: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - Child Detail View
struct ChildDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var child: ChildProfile
    @State private var showEditor = false
    @State private var showCourseEditor = false
    @State private var editingCourse: CourseSchedule?
    @State private var editingSession: ScreenSession?
    @State private var showDeleteAlert = false
    @State private var isDeleting = false
    @State private var errorMessage: String?
    @Query(sort: \ScreenSession.startTime, order: .reverse) private var sessions: [ScreenSession]

    private var recentSessions: [ScreenSession] {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return Array(sessions.filter { $0.childId == child.id && $0.endTime >= weekAgo }.prefix(20))
    }

    private var sortedCourses: [CourseSchedule] {
        child.courses.sorted {
            if $0.dayOfWeek != $1.dayOfWeek { return $0.dayOfWeek < $1.dayOfWeek }
            let cal = Calendar.current
            let a = cal.component(.hour, from: $0.startTime) * 60 + cal.component(.minute, from: $0.startTime)
            let b = cal.component(.hour, from: $1.startTime) * 60 + cal.component(.minute, from: $1.startTime)
            return a < b
        }
    }

    var body: some View {
        if isDeleting || child.modelContext == nil {
            // Silme sırasında silinmiş nesneye erişilmesin
            ProgressView()
        } else {
            detailForm
        }
    }

    private var detailForm: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: child.avatarName)
                        .font(.largeTitle)
                        .foregroundStyle(.blue)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(child.name)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(child.gender == "Diğer" ? child.ageText : "\(child.ageText) • \(child.gender)")
                            .foregroundStyle(.secondary)
                        Text("Doğum: \(child.birthDate.formatted(date: .long, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                Stepper("Günlük Limit: \(child.dailyLimitMinutes) dk", value: $child.dailyLimitMinutes, in: 5...180, step: 5)
                DatePicker("Yatış Saati", selection: $child.bedtime, displayedComponents: .hourAndMinute)
                DatePicker("Uyanış Saati", selection: $child.wakeTime, displayedComponents: .hourAndMinute)
                Picker("Mizaj", selection: $child.temperament) {
                    ForEach(TemperamentType.allCases, id: \.self) { type in
                        Text(type.displayName).tag(type)
                    }
                }
            } header: {
                Text("Ekran Ayarları")
            } footer: {
                if let guide = child.guidelineMaxMinutes {
                    Text(guide == 0
                         ? "2 yaş altında görüntülü görüşme dışında ekran önerilmez (AAP 2016; DSÖ 2019)."
                         : "2-5 yaş için önerilen üst sınır günde 60 dakikadır (AAP 2016; DSÖ 2019).")
                } else {
                    Text("Bu yaş için uyku, hareket ve aile zamanını koruyan bir sınır belirleyin (AAP 2016).")
                }
            }

            Section {
                if sortedCourses.isEmpty {
                    Text("Henüz kurs eklenmemiş")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sortedCourses) { course in
                        Button {
                            editingCourse = course
                        } label: {
                            CourseRowView(course: course)
                                .foregroundStyle(.primary)
                        }
                    }
                    .onDelete { indexSet in
                        let toDelete = indexSet.map { sortedCourses[$0] }
                        child.courses.removeAll { c in toDelete.contains(where: { $0.id == c.id }) }
                        toDelete.forEach { modelContext.delete($0) }
                        save()
                    }
                }
                Button {
                    showCourseEditor = true
                } label: {
                    Label("Kurs Ekle", systemImage: "plus.circle.fill")
                }
            } header: {
                Text("Haftalık Kurs Programı")
            }

            Section {
                if recentSessions.isEmpty {
                    Text("Son 7 günde izleme yok")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(recentSessions) { session in
                        Button {
                            editingSession = session
                        } label: {
                            SessionRowView(session: session)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                deleteSession(session)
                            } label: {
                                Label("Sil", systemImage: "trash")
                            }
                        }
                    }
                }
            } header: {
                Text("Son 7 Gün")
            } footer: {
                if !recentSessions.isEmpty {
                    Text("Düzenlemek için kayda dokunun, silmek için sola kaydırın.")
                }
            }

            Section {
                Button("Profili Düzenle") {
                    showEditor = true
                }
                Button(role: .destructive) {
                    showDeleteAlert = true
                } label: {
                    Text("Profili Sil")
                }
            }
        }
        .navigationTitle(child.name)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { save() }
        .sheet(isPresented: $showEditor) {
            ChildProfileEditorView(child: child)
        }
        .sheet(isPresented: $showCourseEditor) {
            CourseDetailEditorView(child: child)
        }
        .sheet(item: $editingCourse) { course in
            CourseDetailEditorView(child: child, course: course)
        }
        .sheet(item: $editingSession) { session in
            SessionEditorView(session: session)
        }
        .alert("\(child.name) profili silinsin mi?", isPresented: $showDeleteAlert) {
            Button("Sil", role: .destructive) { deleteChild() }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Bu çocuğa ait tüm izleme kayıtları, raporlar ve kurslar da kalıcı olarak silinir. Bu işlem geri alınamaz.")
        }
        .alert("İşlem tamamlanamadı", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func save() {
        guard !isDeleting, child.modelContext != nil else { return }
        do {
            try modelContext.save()
        } catch {
            errorMessage = "Değişiklikler kaydedilemedi: \(error.localizedDescription)"
        }
    }

    private func deleteSession(_ session: ScreenSession) {
        if let rating = session.contentRating { modelContext.delete(rating) }
        modelContext.delete(session)
        save()
    }

    /// Önce ekran kapanır, ardından veriler silinir (silinmiş profile erişip çökmemek için).
    private func deleteChild() {
        let target = child
        let context = modelContext
        isDeleting = true
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 600_000_000)
            try? ChildDataCleaner.delete(target, in: context)
        }
    }
}

struct CourseRowView: View {
    let course: CourseSchedule
    
    private var dayName: String {
        let days = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
        return days[min(max(course.dayOfWeek, 1), 7) - 1]
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(course.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Spacer()
                
                Text(dayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.2))
                    .clipShape(Capsule())
            }
            
            HStack {
                Image(systemName: "clock")
                Text("\(course.startTime.formatted(date: .omitted, time: .shortened)) - \(course.endTime.formatted(date: .omitted, time: .shortened))")
                
                Spacer()
                
                Image(systemName: "car")
                Text("Dönüş yolu \(course.travelTimeMinutes) dk")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            
            Text("Eve giriş: \(course.estimatedReturnTime.formatted(date: .omitted, time: .shortened))")
                .font(.caption)
                .foregroundStyle(.orange)
        }
        .padding(.vertical, 4)
    }
}

struct ChildSettingsRowView: View {
    let child: ChildProfile
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: child.avatarName)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(child.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text("\(child.ageText) • \(child.dailyLimitMinutes) dk/gün • Yatış: \(child.bedtime.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}
