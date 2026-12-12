import SwiftUI
import SwiftData

/// Ekransız etkinlik ekleme formu ("Ekran Dışı Dünya").
/// Sekmede (RecordEntryView içinde) veya sayfa olarak açılır; kendi NavigationStack'ini KURMAZ, çağıran sarar.
struct ScreenFreeEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query(sort: \ScreenFreeActivity.createdAt, order: .reverse) private var pastActivities: [ScreenFreeActivity]
    @Query private var dayMarks: [ScreenFreeDayMark]
    @ObservedObject private var router = AppRouter.shared

    private let initialChildId: UUID?
    private let afterSessionId: UUID?
    private let initialCategory: ScreenFreeCategory?
    private let isPresentedAsSheet: Bool
    private let onFinished: (() -> Void)?

    @State private var selectedChildId: UUID?
    @State private var category: ScreenFreeCategory?
    @State private var selectedKey: String?
    @State private var customTitle = ""
    @State private var showAllOptions = false
    @State private var minutes: Int? = nil
    @State private var durationUnknown = false
    @State private var endTime = Date()
    @State private var showTimeEditor = false
    @State private var companions: Set<ActivityCompanion> = []
    @State private var note = ""
    @State private var showNote = false
    @State private var showAddChild = false
    @State private var saveError: String?
    @State private var gainItem: GainNoteItem?
    @State private var toast: UndoToastData?
    @State private var lastSaved: ScreenFreeActivity?
    @State private var lastMarkedChildId: UUID?

    static let durationChoices = [15, 30, 45, 60, 90, 120]

    init(childId: UUID? = nil,
         afterSessionId: UUID? = nil,
         initialCategory: ScreenFreeCategory? = nil,
         isPresentedAsSheet: Bool = false,
         onFinished: (() -> Void)? = nil) {
        self.initialChildId = childId
        self.afterSessionId = afterSessionId
        self.initialCategory = initialCategory
        self.isPresentedAsSheet = isPresentedAsSheet
        self.onFinished = onFinished
        _category = State(initialValue: initialCategory)
    }

    // MARK: - Türetilen değerler

    private var selectedChild: ChildProfile? {
        children.first(where: { $0.id == selectedChildId })
    }

    private var ageMonths: Int? { selectedChild?.ageInMonths }

    /// Sayfa olarak açıldıysa "Bir etkinlik daha ekle" gösterilmez
    private var addAnotherAction: (() -> Void)? {
        if isPresentedAsSheet { return nil }
        return { gainItem = nil }
    }

    private var screenTitle: String {
        isPresentedAsSheet ? "Ekransız Etkinlik" : "Kayıt Ekle"
    }

    private var effectiveMinutes: Int {
        durationUnknown ? 0 : (minutes ?? 0)
    }

    private var startTime: Date {
        endTime.addingTimeInterval(-TimeInterval(effectiveMinutes * 60))
    }

    private var trimmedCustomTitle: String {
        customTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var options: [ScreenFreeOption] {
        guard let category, category != .other else { return [] }
        return ScreenFreeCatalog.options(for: category, ageMonths: ageMonths)
    }

    private var recents: [RecentScreenFree] {
        ScreenFreeCatalog.recent(from: pastActivities, childId: selectedChildId, limit: 6)
    }

    private var hasActivity: Bool {
        guard category != nil else { return false }
        return selectedKey != nil || !trimmedCustomTitle.isEmpty
    }

    private var hasDuration: Bool {
        durationUnknown || (minutes ?? 0) > 0
    }

    private var validationProblem: String? {
        if !hasActivity { return "Kaydetmek için bir etkinlik seçin." }
        if !hasDuration { return "Süreyi seçin ya da “Süre bilinmiyor”a dokunun." }
        if endTime > Date().addingTimeInterval(5 * 60) { return "Bitiş saati ileride. Etkinlik bittikten sonra kaydedin." }
        if effectiveMinutes > SessionValidation.maxMinutes { return "Tek bir kayıt en fazla 12 saat olabilir." }
        return nil
    }

    private var isMarkedToday: Bool {
        guard let id = selectedChildId else { return false }
        return dayMarks.contains { $0.childId == id && Calendar.current.isDateInToday($0.day) }
    }

    private var canMarkToday: Bool {
        guard let child = selectedChild else { return false }
        return ScreenFreeDayService.canMark(childId: child.id, day: Date(), childAgeMonths: child.ageInMonths, in: modelContext)
    }

    // MARK: - Görünüm

    var body: some View {
        Form {
            childSection
            if !children.isEmpty {
                if !recents.isEmpty && afterSessionId == nil { recentSection }
                categorySection
                if category != nil { activitySection }
                durationSection
                companionsSection
                noteSection
                saveSection
                if afterSessionId == nil { screenFreeDaySection }
            }
        }
        .navigationTitle(screenTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isPresentedAsSheet {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { close() }
                }
            }
        }
        .overlay(alignment: .bottom) {
            UndoToast(data: $toast) { undoLast() }
        }
        .onAppear { syncSelection(preferred: initialChildId ?? router.selectedChildId) }
        .onChange(of: children.map(\.id)) { _, _ in syncSelection(preferred: router.selectedChildId) }
        .onChange(of: selectedChildId) { _, _ in
            // Yaşa uymayan etkinlik seçili kaldıysa temizle
            if let key = selectedKey, !options.contains(where: { $0.key == key }) {
                selectedKey = nil
            }
        }
        .sheet(isPresented: $showAddChild) {
            ChildProfileEditorView()
        }
        .sheet(item: $gainItem, onDismiss: { afterGainNoteDismissed() }) { item in
            GainNoteView(note: item.note,
                         onDone: { gainItem = nil },
                         onAddAnother: addAnotherAction)
                .presentationDetents([.medium, .large])
        }
        .alert("Kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    // MARK: - Bölümler

    private var childSection: some View {
        Section {
            if children.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Henüz çocuk profili yok")
                        .font(.headline)
                    Text("Kayıt eklemek için önce bir çocuk profili oluşturun.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button {
                        showAddChild = true
                    } label: {
                        Label("Çocuk Ekle", systemImage: "person.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.vertical, 8)
            } else if children.count >= 2 {
                RecordChildPicker(children: children, selection: $selectedChildId)
            } else if let child = selectedChild {
                Label(child.name, systemImage: child.avatarName)
            }
        } header: {
            Text("Ekran Dışı Dünya")
        }
    }

    private var recentSection: some View {
        Section {
            RecordChipGrid(minimumWidth: 130) {
                ForEach(recents) { item in
                    RecordChip(title: item.title, icon: item.icon,
                               isSelected: isRecentSelected(item), tint: item.category.color) {
                        applyRecent(item)
                    }
                }
            }
        } header: {
            Text("Son kullanılanlar")
        }
    }

    private var categorySection: some View {
        Section {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                ForEach(ScreenFreeCategory.allCases) { item in
                    categoryTile(item)
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Alan")
        }
    }

    private func categoryTile(_ item: ScreenFreeCategory) -> some View {
        let selected = category == item
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                if category != item {
                    category = item
                    selectedKey = nil
                    showAllOptions = false
                }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: ScreenFreeCatalog.icon(for: item))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(selected ? Color.white : item.color)
                    .frame(width: 32, height: 32)
                    .background(RoundedRectangle(cornerRadius: 8).fill(selected ? item.color : item.color.opacity(0.15)))
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(selected ? item.color.opacity(0.12) : Color(.secondarySystemBackground)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? item.color : Color.clear, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(item.title + ", alan"))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var activitySection: some View {
        Section {
            if category == .other {
                TextField("Etkinliği yazın", text: $customTitle)
            } else {
                let all = options
                let visible = showAllOptions ? all : Array(all.prefix(8))
                if all.isEmpty {
                    Text("Bu yaş için listede etkinlik yok; aşağıya kendiniz yazabilirsiniz.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    RecordChipGrid(minimumWidth: 130) {
                        ForEach(visible) { option in
                            RecordChip(title: option.title, icon: option.icon,
                                       isSelected: selectedKey == option.key,
                                       tint: option.category.color) {
                                if selectedKey == option.key {
                                    selectedKey = nil
                                } else {
                                    selectedKey = option.key
                                    customTitle = ""
                                }
                            }
                        }
                    }
                    if all.count > 8 {
                        Button(showAllTitle(total: all.count)) {
                            withAnimation { showAllOptions.toggle() }
                        }
                        .font(.subheadline)
                    }
                }
                TextField("Ya da kendiniz yazın", text: $customTitle)
                    .onChange(of: customTitle) { _, newValue in
                        if !newValue.trimmingCharacters(in: .whitespaces).isEmpty { selectedKey = nil }
                    }
            }
        } header: {
            Text("Etkinlik")
        }
    }

    private var durationSection: some View {
        Section {
            RecordChipGrid(minimumWidth: 80) {
                ForEach(Self.durationChoices, id: \.self) { value in
                    RecordChip(title: RecordFormat.chipTitle(minutes: value),
                               isSelected: !durationUnknown && minutes == value, tint: .green) {
                        durationUnknown = false
                        minutes = value
                    }
                    .accessibilityLabel(Text("\(value) dakika"))
                }
                RecordChip(title: "Süre bilinmiyor", isSelected: durationUnknown, tint: .gray) {
                    durationUnknown.toggle()
                }
            }

            Text(timeSummary)
                .font(.caption)
                .foregroundStyle(.secondary)

            DisclosureGroup("Saati değiştir", isExpanded: $showTimeEditor) {
                DatePicker("Bitiş", selection: $endTime, in: ...Date().addingTimeInterval(5 * 60),
                           displayedComponents: [.date, .hourAndMinute])
                if !durationUnknown {
                    Stepper(value: Binding(get: { minutes ?? 30 }, set: { minutes = $0 }), in: 5...720, step: 5) {
                        Text("Süre: " + DaySummaryService.formatDuration(minutes ?? 30))
                    }
                }
            }
        } header: {
            Text("Ne kadar sürdü?")
        } footer: {
            if durationUnknown {
                Text("Süre bilinmeyen kayıt günün akışında saatle görünür, toplam dakikaya katılmaz.")
            }
        }
    }

    private func showAllTitle(total: Int) -> String {
        showAllOptions ? "Daha az göster" : "Tümünü göster (" + String(total) + ")"
    }

    private var timeSummary: String {
        if durationUnknown {
            return "Saat: " + RecordFormat.time(endTime)
        }
        guard let minutes, minutes > 0 else {
            return "Bitiş: " + RecordFormat.time(endTime)
        }
        return RecordFormat.time(startTime) + " – " + RecordFormat.time(endTime) + " · " + DaySummaryService.formatDuration(minutes)
    }

    private var companionsSection: some View {
        Section {
            RecordChipGrid(minimumWidth: 130) {
                ForEach(ActivityCompanion.options(forAgeMonths: ageMonths)) { item in
                    RecordChip(title: item.title, icon: item.icon, isSelected: companions.contains(item), tint: .teal) {
                        if companions.contains(item) {
                            companions.remove(item)
                        } else {
                            if item == .alone {
                                companions = [.alone]
                            } else {
                                companions.remove(.alone)
                                companions.insert(item)
                            }
                        }
                    }
                }
            }
        } header: {
            Text("Kiminle? (isteğe bağlı)")
        }
    }

    private var noteSection: some View {
        Section {
            DisclosureGroup("Not ekle", isExpanded: $showNote) {
                TextField("Not", text: $note, axis: .vertical)
                    .lineLimit(2...5)
            }
        }
    }

    private var saveSection: some View {
        Section {
            Button {
                save()
            } label: {
                Text("Etkinliği Kaydet")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(validationProblem != nil || selectedChild == nil)
            .listRowBackground(Color.clear)
        } footer: {
            if let validationProblem {
                Text(validationProblem)
            }
        }
    }

    private var screenFreeDaySection: some View {
        Section {
            if isMarkedToday {
                HStack {
                    Label("Bugün ekransız gün olarak işaretli", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                    Spacer()
                    Button("Kaldır") { unmarkToday() }
                        .font(.subheadline)
                }
            } else {
                Button {
                    markToday()
                } label: {
                    Label("Bugün tamamen ekransız geçti", systemImage: "sun.and.horizon.fill")
                }
                .disabled(!canMarkToday)
            }
        } footer: {
            if !isMarkedToday && selectedChild != nil && !canMarkToday {
                Text("Bugün ekran kaydı olduğu için ekransız gün olarak işaretlenemez. Yanlış bir kayıtsa Günün Akışı'ndan silebilirsiniz.")
            }
        }
    }

    // MARK: - İşlemler

    private func syncSelection(preferred: UUID?) {
        if let current = selectedChildId, children.contains(where: { $0.id == current }) { return }
        if let preferred, children.contains(where: { $0.id == preferred }) {
            selectedChildId = preferred
        } else {
            selectedChildId = children.first?.id
        }
    }

    private func isRecentSelected(_ item: RecentScreenFree) -> Bool {
        guard category == item.category else { return false }
        if !item.key.isEmpty { return selectedKey == item.key }
        return trimmedCustomTitle == item.title
    }

    private func applyRecent(_ item: RecentScreenFree) {
        category = item.category
        if !item.key.isEmpty {
            selectedKey = item.key
            customTitle = ""
        } else {
            selectedKey = nil
            customTitle = item.title
        }
        if item.durationUnknown {
            durationUnknown = true
        } else if item.minutes > 0 {
            durationUnknown = false
            minutes = item.minutes
        }
    }

    private func save() {
        guard let child = selectedChild, let category, validationProblem == nil else { return }
        let key = selectedKey ?? ""
        let title: String
        if let key = selectedKey, let option = ScreenFreeCatalog.option(forKey: key) {
            title = option.title
        } else if !trimmedCustomTitle.isEmpty {
            title = trimmedCustomTitle
        } else {
            title = category.shortTitle
        }
        let activity = ScreenFreeActivity(
            childId: child.id,
            startTime: startTime,
            durationMinutes: effectiveMinutes,
            category: category,
            activityKey: key,
            title: title,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            companions: ActivityCompanion.allCases.filter { companions.contains($0) },
            durationUnknown: durationUnknown,
            afterSessionId: afterSessionId
        )
        modelContext.insert(activity)
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            saveError = "Etkinlik kaydedilemedi: \(error.localizedDescription)"
            return
        }
        router.selectedChildId = child.id
        lastSaved = activity
        Task { await NotificationManager.shared.dataDidChange(in: modelContext) }

        let summary = title + (durationUnknown ? "" : " · " + DaySummaryService.formatDuration(effectiveMinutes))
        if GainNoteHistory.shouldShow(childId: child.id, category: category, activityKey: key, title: title) {
            GainNoteHistory.noteShown(childId: child.id, category: category, activityKey: key, title: title)
            let total = todayMinutes(childId: child.id, category: category)
            let gain = ScreenFreeCatalog.gainNote(category: category, activityKey: key.isEmpty ? nil : key,
                                                  minutes: total, ageMonths: child.ageInMonths)
            gainItem = GainNoteItem(note: gain)
        } else if isPresentedAsSheet {
            close()
        } else {
            toast = UndoToastData(message: summary + " kaydedildi")
        }
        if !isPresentedAsSheet {
            resetForm()
        }
    }

    /// Bugün bu kategoride kaydedilen toplam dakika (süre hedefi metni için)
    private func todayMinutes(childId: UUID, category: ScreenFreeCategory) -> Int {
        let bounds = DaySummaryService.dayBounds(Date())
        let start = bounds.start
        let end = bounds.end
        let id = childId
        let descriptor = FetchDescriptor<ScreenFreeActivity>(
            predicate: #Predicate<ScreenFreeActivity> { $0.childId == id && $0.startTime >= start && $0.startTime < end }
        )
        let list = (try? modelContext.fetch(descriptor)) ?? []
        return DaySummaryService.screenFreeMinutesByCategory(list, childId: childId, from: start, to: end)[category] ?? 0
    }

    private func afterGainNoteDismissed() {
        if isPresentedAsSheet {
            close()
        }
    }

    private func undoLast() {
        if let activity = lastSaved {
            modelContext.delete(activity)
            try? modelContext.save()
            lastSaved = nil
        }
        if let childId = lastMarkedChildId {
            try? ScreenFreeDayService.unmark(childId: childId, day: Date(), in: modelContext)
            lastMarkedChildId = nil
        }
        Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
    }

    private func markToday() {
        guard let child = selectedChild, canMarkToday else { return }
        do {
            try ScreenFreeDayService.mark(childId: child.id, day: Date(), in: modelContext)
            lastSaved = nil
            lastMarkedChildId = child.id
            toast = UndoToastData(message: "Bugün ekransız gün olarak işaretlendi 🌱")
            Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
        } catch {
            saveError = "İşaretlenemedi: \(error.localizedDescription)"
        }
    }

    private func unmarkToday() {
        guard let child = selectedChild else { return }
        try? ScreenFreeDayService.unmark(childId: child.id, day: Date(), in: modelContext)
        Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
    }

    private func resetForm() {
        selectedKey = nil
        customTitle = ""
        minutes = nil
        durationUnknown = false
        endTime = Date()
        companions = []
        note = ""
        showNote = false
        showTimeEditor = false
        showAllOptions = false
    }

    private func close() {
        if let onFinished { onFinished() } else { dismiss() }
    }
}

/// `.sheet(item:)` için kimlikli sarmalayıcı
private struct GainNoteItem: Identifiable {
    let id = UUID()
    let note: GainNote
}

/// Aynı etkinlik için aynı gün ikinci kez kazanım notu açılmaz.
enum GainNoteHistory {
    static func key(for day: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: day)
        let y = c.year ?? 0, m = c.month ?? 0, d = c.day ?? 0
        let mm = m < 10 ? "0" + String(m) : String(m)
        let dd = d < 10 ? "0" + String(d) : String(d)
        return "record.gainShown." + String(y) + mm + dd
    }

    private static func identity(childId: UUID, category: ScreenFreeCategory, activityKey: String, title: String) -> String {
        childId.uuidString + "|" + category.rawValue + "|" + (activityKey.isEmpty ? title.lowercased() : activityKey)
    }

    static func shouldShow(childId: UUID, category: ScreenFreeCategory, activityKey: String, title: String,
                           defaults: UserDefaults = .standard) -> Bool {
        let list = defaults.stringArray(forKey: key()) ?? []
        return !list.contains(identity(childId: childId, category: category, activityKey: activityKey, title: title))
    }

    static func noteShown(childId: UUID, category: ScreenFreeCategory, activityKey: String, title: String,
                          defaults: UserDefaults = .standard) {
        var list = defaults.stringArray(forKey: key()) ?? []
        list.append(identity(childId: childId, category: category, activityKey: activityKey, title: title))
        defaults.set(list, forKey: key())
    }
}
