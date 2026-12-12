import SwiftUI

/// Ekransız etkinlik kaydından sonra açılan kısa sayfa: "Kaydedildi 🌿" + kazanım notu + kaynak.
/// Kendi NavigationStack'ini kurar; çağıran `.presentationDetents([.medium, .large])` uygular.
struct GainNoteView: View {
    private let note: GainNote
    private let onDone: () -> Void
    private let onAddAnother: (() -> Void)?

    init(note: GainNote, onDone: @escaping () -> Void, onAddAnother: (() -> Void)? = nil) {
        self.note = note
        self.onDone = onDone
        self.onAddAnother = onAddAnother
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            Image(systemName: "leaf.fill")
                                .font(.title3)
                                .foregroundStyle(.green)
                                .accessibilityHidden(true)
                            Text(note.headline)
                                .font(.headline)
                        }
                        Text(note.body)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityElement(children: .combine)

                    if let source = note.source {
                        EvidenceSourceView(tier: note.tier, source: source, fullCitation: note.fullCitation, doi: note.doi)
                    } else if let tier = note.tier {
                        EvidenceBadge(tier: tier)
                    }

                    Text("Bilgiler genel bilgilendirme amaçlıdır; tıbbi tavsiye yerine geçmez.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    VStack(spacing: 10) {
                        Button {
                            onDone()
                        } label: {
                            Text("Tamam")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        if let onAddAnother {
                            Button {
                                onAddAnother()
                            } label: {
                                Text("Bir etkinlik daha ekle")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding()
            }
            .navigationTitle("Kaydedildi 🌿")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
