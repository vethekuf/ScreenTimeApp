import SwiftUI
import SwiftData

struct ChildProfileEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]

    @State private var name = ""
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -3, to: Date()) ?? Date()
    @State private var gender = "Diğer"
    @State private var dailyLimitMinutes = 30
    @State private var bedtime = Calendar.current.date(bySettingHour: 20, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var wakeTime = Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var temperament: TemperamentType = .balanced
    @State private var selectedAvatar = "person.circle.fill"
    @State private var editingChild: ChildProfile?
    @State private var showDuplicateWarning = false
    @State private var saveError: String?

    init(child: ChildProfile? = nil) {
        _editingChild = State(initialValue: child)
    }

    let avatars = [
        "person.circle.fill", "heart.circle.fill", "star.circle.fill",
        "moon.circle.fill", "sun.max.circle.fill", "cloud.circle.fill",
        "leaf.circle.fill", "flame.circle.fill", "bolt.circle.fill",
        "hare.fill", "tortoise.fill", "bird.fill"
    ]

    private let avatarNames: [String: String] = [
        "person.circle.fill": "Kişi", "heart.circle.fill": "Kalp", "star.circle.fill": "Yıldız",
        "moon.circle.fill": "Ay", "sun.max.circle.fill": "Güneş", "cloud.circle.fill": "Bulut",
        "leaf.circle.fill": "Yaprak", "flame.circle.fill": "Alev", "bolt.circle.fill": "Şimşek",
        "hare.fill": "Tavşan", "tortoise.fill": "Kaplumbağa", "bird.fill": "Kuş"
    ]

    var isEditing: Bool {
        editingChild != nil
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 0-18 yaş arası doğum tarihi seçilebilir
    private var birthRange: ClosedRange<Date> {
        let now = Date()
        let oldest = Calendar.current.date(byAdding: .year, value: -18, to: now) ?? now
        return oldest...now
    }

    private var hasDuplicateName: Bool {
        children.contains { other in
            other.id != editingChild?.id &&
            other.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == trimmedName.lowercased()
        }
    }

    private var previewAge: Int {
        max(0, Calendar.current.dateComponents([.year], from: birthDate, to: Date()).year ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(avatars, id: \.self) { avatar in
                                Button {
                                    selectedAvatar = avatar
                                } label: {
                                    Image(systemName: avatar)
                                        .font(.largeTitle)
                                        .foregroundStyle(selectedAvatar == avatar ? Color.white : Color.blue)
                                        .frame(width: 70, height: 70)
                                        .background(
                                            Circle()
                                                .fill(selectedAvatar == avatar ? Color.blue : Color(.systemGray5))
                                        )
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(avatarNames[avatar] ?? "Simge")
                                .accessibilityAddTraits(selectedAvatar == avatar ? .isSelected : [])
                            }
                        }
                        .padding(.vertical, 8)
                    }
                } header: {
                    Text("Profil Simgesi Seçin")
                }

                Section {
                    TextField("İsim", text: $name)
                        .textInputAutocapitalization(.words)

                    DatePicker("Doğum Tarihi", selection: $birthDate, in: birthRange, displayedComponents: .date)

                    Picker("Cinsiyet", selection: $gender) {
                        Text("Kız").tag("Kız")
                        Text("Erkek").tag("Erkek")
                        Text("Belirtmek istemiyorum").tag("Diğer")
                    }

                    Stepper("Günlük Ekran Limiti: \(dailyLimitMinutes) dk", value: $dailyLimitMinutes, in: 5...180, step: 5)
                } header: {
                    Text("Temel Bilgiler")
                } footer: {
                    if previewAge < 2 {
                        Text("2 yaş altında görüntülü görüşme dışında ekran önerilmez (AAP 2016, DSÖ 2019).")
                    } else if previewAge <= 5 {
                        Text("2-5 yaş için önerilen üst sınır günde en fazla 60 dakikadır (AAP 2016, DSÖ 2019).")
                    } else {
                        Text("Bu yaş için sabit bir dakika sınırı yerine uyku, hareket ve aile zamanını koruyan bir plan önerilir (AAP 2016).")
                    }
                }

                Section {
                    DatePicker("Yatış Saati", selection: $bedtime, displayedComponents: .hourAndMinute)
                    DatePicker("Uyanış Saati", selection: $wakeTime, displayedComponents: .hourAndMinute)
                } header: {
                    Text("Uyku Programı")
                } footer: {
                    Text("Yatış saati, “yatmadan önce ekran” uyarıları ve isteğe bağlı yatış hatırlatması için kullanılır.")
                }

                Section {
                    Picker("Mizaj", selection: $temperament) {
                        ForEach(TemperamentType.allCases) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    Text(temperament.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Mizaj / Kişilik")
                } footer: {
                    Text("İsteğe bağlıdır; yalnızca profilde not olarak saklanır.")
                }

                Section {
                    Button {
                        attemptSave()
                    } label: {
                        HStack {
                            Spacer()
                            Text(isEditing ? "Güncelle" : "Çocuk Ekle")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(trimmedName.isEmpty)
                    .buttonStyle(.borderedProminent)
                    .listRowBackground(Color.clear)
                } footer: {
                    if hasDuplicateName {
                        Text("Bu isimde bir çocuk zaten kayıtlı. Karışmaması için farklı bir isim (ör. soyadının ilk harfi) kullanabilirsiniz.")
                            .foregroundStyle(.orange)
                    }
                }
            }
            .navigationTitle(isEditing ? "Profili Düzenle" : "Yeni Çocuk")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
            }
            .onAppear {
                if let child = editingChild {
                    loadChildData(child)
                }
            }
            .alert("Aynı isimde çocuk var", isPresented: $showDuplicateWarning) {
                Button("Yine de Kaydet") { saveChild() }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("“\(trimmedName)” adında bir profil zaten var. İki profil listelerde karışabilir.")
            }
            .alert("Kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    private func loadChildData(_ child: ChildProfile) {
        name = child.name
        birthDate = child.birthDate
        gender = child.gender
        dailyLimitMinutes = child.dailyLimitMinutes
        bedtime = child.bedtime
        wakeTime = child.wakeTime
        temperament = child.temperament
        selectedAvatar = child.avatarName
    }

    private func attemptSave() {
        if hasDuplicateName {
            showDuplicateWarning = true
        } else {
            saveChild()
        }
    }

    private func saveChild() {
        var newChild: ChildProfile?
        if let editing = editingChild {
            editing.name = trimmedName
            editing.birthDate = birthDate
            editing.gender = gender
            editing.dailyLimitMinutes = dailyLimitMinutes
            editing.bedtime = bedtime
            editing.wakeTime = wakeTime
            editing.temperament = temperament
            editing.avatarName = selectedAvatar
            editing.updatedAt = Date()
        } else {
            let child = ChildProfile(
                name: trimmedName,
                birthDate: birthDate,
                gender: gender,
                dailyLimitMinutes: dailyLimitMinutes,
                temperament: temperament
            )
            child.avatarName = selectedAvatar
            child.bedtime = bedtime
            child.wakeTime = wakeTime
            modelContext.insert(child)
            newChild = child
        }

        do {
            try modelContext.save()
            if let newChild {
                // Yeni eklenen çocuk ana sayfada seçili gelsin
                AppRouter.shared.selectedChildId = newChild.id
            }
            dismiss()
        } catch {
            if let newChild { modelContext.delete(newChild) }
            saveError = "Profil kaydedilemedi: \(error.localizedDescription)"
        }
    }
}
struct CourseDetailEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    var child: ChildProfile
    var course: CourseSchedule?
    
    @State private var name = ""
    @State private var dayOfWeek = 1
    @State private var startTime = Calendar.current.date(bySettingHour: 17, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var endTime = Calendar.current.date(bySettingHour: 18, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var location = ""
    @State private var travelTimeMinutes = 15
    
    var isEditing: Bool { course != nil }

    /// Yalnızca saat/dakika karşılaştırılır
    private var timesValid: Bool {
        let cal = Calendar.current
        let s = cal.component(.hour, from: startTime) * 60 + cal.component(.minute, from: startTime)
        let e = cal.component(.hour, from: endTime) * 60 + cal.component(.minute, from: endTime)
        return e > s
    }
    
    private let dayNames = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Kurs Adı", text: $name)
                    
                    Picker("Gün", selection: $dayOfWeek) {
                        ForEach(1...7, id: \.self) { day in
                            Text(dayNames[day - 1])
                                .tag(day)
                        }
                    }
                    
                    DatePicker("Başlangıç", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("Bitiş", selection: $endTime, displayedComponents: .hourAndMinute)
                    
                    TextField("Konum", text: $location)
                    
                    Stepper("Eve Dönüş Yolu: \(travelTimeMinutes) dk", value: $travelTimeMinutes, in: 0...120, step: 5)
                } header: {
                    Text("Kurs Bilgileri")
                } footer: {
                    if !timesValid {
                        Text("Bitiş saati başlangıçtan sonra olmalı.").foregroundStyle(.red)
                    }
                }
                
                Section {
                    Button {
                        saveCourse()
                    } label: {
                        HStack {
                            Spacer()
                            Text(isEditing ? "Güncelle" : "Ekle")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || !timesValid)
                    .buttonStyle(.borderedProminent)
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle(isEditing ? "Kurs Düzenle" : "Yeni Kurs")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
            }
            .onAppear {
                if let course = course {
                    loadCourseData(course)
                }
            }
        }
    }
    
    private func loadCourseData(_ course: CourseSchedule) {
        name = course.name
        dayOfWeek = course.dayOfWeek
        startTime = course.startTime
        endTime = course.endTime
        location = course.location
        travelTimeMinutes = course.travelTimeMinutes
    }
    
    private func saveCourse() {
        if let editing = course {
            editing.name = name.trimmingCharacters(in: .whitespaces)
            editing.dayOfWeek = dayOfWeek
            editing.startTime = startTime
            editing.endTime = endTime
            editing.location = location
            editing.travelTimeMinutes = travelTimeMinutes
        } else {
            let newCourse = CourseSchedule(
                name: name.trimmingCharacters(in: .whitespaces),
                dayOfWeek: dayOfWeek,
                startTime: startTime,
                endTime: endTime,
                location: location,
                travelTimeMinutes: travelTimeMinutes,
                childId: child.id
            )
            child.courses.append(newCourse)
        }
        
        try? modelContext.save()
        dismiss()
    }
}