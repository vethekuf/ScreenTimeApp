import SwiftUI
import SwiftData

/// Hazır süre çipi veya sayaç durdurma sonrası kısa kayıt sayfası.
/// Kendi NavigationStack'ini kurar; çağıran `.presentationDetents([.medium, .large])` uygular.
/// "Ayrıntılı kayıt" → `onDetailed(prefill)`: çağıran sayfayı kapatıp tam formu (ModularDataEntryView(prefill:)) açar.
struct QuickScreenSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]

    private let childId: UUID
    private let onSaved: (ScreenSession) -> Void
    private let onDetailed: (SessionPrefill) -> Void

    @State private var start: Date
    @State private var end: Date
    @State private var category: ContentCategory = .tvCartoons
    @State private var recentCategories: [ContentCategory] = []
    @State private var coViewing = false
    @State private var device: DeviceType = .tv
    @State private var context: SessionContext = .regularRoutine
    @State private var title = ""
    @State private var didLoadDefaults = false
    @State private var showTimes: Bool
    @State private var saveError: String?

    /// Bundan uzun sayaçlarda bitiş saatini kontrol etme uyarısı gösterilir
    static let longSessionSeconds: TimeInterval = 3 * 60 * 60

    init(childId: UUID,
         start: Date,
         end: Date,
         onSaved: @escaping (ScreenSession) -> Void,
         onDetailed: @escaping (SessionPrefill) -> Void) {
        self.childId = childId
        self.onSaved = onSaved
        self.onDetailed = onDetailed
        _start = State(initialValue: start)
        _end = State(initialValue: end)
        _showTimes = State(initialValue: end.timeIntervalSince(start) > QuickScreenSheet.longSessionSeconds)
    }

    private var child: ChildProfile? { children.first(where: { $0.id == childId }) }

    private var minutes: Int { max(0, Int(end.timeIntervalSince(start) / 60)) }

    private var validationProblem: String? { SessionValidation.problem(start: start, end: end) }

    private var headerTitle: String {
        DaySummaryService.formatDuration(minutes) + " ekran kaydı"
    }

    private var chipCategories: [ContentCategory] {
        var list = recentCategories
        if !list.contains(category) { list.insert(category, at: 0) }
        return Array(list.prefix(5))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(headerTitle)
                            .font(.title3.weight(.bold))
                        Text(RecordFormat.time(start) + " – " + RecordFormat.time(end))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let child {
                            Text(child.name)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if end.timeIntervalSince(start) > Self.longSessionSeconds {
                        Label("Sayaç 3 saatten uzun süredir açık. Bitiş saatini kontrol edin.", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    DisclosureGroup("Saati değiştir", isExpanded: $showTimes) {
                        DatePicker("Başlangıç", selection: $start, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                        DatePicker("Bitiş", selection: $end, in: ...Date().addingTimeInterval(5 * 60), displayedComponents: [.date, .hourAndMinute])
                    }
                } footer: {
                    if let validationProblem {
                        Text(validationProblem).foregroundStyle(.red)
                    }
                }

                Section("Ne izledi / ne yaptı?") {
                    RecordChipGrid(minimumWidth: 120) {
                        ForEach(chipCategories, id: \.self) { item in
                            RecordChip(title: item.shortName, icon: item.icon, isSelected: category == item, tint: item.color) {
                                category = item
                            }
                        }
                    }
                    Picker("Diğer…", selection: $category) {
                        ForEach(ContentCategory.allCases, id: \.self) { item in
                            Label(item.shortName, systemImage: item.icon).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                    Toggle("Birlikte izlendi", isOn: $coViewing)
                }

                Section {
                    Button {
                        save()
                    } label: {
                        Text("Kaydet")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(validationProblem != nil)
                    .listRowBackground(Color.clear)

                    Button {
                        onDetailed(SessionPrefill(start: start, end: end, category: category,
                                                  title: title.isEmpty ? nil : title,
                                                  device: device, context: context, coViewing: coViewing))
                    } label: {
                        Text("Ayrıntılı kayıt")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Hızlı Kayıt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
            }
            .onAppear { loadDefaults() }
            .alert("Kaydedilemedi", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    private func loadDefaults() {
        guard !didLoadDefaults else { return }
        didLoadDefaults = true
        recentCategories = QuickRecordService.recentCategories(childId: childId, limit: 4, in: modelContext)
        if let last = QuickRecordService.lastSession(childId: childId, in: modelContext) {
            category = last.contentCategory
            coViewing = last.coViewing
            device = last.deviceType
            context = last.context
            title = last.specificContent
        }
    }

    private func save() {
        guard validationProblem == nil else { return }
        let last = QuickRecordService.lastSession(childId: childId, in: modelContext)
        // Tür değiştiyse eski başlık taşınmaz; kategori adı kullanılır
        let sessionTitle: String
        if let last, last.contentCategory == category, !last.specificContent.isEmpty {
            sessionTitle = last.specificContent
        } else {
            sessionTitle = category.shortName
        }
        let session = ScreenSession(
            startTime: start,
            endTime: end,
            contentCategory: category,
            specificContent: sessionTitle,
            deviceType: device,
            context: context,
            coViewing: coViewing,
            childId: childId
        )
        if let bedtime = child?.bedtimeMinuteOfDay,
           SessionContextFields.isNearBedtime(start: start, end: end, bedtimeMinuteOfDay: bedtime) {
            session.nearBedtime = true
        }
        do {
            try QuickRecordService.insert(session, childAgeMonths: child?.ageInMonths, in: modelContext)
        } catch {
            saveError = "Kayıt eklenemedi: \(error.localizedDescription)"
            return
        }
        AppRouter.shared.selectedChildId = childId
        Task { await NotificationManager.shared.dataDidChange(in: modelContext) }
        onSaved(session)
        dismiss()
    }
}
