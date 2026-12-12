import SwiftUI

/// Seçili dönemde hiç kayıt yokken "Raporu Görüntüle" yerine gösterilir (boş rapor oluşturulmaz).
struct ReportEmptyStateView: View {
    private let type: AnalysisReport.ReportType
    private let canMarkScreenFree: Bool
    private let onAddScreen: () -> Void
    private let onAddScreenFree: () -> Void
    private let onMarkScreenFree: () -> Void

    init(type: AnalysisReport.ReportType,
         canMarkScreenFree: Bool,
         onAddScreen: @escaping () -> Void,
         onAddScreenFree: @escaping () -> Void,
         onMarkScreenFree: @escaping () -> Void) {
        self.type = type
        self.canMarkScreenFree = canMarkScreenFree
        self.onAddScreen = onAddScreen
        self.onAddScreenFree = onAddScreenFree
        self.onMarkScreenFree = onMarkScreenFree
    }

    private var title: String {
        switch type {
        case .daily: return "Bugün için henüz kayıt yok"
        default: return "Bu dönem için henüz kayıt yok"
        }
    }

    private var message: String {
        switch type {
        case .daily: return "Rapor, eklediğiniz kayıtlardan hazırlanır."
        default: return "Birkaç gün kayıt ekledikten sonra denge ve öneriler burada görünür."
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button(action: onAddScreen) {
                Label("İzleme Ekle", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            if type == .daily && canMarkScreenFree {
                Button(action: onMarkScreenFree) {
                    Label("Ekransız Gün Olarak İşaretle", systemImage: "leaf.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

            // List satırında düğmeler ayrı ayrı dokunulsun diye stil açıkça verilir
            Button("Ekransız Etkinlik Ekle", action: onAddScreenFree)
                .buttonStyle(.borderless)
                .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}
