import SwiftUI
import SwiftData

/// Rozetler sayfası: kazanılan rozetler, kazanılmamışlar (gri + ilerleme), seriler.
/// Rozetler kayıtlardan hesaplanır, saklanmaz; kademe yoktur. Navigasyonla açılır.
struct MotivationBadgesView: View {
    @ObservedObject private var router = AppRouter.shared
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query private var sessions: [ScreenSession]
    @Query private var activities: [ScreenFreeActivity]
    @Query private var marks: [ScreenFreeDayMark]
    @Query private var mediaPlans: [MediaPlan]

    @State private var chosenChildId: UUID?
    @State private var earned: Set<String> = []
    @State private var progressById: [String: Progress] = [:]
    @State private var recordStreak = 0
    @State private var activityStreak = 0
    @State private var selectedBadge: CatalogBadge?

    private let initialChildId: UUID?

    struct Progress: Equatable {
        let current: Int
        let target: Int
    }

    init(childId: UUID?) {
        self.initialChildId = childId
        // Rozetler tüm geçmişi kullanır (ilk adım, en uzun seri); hesap .task(id:) ile önbelleğe alınır.
        _sessions = Query(sort: \ScreenSession.startTime, order: .reverse)
        _activities = Query(sort: \ScreenFreeActivity.startTime, order: .reverse)
        _marks = Query(sort: \ScreenFreeDayMark.day, order: .reverse)
        _mediaPlans = Query(sort: \MediaPlan.createdAt)
    }

    private var child: ChildProfile? {
        let id = chosenChildId ?? initialChildId ?? router.selectedChildId
        return children.first(where: { $0.id == id }) ?? children.first
    }

    private var badges: [CatalogBadge] {
        MotivationService.applicableBadges(ageMonths: child?.ageInMonths)
    }

    private var signature: String {
        "\(child?.id.uuidString ?? "-")|\(sessions.count)|\(activities.count)|\(marks.count)|\(mediaPlans.count)|\(activities.first?.updatedAt.timeIntervalSince1970 ?? 0)"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if children.count >= 2 {
                    Picker("Çocuk", selection: Binding(get: { child?.id }, set: { chosenChildId = $0 })) {
                        ForEach(children) { item in
                            Text(item.name).tag(Optional(item.id))
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if child == nil {
                    ContentUnavailableView("Henüz çocuk profili yok",
                                           systemImage: "person.crop.circle.badge.plus",
                                           description: Text("Ayarlar'dan bir çocuk profili ekleyin."))
                } else {
                    streakRow

                    let earnedBadges = badges.filter { earned.contains($0.id) }
                    let openBadges = badges.filter { !earned.contains($0.id) }

                    if earnedBadges.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("İlk rozet çok yakın", systemImage: "sparkles")
                                .font(.headline)
                            Text("İlk ekransız etkinliği kaydettiğinizde \"İlk Adım\" rozeti kazanılır.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        section(title: "Kazanılanlar (\(earnedBadges.count))", badges: earnedBadges)
                    }

                    if !openBadges.isEmpty {
                        section(title: "Sıradakiler", badges: openBadges)
                    }

                    Text("Haftalık rozetler herhangi bir haftada (Pazartesi–Pazar) koşul sağlandığında kazanılır; ilerleme bu haftayı gösterir. Rozetler yalnızca kaydettiğiniz etkinliklerden hesaplanır.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Rozetler")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: signature) { recalculate() }
        .sheet(item: $selectedBadge) { badge in
            badgeDetail(badge)
                .presentationDetents([.medium])
        }
    }

    private var streakRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { streakCards }
            VStack(spacing: 12) { streakCards }
        }
    }

    @ViewBuilder
    private var streakCards: some View {
        streakCard(icon: "calendar.badge.checkmark", color: .blue, value: recordStreak,
                   title: "gün üst üste kayıt")
        streakCard(icon: "leaf.fill", color: .green, value: activityStreak,
                   title: "gün üst üste ekransız etkinlik")
    }

    private func streakCard(icon: String, color: Color, value: Int, title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(value)")
                    .font(.title2.weight(.bold).monospacedDigit())
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) " + title)
    }

    private func section(title: String, badges: [CatalogBadge]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 12)], spacing: 12) {
                ForEach(badges) { badge in
                    Button {
                        selectedBadge = badge
                    } label: {
                        MotivationBadgeTile(badge: badge, earned: earned.contains(badge.id),
                                            progress: progressById[badge.id].map { (current: $0.current, target: $0.target) })
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Rozetin açıklamasını gösterir")
                }
            }
        }
    }

    private func badgeDetail(_ badge: CatalogBadge) -> some View {
        let isEarned = earned.contains(badge.id)
        return VStack(spacing: 14) {
            SafeSymbolImage(badge.sembol, fallback: badge.sembolYedek ?? "star.fill")
                .font(.system(size: 48))
                .foregroundStyle(isEarned ? Color.orange : Color.secondary)
                .accessibilityHidden(true)
            Text(badge.ad)
                .font(.title3.weight(.bold))
            Text(badge.metin)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if isEarned {
                Label("Kazanıldı", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else if let progress = progressById[badge.id] {
                Text((badge.kosul.donem == "hafta" ? "Bu hafta: " : "Şu ana kadar: ") + "\(progress.current) / \(progress.target)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Button("Kapat") { selectedBadge = nil }
                .buttonStyle(.bordered)
        }
        .padding(24)
    }

    private func recalculate() {
        guard let child else {
            earned = []
            progressById = [:]
            recordStreak = 0
            activityStreak = 0
            return
        }
        let hasPlan = !mediaPlans.isEmpty
        earned = MotivationService.earnedBadgeIds(childId: child.id, ageMonths: child.ageInMonths,
                                                  sessions: sessions, activities: activities, marks: marks,
                                                  hasMediaPlan: hasPlan)
        var progress: [String: Progress] = [:]
        for badge in badges {
            if let value = MotivationService.progress(for: badge, childId: child.id, ageMonths: child.ageInMonths,
                                                      activities: activities, hasMediaPlan: hasPlan) {
                progress[badge.id] = Progress(current: value.current, target: value.target)
            }
        }
        progressById = progress
        let days = DaySummaryService.summaries(lastDays: 120, childId: child.id, sessions: sessions,
                                               activities: activities, marks: marks,
                                               dailyLimit: child.effectiveDailyLimit, ageMonths: child.ageInMonths)
        recordStreak = MotivationService.recordStreak(days: days, today: Date())
        activityStreak = MotivationService.screenFreeActivityStreak(days: days, today: Date())
        // Bu sayfada görülen rozetler artık kutlanmaz
        MotivationService.markSeen(earned, childId: child.id)
    }
}
