import SwiftUI
import SwiftData

struct ChildrenSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var children: [ChildProfile]
    @Query private var settings: [AppSettings]
    @State private var showAddChild = false
    @State private var showDeviceGuide = false
    @State private var selectedChild: ChildProfile?
    @State private var showChildEditor = false
    
    private var appSettingsData: AppSettings {
        settings.first ?? AppSettings()
    }
    
    var body: some View {
        NavigationStack {
            List {
                // Children Section
                Section {
                    if children.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "person.badge.plus")
                                .font(.system(size: 40))
                                .foregroundStyle(.secondary)
                            
                            Text("Henüz çocuk profili yok")
                                .font(.headline)
                            
                            Text("İzleme yapabilmek için en az bir çocuk profili oluşturun.")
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
                    }
                } header: {
                    Text("Çocuk Profilleri")
                }
                
                // Device Setup Guide
                Section {
                    Button {
                        // Navigate to DeviceSetupGuideView
                    } label: {
                        HStack {
                            Image(systemName: "iphone.gen3.radiowaves.left.and.right")
                                .font(.title2)
                                .foregroundStyle(.blue)
                                .frame(width: 40)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Cihaz Güvenlik Rehberi")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Text("4 cihaz (Tablet, TV, 2x iPhone) 15 dk sertleştirme")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Cihaz Güvenliği")
                }
                
                // App Settings
                Section {
                    Toggle("Bildirimler", isOn: Binding(
                        get: { appSettingsData.notificationsEnabled },
                        set: { newValue in updateSettings { $0.notificationsEnabled = newValue } }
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
                    
                    Toggle("Araçsal Kullanım Uyarıları", isOn: Binding(
                        get: { appSettingsData.instrumentalUseWarnings },
                        set: { newValue in updateSettings { $0.instrumentalUseWarnings = newValue } }
                    ))
                    
                    Toggle("Kardeş Çatışma Uyarıları", isOn: Binding(
                        get: { appSettingsData.siblingConflictAlerts },
                        set: { newValue in updateSettings { $0.siblingConflictAlerts = newValue } }
                    ))
                    
                    Picker("Tema", selection: Binding(
                        get: { appSettingsData.themeMode },
                        set: { newValue in updateSettings { $0.themeMode = newValue } }
                    )) {
                        Text("Sistem").tag("system")
                        Text("Açık").tag("light")
                        Text("Koyu").tag("dark")
                    }
                    
                    Picker("Dil", selection: Binding(
                        get: { appSettingsData.language },
                        set: { newValue in updateSettings { $0.language = newValue } }
                    )) {
                        Text("Türkçe").tag("tr")
                        Text("English").tag("en")
                    }
                } header: {
                    Text("Uygulama Ayarları")
                }
                
                // Data Management
                Section {
                    Button(role: .destructive) {
                        // Export data
                    } label: {
                        Label("Verileri Dışa Aktar", systemImage: "square.and.arrow.up")
                    }
                    
                    Button(role: .destructive) {
                        // Clear all data
                    } label: {
                        Label("Tüm Verileri Temizle", systemImage: "trash")
                    }
                } header: {
                    Text("Veri Yönetimi")
                }
                
                // About
                Section {
                    HStack {
                        Text("Sürüm")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    
                    Link("Gizlilik Politikası", destination: URL(string: "https://example.com/privacy")!)
                    Link("Kullanım Şartları", destination: URL(string: "https://example.com/terms")!)
                    Link("Akademik Kaynaklar", destination: URL(string: "https://example.com/sources")!)
                    
                    HStack {
                        Text("Kaynaklar")
                        Spacer()
                        Text("AAP, WHO, HSGM, TÜBİTAK, TRT, Academic Journals")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                } header: {
                    Text("Hakkında")
                }
            }
            .navigationTitle("Ayarlar")
            .sheet(isPresented: $showAddChild) {
                ChildProfileEditorView()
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
            modelContext.delete(child)
        }
        try? modelContext.save()
    }
}

// MARK: - Child Detail View
struct ChildDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var child: ChildProfile
    @State private var showEditor = false
    @State private var showCourseEditor = false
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
            // Profile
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
            
            // Settings
            Section {
                Stepper("Günlük Limit: \(child.dailyLimitMinutes) dk", value: $child.dailyLimitMinutes, in: 10...120, step: 5)
                
                DatePicker("Yatış Saati", selection: $child.bedtime, displayedComponents: .hourAndMinute)
                DatePicker("Uyanış Saati", selection: $child.wakeTime, displayedComponents: .hourAndMinute)
                
                Picker("Mizaj", selection: $child.temperament) {
                    ForEach(TemperamentType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
            } header: {
                Text("Ekran Ayarları")
            }
            
            // Courses
            Section {
                if child.courses.isEmpty {
                    Text("Henüz kurs eklenmemiş")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(child.courses) { course in
                        CourseRowView(course: course)
                    }
                    .onDelete { indexSet in
                        child.courses.remove(atOffsets: indexSet)
                    }
                }
                
                Button {
                    // Show course editor
                } label: {
                    Label("Kurs Ekle", systemImage: "plus.circle.fill")
                }
            } header: {
                Text("Haftalık Kurs Programı")
            }
            
            // Recent Activity
            Section {
                if recentSessions.isEmpty {
                    Text("Son 7 günde izleme yok")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(recentSessions)) { session in
                        SessionRowView(session: session)
                    }
                }
            } header: {
                Text("Son 7 Gün Aktivitesi")
            }
            
            // Actions
            Section {
                Button("Profili Düzenle") {
                    // Show editor
                }
                
                Button(role: .destructive) {
                    // Show delete alert
                } label: {
                    Text("Profil Sil")
                }
            }
        }
        .navigationTitle(child.name)
        .navigationBarTitleDisplayMode(.inline)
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

func deleteChildren(at offsets: IndexSet) {
    // Implementation would go here
}