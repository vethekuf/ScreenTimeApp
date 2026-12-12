import SwiftUI

/// Kanıt etiketi + kaynak satırı. Kaynağa dokununca tam künye ve DOI bağlantısı satır içinde açılır.
/// UYARI: Dokunulabilir kartın / Button'ın İÇİNE koymayın (iç içe düğme). Kartlarda EvidenceBadge kullanın.
struct EvidenceSourceView: View {
    private let tier: EvidenceTier?
    private let source: String
    private let fullCitation: String?
    private let doi: String?
    @State private var expanded = false

    init(tier: EvidenceTier?, source: String, fullCitation: String? = nil, doi: String? = nil) {
        self.tier = tier
        self.source = source
        self.fullCitation = fullCitation
        self.doi = doi
    }

    private var doiURL: URL? {
        guard let doi, !doi.isEmpty else { return nil }
        return URL(string: "https://doi.org/" + doi)
    }

    private var hasDetail: Bool {
        (fullCitation?.isEmpty == false) || doiURL != nil
    }

    private var hintText: String {
        hasDetail ? "Tam künyeyi göstermek için iki kez dokunun" : ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let tier {
                EvidenceBadge(tier: tier)
                Text(tier.explanation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !source.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Image(systemName: "book.closed")
                            .accessibilityHidden(true)
                        Text("Kaynak: " + source)
                            .multilineTextAlignment(.leading)
                        if hasDetail {
                            Spacer(minLength: 4)
                            Image(systemName: expanded ? "chevron.up" : "chevron.down")
                                .font(.caption2)
                                .accessibilityHidden(true)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .disabled(!hasDetail)
                .accessibilityHint(Text(hintText))
            }

            if expanded {
                VStack(alignment: .leading, spacing: 6) {
                    if let fullCitation, !fullCitation.isEmpty {
                        Text(fullCitation)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                    if let url = doiURL {
                        Link(destination: url) {
                            Label("Makaleyi aç (DOI)", systemImage: "arrow.up.right.square")
                                .font(.caption.weight(.semibold))
                        }
                    }
                }
                .padding(.leading, 4)
            }
        }
    }
}

/// Yalnızca etiket kapsülü ("✅ Güçlü bilgi"), etkileşimsiz.
struct EvidenceBadge: View {
    private let tier: EvidenceTier

    init(tier: EvidenceTier) {
        self.tier = tier
    }

    var body: some View {
        Text(tier.label)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tier.color.opacity(0.15))
            .foregroundStyle(tier.color)
            .clipShape(Capsule())
            .accessibilityLabel("Kanıt düzeyi: " + tier.title + ". " + tier.explanation)
    }
}
