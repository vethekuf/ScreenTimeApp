import SwiftUI

/// Paylaşım seçenekleri: çocuğun adını gizle, PDF ya da düz metin. Önizleme raporu da paylaşılabilir.
struct ReportShareOptionsView: View {
    @Environment(\.dismiss) private var dismiss
    private let report: AnalysisReport
    private let child: ChildProfile?

    @State private var hideName = false
    @State private var isWorking = false
    @State private var shareItem: ReportShareItem?
    @State private var errorMessage: String?

    init(report: AnalysisReport, child: ChildProfile?) {
        self.report = report
        self.child = child
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Çocuğun adını gizle", isOn: $hideName)
                } footer: {
                    Text(hideName ? "Raporda ad yerine \"" + ReportGenerator.displayName(child: child, hideName: true) + "\" yazar." : "Rapor yalnızca sizin seçtiğiniz kişiyle paylaşılır; uygulama hiçbir yere veri göndermez.")
                }

                Section {
                    Button {
                        makePDF()
                    } label: {
                        HStack {
                            Label("PDF olarak paylaş", systemImage: "doc.richtext")
                            Spacer()
                            if isWorking {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isWorking)

                    Button {
                        shareItem = ReportShareItem(items: [ReportGenerator.plainText(report, child: child, hideName: hideName)])
                    } label: {
                        Label("Metin olarak paylaş", systemImage: "text.alignleft")
                    }
                    .disabled(isWorking)
                } footer: {
                    Text("PDF, yazdırma ve doktor/öğretmenle paylaşım için uygundur.")
                }
            }
            .navigationTitle("Raporu Paylaş")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: item.items)
            }
            .alert("PDF oluşturulamadı", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func makePDF() {
        isWorking = true
        // Bir sonraki döngüde çiz: ilerleme göstergesi önce görünsün
        Task { @MainActor in
            await Task.yield()
            let url = ReportPDFRenderer.makePDF(report: report, child: child, hideName: hideName)
            isWorking = false
            if let url {
                shareItem = ReportShareItem(items: [url])
            } else {
                errorMessage = "Lütfen tekrar deneyin."
            }
        }
    }
}

/// Paylaşım sayfasına verilen öğeler
struct ReportShareItem: Identifiable {
    let id = UUID()
    let items: [Any]
}
