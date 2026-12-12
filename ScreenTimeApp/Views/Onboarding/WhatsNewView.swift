import SwiftUI

/// "Neler Değişti" sayfası. Güncellemeden sonra bir kez sheet olarak açılır;
/// Ayarlar > Hakkında'dan itilerek (isSheet: false) de görülebilir.
struct WhatsNewView: View {
    private let isSheet: Bool
    @Environment(\.dismiss) private var dismiss

    init(isSheet: Bool = true) {
        self.isSheet = isSheet
    }

    private var note: ReleaseNote? {
        ReleaseNotes.note(for: ReleaseNotes.currentVersion) ?? ReleaseNotes.all.first
    }

    var body: some View {
        if isSheet {
            NavigationStack {
                content
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Tamam") { dismiss() }
                        }
                    }
            }
        } else {
            content
        }
    }

    private var content: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Sürüm " + (note?.version ?? ReleaseNotes.currentVersion))
                        .font(.title2.weight(.bold))
                    Text(ReleaseNotes.versionText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section {
                ForEach(note?.items ?? [], id: \.self) { item in
                    Label {
                        Text(item)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "sparkles")
                            .foregroundStyle(.blue)
                            .accessibilityHidden(true)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Yenilikler")
            }
        }
        .navigationTitle("Neler Değişti")
        .navigationBarTitleDisplayMode(.inline)
    }
}
