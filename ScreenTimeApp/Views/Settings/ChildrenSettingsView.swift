import SwiftUI
import SwiftData
import UserNotifications

struct ChildrenSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appSettings: AppSettingsManager
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query private var settings: [AppSettings]
    @Query private var sessions: [ScreenSession]
    @State private var showAddChild = false
    @State private var showDeviceGuide = false
    @State private var exportURL: ExportFile?
    @State private var showClearConfirm = false
    @State private var showExportEmpty = false

    private var appSettingsData: AppSettings {
        settings.first ?? AppSettings()
    }

    var body: some View {
        NavigationStack {
            List {
                // Çocuklar
                Section {
                    if children.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "person.badge.plus")
                                .font(.system(size: 40))
                                .foregroundStyle(.secondary)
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
                        }
                        .onDelete(perform: deleteChildren)

                        Button {
                            showAddChild = true
                        } label: {
                            Label("Çocuk Ekle", systemImage: "plus.circle.fill")
                        }
                    }
                } header: {
                    Text("Çocuk Profilleri")
                }

                // Cihaz güvenliği
                Section {
                    Button {
                        showDeviceGuide = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "lock.shield.fill")
                                .font(.title2)
                                .foregroundStyle(.purple)
                                .frame(width: 40)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Cihaz Güvenlik Rehberi")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundStyle(.primary)
                                Text("Çocuğunuzun kullandığı cihazlarda ebeveyn denetimini adım adım kurun")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                } header: {
                    Text("Cihaz Güvenliği")
                }

                // İzleme ekleme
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

                // Uygulama ayarları
                Section {
                    Toggle("Bildirimler", isOn: Binding(
                        get: { appSettings.notificationsEnabled },
                        set: { newValue in
                            appSettings.notificationsEnabled = newValue
                            updateSettings { $0.notificationsEnabled = newValue }
                            if !newValue {
                                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                            }
                        }
                    ))

                    Toggle("Otomatik Analiz", isOn: Binding(
                        get: { appSettingsData.autoAnalysisEnabled },
                        set: { newValue in updateSettings { $0.autoAnalysisEnabled = newValue } }
                    ))

                    Toggle("Birlikte İzleme Hatırlatmaları", isOn: Binding(
                        get: { appSettingsData.coViewingReminders },
                        set: { newValue in updateSettings { $0.coViewingReminders = newValue } }
                    ))

                    Toggle("Uyku Uyarıları", isOn: Binding(
                        get: { appSettingsData.bedtimeWarnings },
                        set: { newValue in updateSettings { $0.bedtimeWarnings = newValue } }
                    ))

                    Toggle("Ebeveyn Meşgulken Kullanım Uyarıları", isOn: Binding(
                        get: { appSettingsData.instrumentalUseWarnings },
                        set: { newValue in updateSettings { $0.instrumentalUseWarnings = newValue } }
                    ))

                    Toggle("Kardeş Programı Çakışma Uyarıları", isOn: Binding(
                        get: { appSettingsData.siblingConflictAlerts },
                        set: { newValue in updateSettings { $0.siblingConflictAlerts = newValue } }
                    ))

                    Picker("Tema", selection: Binding(
                        get: { appSettings.themeMode },
                        set: { newValue in
                            appSettings.themeMode = newValue
                            updateSettings { $0.themeMode = newValue }
                        }
                    )) {
                        Text("Sistem").tag("system")
                        Text("Açık").tag("light")
                        Text("Koyu").tag("dark")
                    }
                } header: {
                    Text("Uygulama Ayarları")
                }

                // Veri yönetimi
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

                // Hakkında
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
                            Text("AAP (2016), DSÖ (2019), Kanada Pediatri Derneği (2017), T.C. Sağlık Bakanlığı HSGM, MEB · 15+ hakemli bilimsel çalışma")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Hakkında")
                } footer: {
                    AppSignature()
                        .padding(.top, 24)
                        .padding(.bottom, 8)
                }
            }
            .navigationTitle("Ayarlar")
            .sheet(isPresented: $showAddChild) {
                ChildProfileEditorView()
            }
            .sheet(isPresented: $showDeviceGuide) {
                DeviceSetupGuideView()
            }
            .sheet(item: $exportURL) { file in
                ShareSheet(items: [file.url])
            }
            .alert("Dışa aktarılacak kayıt yok", isPresented: $showExportEmpty) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Önce izleme kaydı ekleyin.")
            }
            .confirmationDialog("Tüm veriler silinsin mi?", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("Tümünü Kalıcı Olarak Sil", role: .destructive) { clearAllData() }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Çocuk profilleri, izleme kayıtları, raporlar, kurslar ve şablonlar bu cihazdan kalıcı olarak silinir. Bu işlem geri alınamaz.")
            }
        }
    }

    private func updateSettings(_ update: (AppSettings) -> Void) {
        let target: AppSettings
        if let existing = settings.first {
            target = existing
        } else {
            target = AppSettings()
            modelContext.insert(target)
        }
        update(target)
        target.updatedAt = Date()
        try? modelContext.save()
    }

    private func deleteChildren(at offsets: IndexSet) {
        for index in offsets {
            let child = children[index]
            let childId = child.id
            for session in sessions where session.childId == childId {
                modelContext.delete(session)
            }
            if let reports = try? modelContext.fetch(FetchDescriptor<AnalysisReport>(predicate: #Predicate { $0.childId == childId })) {
                reports.forEach { modelContext.delete($0) }
            }
            modelContext.delete(child)
        }
        try? modelContext.save()
    }

    private func exportAll() {
        guard !sessions.isEmpty else {
            showExportEmpty = true
            return
        }
        let names = Dictionary(uniqueKeysWithValues: children.map { ($0.id, $0.name) })
        if let url = ExportHelper.exportAllSessions(sessions, childNames: names) {
            exportURL = ExportFile(url: url)
        }
    }

    private func clearAllData() {
        try? modelContext.delete(model: ScreenSession.self)
        try? modelContext.delete(model: AnalysisReport.self)
        try? modelContext.delete(model: CourseSchedule.self)
        try? modelContext.delete(model: ChildProfile.self)
        try? modelContext.delete(model: DailyTip.self)
        try? modelContext.delete(model: ContentRatingData.self)
        try? modelContext.delete(model: QuickTemplateModel.self)
        try? modelContext.save()
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        UserDefaults.standard.set(false, forKey: "quickTemplates.seeded.v1")
        QuickTemplateModel.seedDefaultsIfNeeded(in: modelContext)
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
    @State private var showDeleteAlert = false
    @Query private var sessions: [ScreenSession]

    private var recentSessions: [ScreenSession] {
        let weekAgo = Date().addingTimeInterval(-7 * 24 * 3600)
        let filtered = sessions.filter { $0.childId == child.id && $0.startTime >= weekAgo }
        let sorted = filtered.sorted { $0.startTime > $1.startTime }
        return Array(sorted.prefix(10))
    }

    var body: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: child.avatarName)
                        .font(.system(size: 50))
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(child.name)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("\(child.age) yaş • \(child.gender)")
                            .foregroundStyle(.secondary)
                        Text("Doğum: \(child.birthDate.formatted(date: .long, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                Stepper("Günlük Limit: \(child.dailyLimitMinutes) dk", value: $child.dailyLimitMinutes, in: 10...120, step: 5)
                DatePicker("Yatış Saati", selection: $child.bedtime, displayedComponents: .hourAndMinute)
                DatePicker("Uyanış Saati", selection: $child.wakeTime, displayedComponents: .hourAndMinute)
                Picker("Mizaj", selection: $child.temperament) {
                    ForEach(TemperamentType.allCases, id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
            } header: {
                Text("Ekran Ayarları")
            } footer: {
                Text("2-5 yaş için önerilen üst sınır günde 60 dakikadır (AAP, 2016; DSÖ, 2019).")
            }

            Section {
                if child.courses.isEmpty {
                    Text("Henüz kurs eklenmemiş")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(child.courses) { course in
                        Button {
                            editingCourse = course
                        } label: {
                            CourseRowView(course: course)
                                .foregroundStyle(.primary)
                        }
                    }
                    .onDelete { indexSet in
                        let toDelete = indexSet.map { child.courses[$0] }
                        child.courses.remove(atOffsets: indexSet)
                        toDelete.forEach { modelContext.delete($0) }
                        try? modelContext.save()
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
                        SessionRowView(session: session)
                    }
                }
            } header: {
                Text("Son 7 Gün")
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
        .sheet(isPresented: $showEditor) {
            ChildProfileEditorView(child: child)
        }
        .sheet(isPresented: $showCourseEditor) {
            CourseDetailEditorView(child: child)
        }
        .sheet(item: $editingCourse) { course in
            CourseDetailEditorView(child: child, course: course)
        }
        .alert("\(child.name) profili silinsin mi?", isPresented: $showDeleteAlert) {
            Button("Sil", role: .destructive) { deleteChild() }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Bu çocuğa ait tüm izleme kayıtları ve raporlar da kalıcı olarak silinir.")
        }
    }

    private func deleteChild() {
        let childId = child.id
        for session in sessions where session.childId == childId {
            modelContext.delete(session)
        }
        if let reports = try? modelContext.fetch(FetchDescriptor<AnalysisReport>(predicate: #Predicate { $0.childId == childId })) {
            reports.forEach { modelContext.delete($0) }
        }
        modelContext.delete(child)
        try? modelContext.save()
        dismiss()
    }
}
struct CourseRowView: View {
    let course: CourseSchedule
    
    private var dayName: String {
        let days = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
        return days[course.dayOfWeek - 1]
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
                Text("\(course.travelTimeMinutes) dk")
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
                
                Text("\(child.age) yaş • \(child.dailyLimitMinutes) dk/gün • Yatış: \(child.bedtime.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
