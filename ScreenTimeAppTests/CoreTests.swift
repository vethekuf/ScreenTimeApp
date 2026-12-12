import Foundation
import SwiftData
import XCTest
@testable import ScreenTimeApp

/// P1 çekirdek hesapları: gün özeti, ortalama, bildirim kimlikleri, kanıt etiketi, sürüm notu kararı.
@MainActor
final class CoreTests: XCTestCase {

    // MARK: - DaySummaryService

    func test_summary_countsScreenAndScreenFree() {
        let child = UUID()
        let day = T.date(2026, 3, 10)
        let sessions = [T.session(child: child, start: T.date(2026, 3, 10, 9), minutes: 30)]
        let activities = [T.activity(child: child, start: T.date(2026, 3, 10, 16), minutes: 60)]
        let s = DaySummaryService.summary(day: day, childId: child, sessions: sessions,
                                          activities: activities, marks: [], dailyLimit: 60)
        XCTAssertEqual(s.screenMinutes, 30)
        XCTAssertEqual(s.screenFreeMinutes, 60)
        XCTAssertEqual(s.sessionCount, 1)
        XCTAssertEqual(s.activityCount, 1)
        XCTAssertTrue(s.hasAnyRecord)
        XCTAssertFalse(s.isScreenFreeDay)
        XCTAssertEqual(s.withinLimit, true)
    }

    func test_summary_ignoresOtherChildren() {
        let child = UUID()
        let other = UUID()
        let sessions = [T.session(child: other, start: T.date(2026, 3, 10, 9), minutes: 30)]
        let s = DaySummaryService.summary(day: T.date(2026, 3, 10), childId: child, sessions: sessions,
                                          activities: [], marks: [])
        XCTAssertFalse(s.hasAnyRecord)
        XCTAssertEqual(s.screenMinutes, 0)
    }

    func test_summary_crossMidnight_splitsAcrossDays() {
        let child = UUID()
        let sessions = [T.session(child: child, start: T.date(2026, 3, 10, 23, 30), minutes: 60)]
        let first = DaySummaryService.summary(day: T.date(2026, 3, 10), childId: child, sessions: sessions,
                                              activities: [], marks: [])
        let second = DaySummaryService.summary(day: T.date(2026, 3, 11), childId: child, sessions: sessions,
                                               activities: [], marks: [])
        XCTAssertEqual(first.screenMinutes, 30)
        XCTAssertEqual(second.screenMinutes, 30)
    }

    func test_summary_markedDayWithoutScreen_isScreenFreeDay() {
        let child = UUID()
        let mark = ScreenFreeDayMark(childId: child, day: T.date(2026, 3, 10, 12))
        let s = DaySummaryService.summary(day: T.date(2026, 3, 10), childId: child, sessions: [],
                                          activities: [], marks: [mark])
        XCTAssertTrue(s.isMarkedScreenFree)
        XCTAssertTrue(s.isScreenFreeDay)
        XCTAssertTrue(s.hasAnyRecord)
    }

    func test_summary_durationUnknown_countsRecordButNotMinutes() {
        let child = UUID()
        let activities = [T.activity(child: child, start: T.date(2026, 3, 10, 10), minutes: 45, durationUnknown: true)]
        let s = DaySummaryService.summary(day: T.date(2026, 3, 10), childId: child, sessions: [],
                                          activities: activities, marks: [])
        XCTAssertEqual(s.activityCount, 1)
        XCTAssertEqual(s.screenFreeMinutes, 0)
        XCTAssertTrue(s.isScreenFreeDay)
    }

    func test_summary_videoCallUnder24Months_notCounted() {
        let child = UUID()
        let session = T.session(child: child, start: T.date(2026, 3, 10, 10), minutes: 20)
        session.reason = .videoCall
        let infant = DaySummaryService.summary(day: T.date(2026, 3, 10), childId: child, sessions: [session],
                                               activities: [], marks: [], ageMonths: 18)
        let older = DaySummaryService.summary(day: T.date(2026, 3, 10), childId: child, sessions: [session],
                                              activities: [], marks: [], ageMonths: 30)
        XCTAssertEqual(infant.screenMinutes, 0)
        XCTAssertEqual(infant.sessionCount, 1)
        XCTAssertEqual(older.screenMinutes, 20)
    }

    func test_summaries_returnsOldestToNewest() {
        let child = UUID()
        let list = DaySummaryService.summaries(lastDays: 7, endingAt: T.date(2026, 3, 10, 15), childId: child,
                                               sessions: [], activities: [], marks: [])
        XCTAssertEqual(list.count, 7)
        XCTAssertEqual(list.first?.day, T.date(2026, 3, 4))
        XCTAssertEqual(list.last?.day, T.date(2026, 3, 10))
    }

    func test_recordedDays_andAverage_excludeEmptyDays() {
        let child = UUID()
        let sessions = [
            T.session(child: child, start: T.date(2026, 3, 4, 10), minutes: 60),
            T.session(child: child, start: T.date(2026, 3, 6, 10), minutes: 30)
        ]
        let marks = [ScreenFreeDayMark(childId: child, day: T.date(2026, 3, 8))]
        let days = DaySummaryService.recordedDays(childId: child, from: T.date(2026, 3, 4), to: T.date(2026, 3, 11),
                                                  sessions: sessions, activities: [], marks: marks)
        XCTAssertEqual(days.count, 3)
        XCTAssertEqual(DaySummaryService.averagePerRecordedDay(total: 90, recordedDayCount: days.count), 30)
        XCTAssertEqual(DaySummaryService.averagePerRecordedDay(total: 90, recordedDayCount: 0), 0)
    }

    func test_formatDuration() {
        XCTAssertEqual(DaySummaryService.formatDuration(45), "45 dk")
        XCTAssertEqual(DaySummaryService.formatDuration(120), "2 saat")
        XCTAssertEqual(DaySummaryService.formatDuration(75), "1 saat 15 dk")
        XCTAssertEqual(DaySummaryService.formatDuration(-5), "0 dk")
    }

    func test_timeline_sortedByStart() {
        let child = UUID()
        let sessions = [T.session(child: child, start: T.date(2026, 3, 10, 15), minutes: 20)]
        let activities = [T.activity(child: child, start: T.date(2026, 3, 10, 9), minutes: 30)]
        let entries = DaySummaryService.timeline(day: T.date(2026, 3, 10), childId: child,
                                                 sessions: sessions, activities: activities)
        XCTAssertEqual(entries.count, 2)
        XCTAssertEqual(entries.first?.id.hasPrefix("f-"), true, "İlk kayıt ekransız etkinlik olmalı")
    }

    func test_developmentBalance_hasAllAreas() {
        let balance = DaySummaryService.developmentBalance([], childId: UUID(),
                                                           from: T.date(2026, 3, 4), to: T.date(2026, 3, 11))
        XCTAssertEqual(balance.count, DevelopmentArea.allCases.count)
        XCTAssertEqual(DaySummaryService.balanceSuggestion(balance), "")
    }

    // MARK: - NotificationID

    func test_notificationIDs_managedPrefixes() {
        XCTAssertTrue(NotificationID.isManaged(NotificationID.dailyReport))
        XCTAssertTrue(NotificationID.isManaged(NotificationID.bedtime(UUID())))
        XCTAssertTrue(NotificationID.isManaged(NotificationID.evening(day: T.date(2026, 3, 10))))
        XCTAssertTrue(NotificationID.isManaged(NotificationID.mediaPlan(windowId: UUID(), weekday: 2)))
        XCTAssertFalse(NotificationID.isManaged(NotificationID.timer(UUID())))
        XCTAssertEqual(NotificationID.evening(day: T.date(2026, 3, 10)), "evening_log_20260310")
    }

    // MARK: - EvidenceTier

    func test_evidenceTier_mapping() {
        XCTAssertEqual(EvidenceTier(legacyKey: "strong"), .strong)
        XCTAssertEqual(EvidenceTier(legacyKey: "guideline"), .expert)
        XCTAssertEqual(EvidenceTier(legacyKey: "theory"), .expert)
        XCTAssertEqual(EvidenceTier(legacyKey: "moderate"), .emerging)
        XCTAssertEqual(EvidenceTier(contentTag: "guclu"), .strong)
        XCTAssertEqual(EvidenceTier(contentTag: "uzman"), .expert)
        XCTAssertEqual(EvidenceTier(contentTag: "yeni"), .emerging)
        XCTAssertNil(EvidenceTier(contentTag: "bilinmeyen"))
    }

    // MARK: - Sürüm notu / açılış kararı

    func test_releaseNotes_shouldShow() {
        XCTAssertTrue(ReleaseNotes.shouldShow(lastSeen: nil, current: "1.2"))
        XCTAssertTrue(ReleaseNotes.shouldShow(lastSeen: "1.1", current: "1.2"))
        XCTAssertFalse(ReleaseNotes.shouldShow(lastSeen: "1.2", current: "1.2"))
        XCTAssertFalse(ReleaseNotes.shouldShow(lastSeen: nil, current: "9.9"))
    }

    func test_launchDecision_priorityAndNoStacking() {
        XCTAssertEqual(LaunchSheetCoordinator.decide(onboardingCompleted: false, hasChildren: false,
                                                     lastShownVersion: nil, currentVersion: "1.2",
                                                     shownBlockingThisSession: false, tipEligible: true), .onboarding)
        XCTAssertEqual(LaunchSheetCoordinator.decide(onboardingCompleted: true, hasChildren: true,
                                                     lastShownVersion: "1.1", currentVersion: "1.2",
                                                     shownBlockingThisSession: false, tipEligible: true), .whatsNew)
        XCTAssertEqual(LaunchSheetCoordinator.decide(onboardingCompleted: true, hasChildren: true,
                                                     lastShownVersion: "1.2", currentVersion: "1.2",
                                                     shownBlockingThisSession: false, tipEligible: true), .tip)
        XCTAssertEqual(LaunchSheetCoordinator.decide(onboardingCompleted: true, hasChildren: true,
                                                     lastShownVersion: "1.2", currentVersion: "1.2",
                                                     shownBlockingThisSession: true, tipEligible: true), .noSheet)
    }

    // MARK: - İçerik kataloğu

    func test_contentCatalog_loadsFromAppBundle() throws {
        // Testler uygulama içinde (TEST_HOST) koştuğu için Bundle.main uygulama paketidir.
        let data = try ContentCatalog.load(from: .main)
        XCTAssertFalse(data.activities.isEmpty)
        XCTAssertGreaterThanOrEqual(data.onboardingSteps.count, 3)
        for activity in data.activities {
            XCTAssertNotNil(ScreenFreeCategory(rawValue: activity.kategoriId), "Bilinmeyen kategori: \(activity.kategoriId)")
        }
    }
}
