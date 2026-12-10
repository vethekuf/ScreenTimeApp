import SwiftUI
import SwiftData

struct ChildProfileEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var children: [ChildProfile]
    
    @State private var name = ""
    @State private var birthDate = Date()
    @State private var gender = "Kız"
    @State private var dailyLimitMinutes = 30
    @State private var bedtime = Calendar.current.date(bySettingHour: 20, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var wakeTime = Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var temperament: TemperamentType = .balanced
    @State private var selectedAvatar = "person.circle.fill"
    @State private var editingChild: ChildProfile?

    init(child: ChildProfile? = nil) {
        _editingChild = State(initialValue: child)
    }
    
    let avatars = [
        "person.circle.fill", "heart.circle.fill", "star.circle.fill",
        "moon.circle.fill", "sun.max.circle.fill", "cloud.circle.fill",
        "leaf.circle.fill", "flame.circle.fill", "bolt.circle.fill",
        "hare.fill", "tortoise.fill", "bird.fill"
    ]
    
    var isEditing: Bool {
        editingChild != nil
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Avatar Selection
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(avatars, id: \.self) { avatar in
                                Button {
                                    selectedAvatar = avatar
                                } label: {
                                    Image(systemName: avatar)
                                        .font(.system(size: 40))
                                        .foregroundStyle(selectedAvatar == avatar ? Color.white : Color.blue)
                                        .frame(width: 70, height: 70)
                                        .background(
                                            Circle()
                                                .fill(selectedAvatar == avatar ? Color.blue : Color(.systemGray5))
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                } header: {
                    Text("Profil Simgesi Seçin")
                }
                
                // Basic Info
                Section {
                    TextField("İsim", text: $name)
                    
                    DatePicker("Doğum Tarihi", selection: $birthDate, displayedComponents: .date)
                    
                    Picker("Cinsiyet", selection: $gender) {
                        Text("Kız").tag("Kız")
                        Text("Erkek").tag("Erkek")
                        Text("Diğer").tag("Diğer")
                    }
                    
                    Stepper("Günlük Ekran Limiti: \(dailyLimitMinutes) dk", value: $dailyLimitMinutes, in: 10...120, step: 5)
                } header: {
                    Text("Temel Bilgiler")
                }
                
                // Sleep Schedule
                Section {
                    DatePicker("Yatış Saati", selection: $bedtime, displayedComponents: .hourAndMinute)
                    DatePicker("Uyanış Saati", selection: $wakeTime, displayedComponents: .hourAndMinute)
                } header: {
                    Text("Uyku Programı")
                }
                
                // Temperament
                Section {
                    Picker("Mizaj Tipi", selection: $temperament) {
                        ForEach(TemperamentType.allCases) { type in
                            VStack(alignment: .leading) {
                                Text(type.rawValue)
                                    .font(.subheadline)
                                Text(type.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .tag(type)
                        }
                    }
                } header: {
                    Text("Mizaj / Kişilik")
                } footer: {
                    Text("Mizaj, çocukların ekran tepkilerini ve uygun stratejileri belirlemeye yardımcı olur.")
                }
                
                // Save Button
                Section {
                    Button {
                        saveChild()
                    } label: {
                        HStack {
                            Spacer()
                            Text(isEditing ? "Güncelle" : "Çocuk Ekle")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .buttonStyle(.borderedProminent)
                    .listRowBackground(Color.clear)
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
    
    private func saveChild() {
        if let editing = editingChild {
            // Update existing
            editing.name = name.trimmingCharacters(in: .whitespaces)
            editing.birthDate = birthDate
            editing.gender = gender
            editing.dailyLimitMinutes = dailyLimitMinutes
            editing.bedtime = bedtime
            editing.wakeTime = wakeTime
            editing.temperament = temperament
            editing.avatarName = selectedAvatar
            editing.updatedAt = Date()
        } else {
            // Create new
            let child = ChildProfile(
                name: name.trimmingCharacters(in: .whitespaces),
                birthDate: birthDate,
                gender: gender,
                dailyLimitMinutes: dailyLimitMinutes,
                temperament: temperament
            )
            child.avatarName = selectedAvatar
            child.bedtime = bedtime
            child.wakeTime = wakeTime
            modelContext.insert(child)
        }
        
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Course Editor
struct CourseEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var child: ChildProfile
    @State private var showAddCourse = false
    
    var body: some View {
        NavigationStack {
            List {
                if child.courses.isEmpty {
                    ContentUnavailableView(
                        "Henüz kurs yok",
                        systemImage: "calendar.badge.plus",
                        description: Text("İlk kursu eklemek için sağ üstteki + düğmesine dokunun")
                    )
                } else {
                    ForEach(child.courses) { course in
                        NavigationLink {
                            CourseDetailEditorView(child: child, course: course)
                        } label: {
                            CourseRowView(course: course)
                        }
                    }
                    .onDelete { indexSet in
                        child.courses.remove(atOffsets: indexSet)
                    }
                }
            }
            .navigationTitle("\(child.name) - Kurslar")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddCourse = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .sheet(isPresented: $showAddCourse) {
                CourseDetailEditorView(child: child)
            }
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
                    
                    Stepper("Gidiş-Dönüş Süresi: \(travelTimeMinutes) dk", value: $travelTimeMinutes, in: 0...120, step: 5)
                } header: {
                    Text("Kurs Bilgileri")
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
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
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