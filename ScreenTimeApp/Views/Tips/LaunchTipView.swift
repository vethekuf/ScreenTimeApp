import SwiftUI

/// Açılışta gösterilen ipucu kartı.
struct LaunchTipView: View {
    @Environment(\.dismiss) private var dismiss
    let tip: LaunchTip
    var progressText: String? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Kategori ve yön
                    HStack(spacing: 8) {
                        Label(tip.category, systemImage: tip.categoryIcon)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.12))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                        Label(tip.polarityLabel, systemImage: tip.polarityIcon)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(tip.accentColor.opacity(0.15))
                            .foregroundStyle(tip.accentColor)
                            .clipShape(Capsule())
                        Spacer()
                    }

                    // Neden
                    VStack(alignment: .leading, spacing: 6) {
                        Text("DURUM")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                        Text(tip.cause)
                            .font(.title3.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack {
                        Spacer()
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.title)
                            .foregroundStyle(tip.accentColor)
                            .accessibilityHidden(true)
                        Spacer()
                    }

                    // Sonuç
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ARAŞTIRMALARDA İLİŞKİLİ BULUNAN")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                        Text(tip.effect)
                            .font(.body.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(tip.accentColor.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    // Açıklama
                    Text(tip.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    // Kaynak
                    VStack(alignment: .leading, spacing: 8) {
                        Label(tip.evidenceLabel, systemImage: tip.evidenceIcon)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("Kaynak: \(tip.source)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                        if let url = tip.doiURL {
                            Link(destination: url) {
                                Label("Makaleyi aç", systemImage: "arrow.up.right.square")
                                    .font(.caption.weight(.semibold))
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    Text("Araştırmaların çoğu ilişki gösterir; her çocukta aynı sonucu beklemek doğru değildir. Bu bilgi genel bilgilendirme amaçlıdır; tıbbi tavsiye yerine geçmez. Çocuğunuzla ilgili kaygılarınız için çocuk doktorunuza danışın.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    Button {
                        dismiss()
                    } label: {
                        Text("Anladım")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    if let progressText {
                        Text(progressText)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding()
            }
            .navigationTitle("Bunu Biliyor muydunuz?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}
