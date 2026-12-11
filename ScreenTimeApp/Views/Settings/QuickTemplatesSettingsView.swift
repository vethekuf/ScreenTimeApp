import SwiftUI
import SwiftData

/// Hızlı şablonları listeleme, ekleme, düzenleme, silme ve sıralama ekranı.
struct QuickTemplatesSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \QuickTemplateModel.sortOrder) private var templates: [QuickTemplateModel]
    @State private var editing: QuickTemplateModel?
    @State private var showNew = false
    @State private var pendingDelete: [QuickTemplateModel] = []
    @State private var showRestoreConfirm = false

    var body: some View {
        List {
            Section {
                if templates.isEmpty {
                    Text("Henüz şablon yok. Sık tekrar eden izlemeler için bir şablon ekleyin.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(templates) { template in
                        Button {
                            editing = template
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: template.icon)
                                    .font(.title3)
                                    .foregroundStyle(template.category.color)
                                    .frame(width: 32)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(template.name)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.primary)
                                    Text(template.summary)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .onDelete { offsets in pendingDelete = offsets.map { templates[$0] } }
                    .onMove(perform: move)
                }
            } footer: {
                Text("Düzenlemek için dokunun, silmek için sola kaydırın, sırayı değiştirmek için “Düzenle”ye dokunun.")
            }

            Section {
                Button {
                    showNew = true
                } label: {
                    Label("Yeni Şablon Ekle", systemImage: "plus.circle.fill")
                }
                Button {
                    showRestoreConfirm = true
                } label: {
                    Label("Örnek şablonları geri yükle", systemImage: "arrow.counterclockwise")
                }
            }
        }
        .navigationTitle("Hızlı Şablonlar")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !templates.isEmpty {
                EditButton()
            }
        }
        .environment(\.locale, Locale(identifier: "tr_TR"))
        .sheet(item: $editing) { template in
            QuickTemplateEditorView(template: template, nextSortOrder: nextSortOrder)
        }
        .sheet(isPresented: $showNew) {
            QuickTemplateEditorView(template: nil, nextSortOrder: nextSortOrder)
        }
        .confirmationDialog("Örnek şablonlar eklensin mi?", isPresented: $showRestoreConfirm, titleVisibility: .visible) {
            Button("Örnekleri Ekle") { restoreDefaults() }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text(missingSampleCount == 0
                 ? "Örnek şablonların hepsi zaten listede."
                 : "Mevcut şablonlarınız silinmez; listede olmayan \(missingSampleCount) örnek şablon sona eklenir.")
        }
        .confirmationDialog("Şablon silinsin mi?", isPresented: Binding(get: { !pendingDelete.isEmpty }, set: { if !$0 { pendingDelete = [] } }), titleVisibility: .visible) {
            Button("Sil", role: .destructive) {
                pendingDelete.forEach { modelContext.delete($0) }
                pendingDelete = []
                try? modelContext.save()
            }
            Button("Vazgeç", role: .cancel) { pendingDelete = [] }
        } message: {
            Text(pendingDelete.map(\.name).joined(separator: ", "))
        }
    }

    private var nextSortOrder: Int {
        (templates.map(\.sortOrder).max() ?? -1) + 1
    }

    private var missingSampleCount: Int {
        let names = Set(templates.map { $0.name.lowercased() })
        return QuickTemplateModel.sampleTemplates().filter { !names.contains($0.name.lowercased()) }.count
    }

    private func move(from source: IndexSet, to destination: Int) {
        var items = templates
        items.move(fromOffsets: source, toOffset: destination)
        for (index, item) in items.enumerated() { item.sortOrder = index }
        try? modelContext.save()
    }

    private func restoreDefaults() {
        let names = Set(templates.map { $0.name.lowercased() })
        var order = nextSortOrder
        for sample in QuickTemplateModel.sampleTemplates() where !names.contains(sample.name.lowercased()) {
            sample.sortOrder = order
            order += 1
            modelContext.insert(sample)
        }
        try? modelContext.save()
        UserDefaults.standard.set(true, forKey: "quickTemplates.seeded.v1")
    }
}
/// Tek bir şablonu ekleme / düzenleme formu
struct QuickTemplateEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let template: QuickTemplateModel?
    let nextSortOrder: Int

    @State private var name = ""
    @State private var icon = "bolt.fill"
    @State private var category: ContentCategory = .tvCartoons
    @State private var context: SessionContext = .regularRoutine
    @State private var device: DeviceType = .tv
    @State private var duration = 30
    @State private var hasStartTime = false
    @State private var startTime = Calendar.current.date(bySettingHour: 17, minute: 45, second: 0, of: Date()) ?? Date()
    @State private var coViewing = true
    @State private var contentTitle = ""
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Şablon") {
                    TextField("Şablon adı (ör. Akşam Çizgi Filmi)", text: $name)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(QuickTemplateModel.iconChoices, id: \.self) { symbol in
                                Button {
                                    icon = symbol
                                } label: {
                                    Image(systemName: symbol)
                                        .font(.title3)
                                        .frame(width: 40, height: 40)
                                        .foregroundStyle(icon == symbol ? Color.white : Color.blue)
                                        .background(Circle().fill(icon == symbol ? Color.blue : Color.blue.opacity(0.12)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("İçerik") {
                    CategoryGrid(selection: $category)
                    TextField("İçerik adı (isteğe bağlı)", text: $contentTitle)
                }

                Section("Cihaz") {
                    DeviceChips(selection: $device)
                }

                Section("Zaman") {
                    Stepper("Süre: \(duration) dk", value: $duration, in: 5...180, step: 5)
                    Toggle("Sabit başlangıç saati", isOn: $hasStartTime)
                    if hasStartTime {
                        DatePicker("Başlangıç", selection: $startTime, displayedComponents: .hourAndMinute)
                    }
                }

                Section("Durum") {
                    Picker("Ekran neden verildi?", selection: $context) {
                        ForEach(SessionContext.allCases, id: \.self) { c in
                            Label(c.displayName, systemImage: c.icon).tag(c)
                        }
                    }
                    .pickerStyle(.navigationLink)
                    Toggle("Bir yetişkinle birlikte izleme", isOn: $coViewing)
                }

                if template != nil {
                    Section {
                        Button("Şablonu Sil", role: .destructive) {
                            if let template { modelContext.delete(template) }
                            try? modelContext.save()
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(template == nil ? "Yeni Şablon" : "Şablonu Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        guard let t = template else { return }
        name = t.name
        icon = t.icon
        category = t.category
        context = t.context
        device = t.device
        duration = t.durationMinutes
        coViewing = t.coViewing
        contentTitle = t.contentTitle
        if let h = t.startHour {
            hasStartTime = true
            startTime = Calendar.current.date(bySettingHour: h, minute: t.startMinute ?? 0, second: 0, of: Date()) ?? Date()
        }
    }

    private func save() {
        let target: QuickTemplateModel
        if let template {
            target = template
        } else {
            target = QuickTemplateModel(name: "", category: category, context: context, device: device, durationMinutes: duration, sortOrder: nextSortOrder)
            modelContext.insert(target)
        }
        target.name = name.trimmingCharacters(in: .whitespaces)
        target.icon = icon
        target.category = category
        target.context = context
        target.device = device
        target.durationMinutes = duration
        target.coViewing = coViewing
        target.contentTitle = contentTitle.trimmingCharacters(in: .whitespaces)
        if hasStartTime {
            let comps = Calendar.current.dateComponents([.hour, .minute], from: startTime)
            target.startHour = comps.hour
            target.startMinute = comps.minute
        } else {
            target.startHour = nil
            target.startMinute = nil
        }
        try? modelContext.save()
        dismiss()
    }
}
