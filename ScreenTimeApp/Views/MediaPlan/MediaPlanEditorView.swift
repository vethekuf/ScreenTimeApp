import SwiftUI
import SwiftData

/// Aile Medya Planı düzenleyici (kendi NavigationStack'i). Plan yoksa kaydederken oluşturulur.
/// "ekransiz_alanlar" grubundaki seçimler screenFreeZones'a, diğer gruplar familyAgreements'a yazılır.
/// Katalogda olmayan (serbest metin) maddeler korunur.
struct MediaPlanEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    private let plan: MediaPlan?
    private let ageMonthsList: [Int]

    @State private var zones: [String]
    @State private var agreements: [String]
    @State private var windows: [QuietWindow]
    @State private var remindersEnabled: Bool
    @State private var note: String
    @State private var newZoneText = ""
    @State private var newAgreementText = ""
    @State private var errorMessage: String?

    static let zoneGroupId = "ekransiz_alanlar"
    static let hoursGroupId = "ekransiz_saatler"

    init(plan: MediaPlan?, ageMonthsList: [Int]) {
        self.plan = plan
        self.ageMonthsList = ageMonthsList
        _zones = State(initialValue: plan?.screenFreeZones ?? [])
        _agreements = State(initialValue: plan?.familyAgreements ?? [])
        _windows = State(initialValue: plan?.quietWindows ?? [])
        _remindersEnabled = State(initialValue: plan?.remindersEnabled ?? true)
        _note = State(initialValue: plan?.note ?? "")
    }

    /// Ailedeki çocuklardan en az birine uyan kurallar (çocuk yoksa hepsi)
    private var rules: [CatalogPlanRule] {
        if ageMonthsList.isEmpty { return ContentCatalog.planRules(ageMonths: nil) }
        var seen = Set<String>()
        var result: [CatalogPlanRule] = []
        for rule in ContentCatalog.shared.planRules {
            if ageMonthsList.contains(where: { $0 >= rule.yasMinAy && $0 <= rule.yasMaxAy }),
               seen.insert(rule.id).inserted {
                result.append(rule)
            }
        }
        return result
    }

    private var groups: [CatalogPlanGroup] {
        let list = ContentCatalog.planGroups
        if list.isEmpty {
            let ids = Array(Set(rules.map(\.grupId))).sorted()
            return ids.map { CatalogPlanGroup(id: $0, ad: $0) }
        }
        return list
    }

    private var catalogIds: Set<String> { Set(ContentCatalog.shared.planRules.map(\.id)) }

    var body: some View {
        NavigationStack {
            Form {
                ForEach(groups) { group in
                    let groupRules = rules.filter { $0.grupId == group.id }
                    if !groupRules.isEmpty || group.id == Self.zoneGroupId {
                        Section {
                            ForEach(groupRules) { rule in
                                ruleToggle(rule, isZone: group.id == Self.zoneGroupId)
                            }
                            if group.id == Self.zoneGroupId {
                                freeItems(list: $zones)
                                addField(placeholder: "Başka bir alan ekle (ör. araba)", text: $newZoneText) {
                                    append(&zones, newZoneText)
                                    newZoneText = ""
                                }
                            }
                            if group.id == Self.hoursGroupId {
                                quietWindowRows
                            }
                        } header: {
                            Text(group.ad)
                        }
                    }
                }

                if !groups.contains(where: { $0.id == Self.hoursGroupId }) {
                    Section("Ekransız saatler") { quietWindowRows }
                }

                Section("Kendi kurallarımız") {
                    freeItems(list: $agreements)
                    addField(placeholder: "Aile kuralı ekle", text: $newAgreementText) {
                        append(&agreements, newAgreementText)
                        newAgreementText = ""
                    }
                }

                Section {
                    Toggle("Ekransız saat hatırlatmaları", isOn: $remindersEnabled)
                } footer: {
                    Text("Açıksa, hatırlatması işaretli ekransız saatlerin başında bu telefonda bir bildirim gösterilir.")
                }

                Section("Not") {
                    TextField("Ör. Hafta sonu film gecesi birlikte seçilir", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle(plan == nil ? "Planı Oluştur" : "Planı Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .fontWeight(.semibold)
                }
            }
            .alert("Plan kaydedilemedi",
                   isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    // MARK: - Satırlar

    private func ruleToggle(_ rule: CatalogPlanRule, isZone: Bool) -> some View {
        let binding = Binding<Bool>(
            get: { isZone ? zones.contains(rule.id) : agreements.contains(rule.id) },
            set: { on in
                if isZone {
                    toggle(&zones, rule.id, on: on)
                } else {
                    toggle(&agreements, rule.id, on: on)
                }
            }
        )
        return VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: binding) {
                Label {
                    Text(rule.baslik)
                        .font(.subheadline)
                } icon: {
                    SafeSymbolImage(rule.sembol, fallback: rule.sembolYedek ?? "checkmark.circle")
                        .foregroundStyle(.green)
                }
            }
            if let reason = rule.gerekce, !reason.isEmpty {
                Text(reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let tier = rule.tier {
                EvidenceBadge(tier: tier)
            }
        }
    }

    /// Katalogda olmayan serbest maddeler (silinebilir)
    @ViewBuilder
    private func freeItems(list: Binding<[String]>) -> some View {
        let ids = catalogIds
        ForEach(list.wrappedValue.filter { !ids.contains($0) }, id: \.self) { item in
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .accessibilityHidden(true)
                Text(item)
                    .font(.subheadline)
                Spacer()
                Button(role: .destructive) {
                    list.wrappedValue.removeAll { $0 == item }
                } label: {
                    Image(systemName: "minus.circle.fill")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(item + " maddesini kaldır")
            }
        }
    }

    private func addField(placeholder: String, text: Binding<String>, onAdd: @escaping () -> Void) -> some View {
        HStack {
            TextField(placeholder, text: text)
                .submitLabel(.done)
                .onSubmit(onAdd)
            Button(action: onAdd) {
                Image(systemName: "plus.circle.fill")
            }
            .buttonStyle(.borderless)
            .disabled(text.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Ekle")
        }
    }

    @ViewBuilder
    private var quietWindowRows: some View {
        ForEach($windows) { $window in
            MediaPlanWindowEditor(window: $window) {
                let id = window.id
                windows.removeAll { $0.id == id }
            }
        }
        Button {
            windows.append(QuietWindow(label: windows.isEmpty ? "Akşam yemeği" : "",
                                       startMinute: 19 * 60, endMinute: 20 * 60))
        } label: {
            Label("Ekransız saat ekle", systemImage: "plus.circle")
        }
    }

    // MARK: - Eylemler

    private func toggle(_ list: inout [String], _ id: String, on: Bool) {
        if on {
            if !list.contains(id) { list.append(id) }
        } else {
            list.removeAll { $0 == id }
        }
    }

    private func append(_ list: inout [String], _ text: String) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, !list.contains(value) else { return }
        list.append(value)
    }

    private func save() {
        let target: MediaPlan
        let isNew: Bool
        if let plan {
            target = plan
            isNew = false
        } else {
            target = MediaPlan()
            modelContext.insert(target)
            isNew = true
        }
        target.screenFreeZones = zones
        target.familyAgreements = agreements
        target.quietWindows = windows.map { window in
            var copy = window
            copy.label = copy.label.trimmingCharacters(in: .whitespacesAndNewlines)
            return copy
        }
        target.remindersEnabled = remindersEnabled
        target.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        target.updatedAt = Date()
        do {
            try modelContext.save()
            let context = modelContext
            Task { await NotificationManager.shared.dataDidChange(in: context) }
            dismiss()
        } catch {
            if isNew { modelContext.delete(target) }
            errorMessage = "Lütfen tekrar deneyin."
        }
    }
}

/// Tek bir ekransız saat aralığının düzenleyicisi
struct MediaPlanWindowEditor: View {
    @Binding private var window: QuietWindow
    private let onDelete: () -> Void

    init(window: Binding<QuietWindow>, onDelete: @escaping () -> Void) {
        _window = window
        self.onDelete = onDelete
    }

    private static let order = [2, 3, 4, 5, 6, 7, 1]

    private func date(for minute: Int) -> Date {
        Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
    }

    private func minute(of date: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Ad (ör. Akşam yemeği)", text: $window.label)
                    .font(.subheadline.weight(.medium))
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Bu ekransız saati sil")
            }
            DatePicker("Başlangıç",
                       selection: Binding(get: { date(for: window.startMinute) },
                                          set: { window.startMinute = minute(of: $0) }),
                       displayedComponents: .hourAndMinute)
            DatePicker("Bitiş",
                       selection: Binding(get: { date(for: window.endMinute) },
                                          set: { window.endMinute = minute(of: $0) }),
                       displayedComponents: .hourAndMinute)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Self.order, id: \.self) { day in
                        let selected = window.weekdays.isEmpty || window.weekdays.contains(day)
                        Button {
                            toggleDay(day)
                        } label: {
                            Text(MediaPlanText.weekdayNames[day] ?? "")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(selected ? Color.green.opacity(0.2) : Color(.tertiarySystemFill)))
                                .foregroundStyle(selected ? Color.green : Color.secondary)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel((MediaPlanText.weekdayNames[day] ?? "") + (selected ? ", seçili" : ", seçili değil"))
                    }
                }
            }
            Toggle("Hatırlat", isOn: $window.remind)
                .font(.subheadline)
        }
        .padding(.vertical, 4)
    }

    private func toggleDay(_ day: Int) {
        var days = window.weekdays.isEmpty ? Set(1...7) : Set(window.weekdays)
        if days.contains(day) {
            days.remove(day)
        } else {
            days.insert(day)
        }
        if days.isEmpty || days.count == 7 {
            window.weekdays = []
        } else {
            window.weekdays = days.sorted()
        }
    }
}
