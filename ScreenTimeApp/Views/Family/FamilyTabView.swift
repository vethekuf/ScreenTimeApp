import SwiftUI
import SwiftData

/// "Aile" sekmesi. KENDİ NavigationStack'ini kurar; AppRouter.familyDestination'ın TEK tüketicisidir.
/// İmza: `init()`.
struct FamilyTabView: View {
    @ObservedObject private var router = AppRouter.shared
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query(sort: \MediaPlan.createdAt) private var plans: [MediaPlan]

    @State private var path = NavigationPath()
    @State private var showDeviceGuide = false

    init() {}

    /// Aile sekmesi içindeki sayfalar
    enum Page: Hashable {
        case weekly(childId: UUID?)
        case badges(childId: UUID?)
        case mediaPlan
        case tips
        case overview
    }

    private var currentChildId: UUID? {
        router.selectedChildId ?? children.first?.id
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    row(icon: "sparkles", color: .orange,
                        title: "Bu Hafta Neler Yaptık?",
                        subtitle: "Çocuğunuzla birlikte bakın: haftanın ekransız anları") {
                        path.append(Page.weekly(childId: currentChildId))
                    }
                    row(icon: "rosette", color: .yellow,
                        title: "Rozetler",
                        subtitle: "Ekransız etkinliklerle kazanılan rozetler ve seriler") {
                        path.append(Page.badges(childId: currentChildId))
                    }
                } header: {
                    Text("Birlikte")
                }

                Section {
                    row(icon: "house.fill", color: .green,
                        title: "Aile Medya Planı",
                        subtitle: plans.first == nil ? "Ekransız alanlar ve saatleri birlikte belirleyin" : "Planınızı görün, güncelleyin ve paylaşın") {
                        path.append(Page.mediaPlan)
                    }
                    if children.count >= 2 {
                        row(icon: "person.3.fill", color: .teal,
                            title: "Tüm Aile",
                            subtitle: "Çocukların haftasını yan yana görün") {
                            path.append(Page.overview)
                        }
                    }
                } header: {
                    Text("Aile")
                }

                Section {
                    row(icon: "lightbulb.fill", color: .orange,
                        title: "İpuçları Kitaplığı",
                        subtitle: "Bilimsel kaynaklı kısa öneriler") {
                        path.append(Page.tips)
                    }
                    row(icon: "lock.shield.fill", color: .purple,
                        title: "Cihaz Güvenlik Rehberi",
                        subtitle: "Çocuğunuzun kullandığı cihazlarda ebeveyn denetimini adım adım kurun") {
                        showDeviceGuide = true
                    }
                } header: {
                    Text("Bilgi ve Rehber")
                }
            }
            .navigationTitle("Aile")
            .navigationDestination(for: Page.self) { page in
                destination(page)
            }
            .sheet(isPresented: $showDeviceGuide) {
                DeviceSetupGuideView()
            }
            .onAppear { consumeDestination() }
            .onChange(of: router.familyDestination) { _, _ in consumeDestination() }
        }
    }

    @ViewBuilder
    private func destination(_ page: Page) -> some View {
        switch page {
        case .weekly(let childId):
            WeeklyKidsView(childId: childId)
        case .badges(let childId):
            MotivationBadgesView(childId: childId)
        case .mediaPlan:
            MediaPlanView()
        case .tips:
            TipsLibraryView()
        case .overview:
            FamilyOverviewView()
        }
    }

    private func row(icon: String, color: Color, title: String, subtitle: String,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
                    .frame(width: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    /// router.familyDestination'ı tüketir: yığını sıfırlar ve istenen sayfayı açar.
    private func consumeDestination() {
        guard let destination = router.familyDestination else { return }
        router.familyDestination = nil
        switch destination {
        case .deviceGuide:
            showDeviceGuide = true
        case .mediaPlan:
            path = NavigationPath()
            path.append(Page.mediaPlan)
        case .weeklyStory(let childId):
            path = NavigationPath()
            path.append(Page.weekly(childId: childId ?? currentChildId))
        case .badges(let childId):
            path = NavigationPath()
            path.append(Page.badges(childId: childId ?? currentChildId))
        case .tips:
            path = NavigationPath()
            path.append(Page.tips)
        }
    }
}
