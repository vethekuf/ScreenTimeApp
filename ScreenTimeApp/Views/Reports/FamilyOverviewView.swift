import SwiftUI
import SwiftData

/// "Tüm Aile": bütün çocuklar aynı dönem için yan yana. Kardeşleri sıralamaz, kıyaslamaz.
/// Aile sekmesinden (ve Raporlar'dan) itilir → kendi NavigationStack'ini KURMAZ.
/// router.selectedChildId'yi DEĞİŞTİRMEZ (yalnız kullanıcı bir çocuğun raporunu açarsa rapor isteği gider).
struct FamilyOverviewView: View {
    @EnvironmentObject private var router: AppRouter
    @Query(sort: \ChildProfile.createdAt) private var children: [ChildProfile]
    @Query private var sessions: [ScreenSession]
    @Query private var activities: [ScreenFreeActivity]
    @Query private var marks: [ScreenFreeDayMark]

    @State private var periodDays: Int = 7

    init() {
        // En uzun dönem 30 gün; bir gün pay bırakılır (gece yarısını geçen kayıtlar)
        let calendar = Calendar.current
        let since = calendar.date(byAdding: .day, value: -31, to: calendar.startOfDay(for: Date())) ?? Date.distantPast
        _sessions = Query(filter: #Predicate<ScreenSession> { $0.startTime >= since }, sort: \ScreenSession.startTime)
        _activities = Query(filter: #Predicate<ScreenFreeActivity> { $0.startTime >= since }, sort: \ScreenFreeActivity.startTime)
        _marks = Query(filter: #Predicate<ScreenFreeDayMark> { $0.day >= since }, sort: \ScreenFreeDayMark.day)
    }

    private var reportType: AnalysisReport.ReportType {
        switch periodDays {
        case 1: return .daily
        case 30: return .monthly
        default: return .weekly
        }
    }

    private var rows: [FamilyOverviewRowData] {
        children.map { child in
            let days = DaySummaryService.summaries(lastDays: periodDays, childId: child.id, sessions: sessions,
                                                   activities: activities, marks: marks,
                                                   dailyLimit: child.effectiveDailyLimit, ageMonths: child.ageInMonths)
            let recorded = days.filter { $0.hasAnyRecord }.count
            let screen = days.reduce(0) { $0 + $1.screenMinutes }
            let free = days.reduce(0) { $0 + $1.screenFreeMinutes }
            return FamilyOverviewRowData(
                id: child.id,
                name: child.name,
                ageText: child.ageText,
                recordedDays: recorded,
                periodDays: periodDays,
                screenPerDay: DaySummaryService.averagePerRecordedDay(total: screen, recordedDayCount: recorded),
                screenFreePerDay: DaySummaryService.averagePerRecordedDay(total: free, recordedDayCount: recorded),
                screenFreeDays: days.filter { $0.isScreenFreeDay }.count
            )
        }
    }

    var body: some View {
        List {
            Section {
                Picker("Dönem", selection: $periodDays) {
                    Text("Bugün").tag(1)
                    Text("7 Gün").tag(7)
                    Text("30 Gün").tag(30)
                }
                .pickerStyle(.segmented)
            } footer: {
                Text("Ortalamalar yalnız kayıt olan günlere göre hesaplanır.")
            }

            if children.isEmpty {
                Section {
                    Text("Henüz çocuk profili yok. Ayarlar'dan ekleyebilirsiniz.")
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    ForEach(rows) { row in
                        FamilyOverviewRow(row: row, isDaily: periodDays == 1) {
                            router.openReport(reportType, section: 0, childId: row.id)
                        }
                    }
                } footer: {
                    Text("Her çocuğun yaşı ve ihtiyacı farklıdır; bu görünüm karşılaştırma için değil, aile ritmini görmek içindir.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Tüm Aile")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct FamilyOverviewRowData: Identifiable {
    let id: UUID
    let name: String
    let ageText: String
    let recordedDays: Int
    let periodDays: Int
    let screenPerDay: Int
    let screenFreePerDay: Int
    let screenFreeDays: Int
}

private struct FamilyOverviewRow: View {
    let row: FamilyOverviewRowData
    let isDaily: Bool
    let onOpenReport: () -> Void

    private var screenLabel: String {
        isDaily ? "Ekran: " + DaySummaryService.formatDuration(row.screenPerDay)
                : "Ekran: " + DaySummaryService.formatDuration(row.screenPerDay) + "/gün"
    }

    private var freeLabel: String {
        isDaily ? "Ekransız: " + DaySummaryService.formatDuration(row.screenFreePerDay)
                : "Ekransız: " + DaySummaryService.formatDuration(row.screenFreePerDay) + "/gün"
    }

    private var share: Double {
        let total = row.screenPerDay + row.screenFreePerDay
        guard total > 0 else { return 0 }
        return Double(row.screenFreePerDay) / Double(total)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Label(row.name, systemImage: "person.crop.circle.fill")
                    .font(.headline)
                Spacer(minLength: 8)
                Text(row.ageText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if row.recordedDays == 0 {
                Text(isDaily ? "Bugün için henüz kayıt yok" : "Bu dönemde kayıt yok")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        Text(screenLabel)
                        Text(freeLabel)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(screenLabel)
                        Text(freeLabel)
                    }
                }
                .font(.subheadline)

                FamilyBalanceBar(share: share)

                HStack(spacing: 12) {
                    if !isDaily {
                        Text("Kayıtlı gün: " + String(row.recordedDays) + " / " + String(row.periodDays))
                    }
                    if row.screenFreeDays > 0 {
                        Text(String(row.screenFreeDays) + " ekransız gün 🌱")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                Button(action: onOpenReport) {
                    Label("Raporu aç", systemImage: "doc.text.magnifyingglass")
                        .font(.subheadline)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
    }
}

/// Ekransız (yeşil) ve ekran (mavi) payı. Renk tek başına bilgi taşımaz; metin üstte.
private struct FamilyBalanceBar: View {
    let share: Double

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 2) {
                Capsule()
                    .fill(Color.green)
                    .frame(width: max(0, geometry.size.width * CGFloat(share) - 1))
                Capsule()
                    .fill(Color.blue.opacity(0.6))
            }
        }
        .frame(height: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ekransız etkinlik payı yüzde " + String(Int((share * 100).rounded())))
    }
}
