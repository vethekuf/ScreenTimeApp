import Foundation
import XCTest
@testable import ScreenTimeApp

final class MotivationTests: XCTestCase {
    private let childId = UUID()

    private func day(_ d: Int, screen: Int = 0, free: Int = 0, sessions: Int = 0, activities: Int = 0,
                     marked: Bool = false, limit: Int? = 60) -> DaySummary {
        DaySummary(day: T.date(2026, 3, d), screenMinutes: screen, screenFreeMinutes: free,
                   sessionCount: sessions, activityCount: activities, isMarkedScreenFree: marked, dailyLimit: limit)
    }

    private func activity(_ d: Int, key: String, category: ScreenFreeCategory, minutes: Int = 30) -> ScreenFreeActivity {
        ScreenFreeActivity(childId: childId, startTime: T.date(2026, 3, d, 10), durationMinutes: minutes,
                           category: category, activityKey: key, title: key)
    }

    private func requireCatalog() throws {
        if ContentCatalog.shared.badges.isEmpty {
            throw XCTSkip("Katalog test paketinde yüklenemedi")
        }
    }

    // MARK: - Seriler

    func testRecordStreakCountsBackFromToday() {
        let days = [day(1, sessions: 1), day(2, activities: 1), day(3, sessions: 1), day(4, activities: 2)]
        XCTAssertEqual(MotivationService.recordStreak(days: days, today: T.date(2026, 3, 4, 12)), 4)
    }

    func testRecordStreakStartsFromYesterdayWhenTodayEmpty() {
        let days = [day(2, sessions: 1), day(3, sessions: 1), day(4)]
        XCTAssertEqual(MotivationService.recordStreak(days: days, today: T.date(2026, 3, 4, 9)), 2)
    }

    func testRecordStreakBrokenByGap() {
        let days = [day(1, sessions: 1), day(3, sessions: 1), day(4, sessions: 1)]
        XCTAssertEqual(MotivationService.recordStreak(days: days, today: T.date(2026, 3, 4, 9)), 2)
    }

    func testScreenFreeActivityStreakIgnoresScreenOnlyDays() {
        let days = [day(2, activities: 1), day(3, sessions: 2), day(4, activities: 1)]
        XCTAssertEqual(MotivationService.screenFreeActivityStreak(days: days, today: T.date(2026, 3, 4, 9)), 1)
    }

    func testEmptyStreakIsZero() {
        XCTAssertEqual(MotivationService.recordStreak(days: [], today: Date()), 0)
    }

    // MARK: - En güzel gün

    func testBestDayPrefersWithinLimitAndMoreScreenFree() {
        let over = day(2, screen: 120, free: 200, sessions: 2, activities: 3)
        let good = day(3, screen: 30, free: 90, sessions: 1, activities: 2)
        let less = day(4, screen: 10, free: 40, sessions: 1, activities: 1)
        XCTAssertEqual(MotivationService.bestDay(days: [over, good, less], dailyLimit: 60)?.day, good.day)
    }

    func testBestDayFallsBackToMostScreenFree() {
        let a = day(2, screen: 120, free: 50, sessions: 2, activities: 1)
        let b = day(3, screen: 100, free: 80, sessions: 2, activities: 1)
        XCTAssertEqual(MotivationService.bestDay(days: [a, b], dailyLimit: 60)?.day, b.day)
    }

    func testBestDayNilWithoutRecords() {
        XCTAssertNil(MotivationService.bestDay(days: [day(1), day(2)], dailyLimit: 60))
    }

    func testBestDayTieGoesToLaterDay() {
        let a = day(2, free: 60, activities: 1)
        let b = day(3, free: 60, activities: 1)
        XCTAssertEqual(MotivationService.bestDay(days: [a, b], dailyLimit: 60)?.day, b.day)
    }

    // MARK: - Rozetler

    func testFirstStepBadge() throws {
        try requireCatalog()
        let earned = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 48, sessions: [],
                                                      activities: [activity(2, key: "parkta_oyun", category: .movement)],
                                                      marks: [], hasMediaPlan: false, now: T.date(2026, 3, 10))
        XCTAssertTrue(earned.contains("ilk_adim"))
        XCTAssertFalse(earned.contains("aile_plani"))
    }

    func testNoBadgesWithoutActivities() throws {
        try requireCatalog()
        let earned = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 48, sessions: [], activities: [],
                                                      marks: [], hasMediaPlan: false, now: T.date(2026, 3, 10))
        XCTAssertTrue(earned.isEmpty)
    }

    func testMediaPlanBadge() throws {
        try requireCatalog()
        let earned = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 48, sessions: [], activities: [],
                                                      marks: [], hasMediaPlan: true, now: T.date(2026, 3, 10))
        XCTAssertTrue(earned.contains("aile_plani"))
    }

    func testBookWormNeedsFiveDaysInOneWeek() throws {
        try requireCatalog()
        // 2026-03-02 Pazartesi; 2–6 Mart aynı hafta
        let five = (2...6).map { activity($0, key: "birlikte_okuma", category: .language) }
        let earned = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 48, sessions: [], activities: five,
                                                      marks: [], hasMediaPlan: false, now: T.date(2026, 3, 20))
        XCTAssertTrue(earned.contains("kitap_kurdu_haftasi"))

        // Hafta sınırını aşan 5 gün (Cmt–Çar) rozet vermez
        let split = [7, 8, 9, 10, 11].map { activity($0, key: "birlikte_okuma", category: .language) }
        let earnedSplit = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 48, sessions: [], activities: split,
                                                           marks: [], hasMediaPlan: false, now: T.date(2026, 3, 20))
        XCTAssertFalse(earnedSplit.contains("kitap_kurdu_haftasi"))
    }

    func testConsecutiveDaysBadge() throws {
        try requireCatalog()
        let seven = (1...7).map { activity($0, key: "parkta_oyun", category: .movement, minutes: 10) }
        let earned = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 48, sessions: [], activities: seven,
                                                      marks: [], hasMediaPlan: false, now: T.date(2026, 3, 20))
        XCTAssertTrue(earned.contains("istikrar_serisi"))
        let six = Array(seven.prefix(6))
        let earnedSix = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 48, sessions: [], activities: six,
                                                         marks: [], hasMediaPlan: false, now: T.date(2026, 3, 20))
        XCTAssertFalse(earnedSix.contains("istikrar_serisi"))
    }

    func testOtherChildActivitiesIgnored() throws {
        try requireCatalog()
        let other = ScreenFreeActivity(childId: UUID(), startTime: T.date(2026, 3, 2, 10), durationMinutes: 30,
                                       category: .movement, title: "x")
        let earned = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 48, sessions: [], activities: [other],
                                                      marks: [], hasMediaPlan: false, now: T.date(2026, 3, 10))
        XCTAssertTrue(earned.isEmpty)
    }

    func testEstimatedIntensityGoalNeverTriggersMovementBadge() throws {
        try requireCatalog()
        // 5+ yaş hareket hedefi "orta-yüksek yoğunluk" (tahmini) → hareket_yildizi gösterilmez/tetiklenmez
        let badge = try XCTUnwrap(MotivationService.badge(id: "hareket_yildizi"))
        XCTAssertFalse(MotivationService.isApplicable(badge, ageMonths: 84))
        let lots = (2...8).map { activity($0, key: "parkta_oyun", category: .movement, minutes: 240) }
        let earned = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 84, sessions: [], activities: lots,
                                                      marks: [], hasMediaPlan: false, now: T.date(2026, 3, 20))
        XCTAssertFalse(earned.contains("hareket_yildizi"))
    }

    func testMovementBadgeForToddlers() throws {
        try requireCatalog()
        // 1-2 yaş: günde 180 dk hareket, haftada 4 gün
        let days = (2...5).map { activity($0, key: "parkta_oyun", category: .movement, minutes: 180) }
        let earned = MotivationService.earnedBadgeIds(childId: childId, ageMonths: 24, sessions: [], activities: days,
                                                      marks: [], hasMediaPlan: false, now: T.date(2026, 3, 20))
        XCTAssertTrue(earned.contains("hareket_yildizi"))
    }

    func testTummyTimeBadgeHiddenAfterInfancy() throws {
        try requireCatalog()
        XCTAssertFalse(MotivationService.applicableBadges(ageMonths: 30).contains { $0.id == "yuzustu_sampiyonu" })
    }

    func testProgressIsCappedAtTarget() throws {
        try requireCatalog()
        let badge = try XCTUnwrap(MotivationService.badge(id: "ilk_adim"))
        let list = (2...4).map { activity($0, key: "parkta_oyun", category: .movement) }
        let progress = try XCTUnwrap(MotivationService.progress(for: badge, childId: childId, ageMonths: 48,
                                                                activities: list, hasMediaPlan: false,
                                                                now: T.date(2026, 3, 10)))
        XCTAssertEqual(progress.current, progress.target)
    }

    // MARK: - Görüldü bilgisi

    func testSeenBadgesPerChild() throws {
        let suite = "motivation.tests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let other = UUID()

        XCTAssertEqual(MotivationService.newlyEarned(["ilk_adim"], childId: childId, defaults: defaults), ["ilk_adim"])
        MotivationService.markSeen(["ilk_adim"], childId: childId, defaults: defaults)
        XCTAssertTrue(MotivationService.newlyEarned(["ilk_adim"], childId: childId, defaults: defaults).isEmpty)
        XCTAssertEqual(MotivationService.newlyEarned(["ilk_adim"], childId: other, defaults: defaults), ["ilk_adim"])
    }

    func testCelebrateOncePerDay() throws {
        let suite = "motivation.tests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let now = T.date(2026, 3, 5, 10)
        XCTAssertTrue(MotivationService.canCelebrateToday(now: now, defaults: defaults))
        MotivationService.noteCelebrated(now: now, defaults: defaults)
        XCTAssertFalse(MotivationService.canCelebrateToday(now: now, defaults: defaults))
        XCTAssertTrue(MotivationService.canCelebrateToday(now: T.date(2026, 3, 6, 10), defaults: defaults))
    }
}
