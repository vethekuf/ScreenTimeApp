import SwiftUI
import SwiftData

/// İpuçları Kitaplığı: genel bilgiler (GeneralInsights) + açılış ipuçları (launch_tips_tr.json) tek kalıpta.
/// Yaş ve konu çipleri, arama. Aile sekmesinden itilir → kendi NavigationStack'ini KURMAZ.
struct TipsLibraryView: View {
    @EnvironmentObject private var router: AppRouter
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]

    @State private var ageGroup: TipAgeGroup?
    @State private var didSetDefaultAge = false
    @State private var topic: TipLibraryTopic?
    @State private var searchText = ""

    init() {}

    private var filteredItems: [TipLibraryItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(with: Locale(identifier: "tr_TR"))
        return TipLibraryItem.all.filter { item in
            if let ageGroup, !item.overlaps(ageGroup) { return false }
            if let topic, item.topic != topic { return false }
            if !query.isEmpty && !item.searchText.contains(query) { return false }
            return true
        }
    }

    var body: some View {
        let items = filteredItems
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        TipFilterChip(title: "Tüm yaşlar", isSelected: ageGroup == nil) { ageGroup = nil }
                        ForEach(TipAgeGroup.allCases) { group in
                            TipFilterChip(title: group.title, isSelected: ageGroup == group) { ageGroup = group }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets())
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        TipFilterChip(title: "Tüm konular", isSelected: topic == nil) { topic = nil }
                        ForEach(TipLibraryTopic.allCases) { t in
                            TipFilterChip(title: t.title, icon: t.icon, isSelected: topic == t) { topic = t }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets())
            } footer: {
                Text(String(items.count) + " ipucu · Kanıt etiketleri: Güçlü bilgi, Uzman önerisi, Yeni bulgu")
            }

            if items.isEmpty {
                Section {
                    VStack(spacing: 10) {
                        Text("Bu yaş ve konu için henüz ipucu yok.")
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Filtreyi temizle") {
                            ageGroup = nil
                            topic = nil
                            searchText = ""
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            } else {
                Section {
                    ForEach(items) { item in
                        NavigationLink {
                            TipLibraryDetailView(item: item)
                        } label: {
                            TipLibraryRow(item: item)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $searchText, prompt: "İpucu ara")
        .navigationTitle("İpuçları Kitaplığı")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: setDefaultAgeIfNeeded)
    }

    /// Varsayılan yaş: seçili çocuğun yaş grubu (ilk açılışta bir kez)
    private func setDefaultAgeIfNeeded() {
        guard !didSetDefaultAge else { return }
        didSetDefaultAge = true
        let child = children.first(where: { $0.id == router.selectedChildId }) ?? children.first
        if let child {
            ageGroup = TipAgeGroup.group(forAgeMonths: child.ageInMonths)
        }
    }
}

// MARK: - Model

private enum TipAgeGroup: String, CaseIterable, Identifiable {
    case infant, preschool, school, teen

    var id: String { rawValue }

    var title: String {
        switch self {
        case .infant: return "0-2 yaş"
        case .preschool: return "2-5 yaş"
        case .school: return "6-12 yaş"
        case .teen: return "13-18 yaş"
        }
    }

    var range: ClosedRange<Int> {
        switch self {
        case .infant: return 0...23
        case .preschool: return 24...71
        case .school: return 72...155
        case .teen: return 156...216
        }
    }

    static func group(forAgeMonths months: Int) -> TipAgeGroup {
        allCases.first { $0.range.contains(months) } ?? .teen
    }
}

private enum TipLibraryTopic: String, CaseIterable, Identifiable {
    case limits, sleep, content, together, language, emotion, body, learning

    var id: String { rawValue }

    var title: String {
        switch self {
        case .limits: return "Süre ve Sınırlar"
        case .sleep: return "Uyku"
        case .content: return "İçerik ve Dikkat"
        case .together: return "Aile ve Birlikte"
        case .language: return "Dil"
        case .emotion: return "Duygu"
        case .body: return "Hareket ve Beden"
        case .learning: return "Öğrenme"
        }
    }

    var icon: String {
        switch self {
        case .limits: return "timer"
        case .sleep: return "moon.stars.fill"
        case .content: return "play.rectangle.fill"
        case .together: return "person.3.fill"
        case .language: return "bubble.left.and.bubble.right.fill"
        case .emotion: return "heart.fill"
        case .body: return "figure.run"
        case .learning: return "book.fill"
        }
    }

    init(insightTopic: GeneralInsight.Topic) {
        switch insightTopic {
        case .limits: self = .limits
        case .sleep: self = .sleep
        case .content: self = .content
        case .together: self = .together
        case .emotion: self = .emotion
        case .body: self = .body
        }
    }

    init(tipCategory: String) {
        switch tipCategory {
        case "Uyku": self = .sleep
        case "Dikkat ve Öz Denetim", "İçerik ve Reklam": self = .content
        case "Dil ve Konuşma": self = .language
        case "Öğrenme", "Olumlu Kullanım": self = .learning
        case "Duygu ve Davranış": self = .emotion
        case "Hareket ve Beslenme", "Göz Sağlığı": self = .body
        case "Geçişler ve Sınırlar": self = .limits
        default: self = .together
        }
    }
}

/// Kitaplıktaki tek kalıp: Başlık / Durum / Neden önemli / Bugün ne yapabilirsiniz / Kaynak
private struct TipLibraryItem: Identifiable, Hashable {
    let id: String
    let title: String
    /// Boş olabilir (başlık zaten durumu anlatıyorsa)
    let situation: String
    let whyItMatters: String
    let todayAction: String
    let actionTitle: String
    let source: String
    let fullCitation: String?
    let doi: String?
    let tier: EvidenceTier
    let minAgeMonths: Int
    let maxAgeMonths: Int
    let topic: TipLibraryTopic
    let searchText: String

    func overlaps(_ group: TipAgeGroup) -> Bool {
        minAgeMonths <= group.range.upperBound && maxAgeMonths >= group.range.lowerBound
    }

    var ageText: String? {
        if minAgeMonths <= 0 && maxAgeMonths >= 216 { return nil }
        return TipLibraryItem.ageLabel(minAgeMonths) + "–" + TipLibraryItem.ageLabel(maxAgeMonths) + " yaş"
    }

    private static func ageLabel(_ months: Int) -> String {
        if months % 12 == 0 { return String(months / 12) }
        if months < 24 { return String(format: "%.1f", Double(months) / 12).replacingOccurrences(of: ".", with: ",") }
        return String(months / 12)
    }

    /// Bir kez hesaplanır
    static let all: [TipLibraryItem] = {
        var list: [TipLibraryItem] = GeneralInsights.all.map { TipLibraryItem(insight: $0) }
        list.append(contentsOf: LaunchTipService.shared.allTips.map { TipLibraryItem(tip: $0) })
        return list
    }()

    init(insight: GeneralInsight) {
        id = "gi-" + insight.id
        title = insight.title
        situation = insight.situation
        whyItMatters = insight.whyItMatters ?? ""
        todayAction = insight.todayAction
        actionTitle = "Bugün ne yapabilirsiniz?"
        source = insight.source
        fullCitation = insight.fullCitation
        doi = insight.doi
        tier = insight.tier
        minAgeMonths = insight.minAgeMonths
        maxAgeMonths = insight.maxAgeMonths
        topic = TipLibraryTopic(insightTopic: insight.topic)
        searchText = TipLibraryItem.normalize([insight.title, insight.body, insight.action, insight.source])
    }

    init(tip: LaunchTip) {
        id = "lt-" + tip.id
        title = tip.displayTitle
        let hasOwnTitle = (tip.title?.isEmpty == false)
        situation = hasOwnTitle ? tip.cause : ""
        whyItMatters = tip.effect
        todayAction = tip.detail
        actionTitle = hasOwnTitle ? "Bugün ne yapabilirsiniz?" : "Ayrıntı ve öneri"
        source = tip.source
        let citations = (tip.sourceIds ?? []).compactMap { ContentCatalog.source(id: $0)?.kunye }
        fullCitation = citations.isEmpty ? nil : citations.joined(separator: "\n")
        doi = tip.doi
        tier = tip.tier
        minAgeMonths = tip.ageMinMonths ?? 0
        maxAgeMonths = tip.ageMaxMonths ?? 216
        topic = TipLibraryTopic(tipCategory: tip.category)
        searchText = TipLibraryItem.normalize([tip.displayTitle, tip.cause, tip.effect, tip.detail, tip.source, tip.category])
    }

    private static func normalize(_ parts: [String]) -> String {
        parts.joined(separator: " ").lowercased(with: Locale(identifier: "tr_TR"))
    }
}

// MARK: - Satır ve çip

private struct TipFilterChip: View {
    let title: String
    var icon: String? = nil
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon)
                        .accessibilityHidden(true)
                }
                Text(title)
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(isSelected ? Color.white : Color.accentColor)
            .background(Capsule().fill(isSelected ? Color.accentColor : Color.accentColor.opacity(0.12)))
        }
        .buttonStyle(.borderless)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct TipLibraryRow: View {
    let item: TipLibraryItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(item.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            if !item.situation.isEmpty {
                Text(item.situation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            HStack(spacing: 6) {
                EvidenceBadge(tier: item.tier)
                if let age = item.ageText {
                    Text(age)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Ayrıntı

/// Tek ipucu sayfası (itilir, stack kurmaz).
private struct TipLibraryDetailView: View {
    private let item: TipLibraryItem

    init(item: TipLibraryItem) {
        self.item = item
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                tagsRow

                Text(item.title)
                    .font(.title2.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                if !item.situation.isEmpty {
                    TipTextBlock(title: "Durum", text: item.situation)
                }
                if !item.whyItMatters.isEmpty {
                    TipTextBlock(title: "Neden önemli?", text: item.whyItMatters)
                }
                if !item.todayAction.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(item.actionTitle, systemImage: "lightbulb.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.orange)
                        Text(item.todayAction)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                EvidenceSourceView(tier: item.tier, source: item.source, fullCitation: item.fullCitation, doi: item.doi)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                Text("Araştırmaların çoğu ilişki gösterir; her çocukta aynı sonucu beklemek doğru değildir. Genel bilgilendirme amaçlıdır; tıbbi tavsiye yerine geçmez.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle("İpucu")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var tagsRow: some View {
        HStack(spacing: 8) {
            Label(item.topic.title, systemImage: item.topic.icon)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.blue.opacity(0.12))
                .foregroundStyle(.blue)
                .clipShape(Capsule())
            if let age = item.ageText {
                Text(age)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(.systemGray5))
                    .clipShape(Capsule())
            }
        }
    }
}

private struct TipTextBlock: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
