import SwiftUI
import SwiftData

/// Ekransız etkinlik kaydını düzenleme ve silme ekranı. Kendi NavigationStack'i ile sheet içinde açılır.
struct ScreenFreeActivityEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]

    private let activity: ScreenFreeActivity
    /// Silme onayında gösterilir (silinen nesneye sonradan erişmemek için önceden alınır)
    private let summary: String

    @State private var childId: UUID
    @State private var category: ScreenFreeCategory
    @State private var selectedKey: String?
    @State private var customTitle: String
    @State private var startTime: Date
    @State private var minutes: Int
    @State private var durationUnknown: Bool
    @State private var companions: Set<ActivityCompanion>
    @State private var note: String
    @State private var showDeleteConfirm = false
    @State private var saveError: String?

    init(activity: ScreenFreeActivity) {
        self.activity = activity
        let duration = activity.durationUnknown ? "süre bilinmiyor" : DaySummaryService.formatDuration(activity.durationMinutes)
        self.summary = activity.displayTitle + " · " + duration
        _childId = State(initialValue: activity.childId)
        _category = State(initialValue: activity.category)
        let hasKey = !activity.activityKey.isEmpty && ContentCatalog.activity(id: activity.activityKey) != nil
        _selectedKey = State(initialValue: hasKey ? activity.activityKey : nil)
        _customTitle = State(initialValue: hasKey ? "" : activity.title)
        _startTime = State(initialValue: activity.startTime)
        _minutes = State(initialValue: max(activity.durationMinutes, activity.durationUnknown ? 30 : 1))
        _durationUnknown = State(initialValue: activity.durationUnknown)
        _companions = State(initialValue: Set(activity.companions))
        _note = State(initialValue: activity.note)
    }

    private var ageMonths: Int? {
        children.first(where: { $0.id == childId })?.ageInMonths
    }

    private var options: [ScreenFreeOption] {
        guard category != .other else { return [] }
        var list = ScreenFreeCatalog.options(for: category, ageMonths: ageMonths)
        // Kayıttaki etkinlik artık yaşa uymasa da listede kalsın
        if let key = selectedKey, !list.contains(where: { $0.key == key }), let option = ScreenFreeCatalog.option(forKey: key) {
            list.insert(option, at: 0)
        }
        return list
    }

    private var trimmedCustomTitle: String {
        customTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var effectiveMinutes: Int { durationUnknown ? 0 : minutes }

    private var customTitlePlaceholder: String {
        category == .other ? "Etkinliği yazın" : "Ya da kendiniz yazın"
    }

    private var validationProblem: String? {
        if selectedKey == nil && trimmedCustomTitle.isEmpty { return "Bir etkinlik seçin ya da yazın." }
        let end = startTime.addingTimeInterval(TimeInterval(effectiveMinutes * 60))
        if end > Date().addingTimeInterval(5 * 60) { return "Bitiş saati ileride. Başlangıç saatini veya süreyi kontrol edin." }
        if effectiveMinutes > SessionValidation.maxMinutes { return "Tek bir kayıt en fazla 12 saat olabilir." }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Çocuk") {
                    Picker("Çocuk", selection: $childId) {
                        ForEach(children) { child in
                            Text(child.name).tag(child.id)
                        }
                    }
                }

                Section("Alan") {
                    Picker("Alan", selection: $category) {
                        ForEach(ScreenFreeCategory.allCases) { item in
                            Label(item.title, systemImage: ScreenFreeCatalog.icon(for: item)).tag(item)
                        }
                    }
                    .onChange(of: category) { _, _ in
                        if let key = selectedKey, ScreenFreeCatalog.option(forKey: key)?.category != category {
                            selectedKey = nil
                        }
                    }
                }

                Section("Etkinlik") {
                    if !options.isEmpty {
                        RecordChipGrid(minimumWidth: 130) {
                            ForEach(options) { option in
                                RecordChip(title: option.title, icon: option.icon,
                                           isSelected: selectedKey == option.key, tint: option.category.color) {
                                    selectedKey = (selectedKey == option.key) ? nil : option.key
                                    if selectedKey != nil { customTitle = "" }
                                }
                            }
                        }
                    }
                    TextField(customTitlePlaceholder, text: $customTitle)
                        .onChange(of: customTitle) { _, newValue in
                            if !newValue.trimmingCharacters(in: .whitespaces).isEmpty { selectedKey = nil }
                        }
                }

                Section {
                    DatePicker("Başlangıç", selection: $startTime, in: ...Date().addingTimeInterval(5 * 60),
                               displayedComponents: [.date, .hourAndMinute])
                    Toggle("Süre bilinmiyor", isOn: $durationUnknown)
                    if !durationUnknown {
                        Stepper(value: $minutes, in: 1...720, step: 5) {
                            Text("Süre: " + DaySummaryService.formatDuration(minutes))
                        }
                    }
                } header: {
                    Text("Zaman")
                } footer: {
                    if let validationProblem {
                        Text(validationProblem).foregroundStyle(.red)
                    }
                }

                Section("Kiminle?") {
                    RecordChipGrid(minimumWidth: 130) {
                        ForEach(ActivityCompanion.options(forAgeMonths: ageMonths)) { item in
                            RecordChip(title: item.title, icon: item.icon, isSelected: companions.contains(item), tint: .teal) {
                                if companions.contains(item) {
                                    companions.remove(item)
                                } else if item == .alone {
                                    companions = [.alone]
                                } else {
                                    companions.remove(.alone)
                                    companions.insert(item)
                                }
                            }
                        }
                    }
                }

                Section("Not") {
                    TextField("Not (isteğe bağlı)", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Kaydı Sil", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Etkinliği Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .disabled(validationProblem != nil)
                }
            }
            .confirmationDialog("Bu kayıt silinsin mi?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Kaydı Sil", role: .destructive) { deleteActivity() }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text(summary + ". Bu işlem geri alınamaz.")
            }
            .alert("Kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    private func save() {
        let title: String
        if let key = selectedKey, let option = ScreenFreeCatalog.option(forKey: key) {
            title = option.title
        } else if !trimmedCustomTitle.isEmpty {
            title = trimmedCustomTitle
        } else {
            title = category.shortTitle
        }
        activity.childId = childId
        activity.category = category
        activity.activityKey = selectedKey ?? ""
        activity.title = title
        activity.startTime = startTime
        activity.durationUnknown = durationUnknown
        activity.durationMinutes = effectiveMinutes
        activity.companions = ActivityCompanion.allCases.filter { companions.contains($0) }
        activity.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        activity.updatedAt = Date()
        do {
            try modelContext.save()
            Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
            dismiss()
        } catch {
            saveError = "Değişiklikler kaydedilemedi: \(error.localizedDescription)"
        }
    }

    private func deleteActivity() {
        modelContext.delete(activity)
        do {
            try modelContext.save()
            Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
            dismiss()
        } catch {
            saveError = "Kayıt silinemedi: \(error.localizedDescription)"
        }
    }
}
