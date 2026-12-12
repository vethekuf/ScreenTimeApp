import Foundation
import SwiftData
import XCTest
@testable import ScreenTimeApp

/// P2: hızlı kayıt, sayaç, "ekrandan sonra" kuralı, kazanım notu, yatışa yakınlık.
@MainActor
final class RecordTests: XCTestCase {
    var container: ModelContainer!
    var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try TestStore.makeContainer()
    }

    override func tearDown() async throws {
        container = nil
    }

    private func makeDefaults() -> UserDefaults {
        let name = "RecordTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    // MARK: - QuickRecordService

    func test_quickAdd_withoutHistory_usesDefaults() throws {
        let child = UUID()
        let end = T.date(2026, 3, 10, 15)
        let session = try QuickRecordService.quickAdd(childId: child, minutes: 30, endingAt: end, in: context)
        XCTAssertEqual(session.durationMinutes, 30)
        XCTAssertEqual(session.contentCategory, .tvCartoons)
        XCTAssertEqual(session.deviceType, .tv)
        XCTAssertEqual(session.specificContent, QuickRecordService.defaultTitle)
        XCTAssertEqual(session.endTime, end)
    }

    func test_repeatLast_copiesLastSession() throws {
        let child = UUID()
        let first = T.session(child: child, start: T.date(2026, 3, 10, 9), minutes: 45, category: .educationalApps,
                              coViewing: true, title: "Bluey")
        first.placeRaw = ScreenPlace.car.rawValue
        context.insert(first)
        try context.save()

        let end = T.date(2026, 3, 10, 18)
        let repeated = try QuickRecordService.repeatLast(childId: child, endingAt: end, in: context)
        XCTAssertNotNil(repeated)
        XCTAssertEqual(repeated?.durationMinutes, 45)
        XCTAssertEqual(repeated?.contentCategory, .educationalApps)
        XCTAssertEqual(repeated?.specificContent, "Bluey")
        XCTAssertEqual(repeated?.coViewing, true)
        XCTAssertEqual(repeated?.place, .car)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ScreenSession>()).count, 2)
    }

    func test_repeatLast_withoutHistory_returnsNil() throws {
        XCTAssertNil(try QuickRecordService.repeatLast(childId: UUID(), in: context))
    }

    func test_undo_removesSession() throws {
        let session = try QuickRecordService.quickAdd(childId: UUID(), minutes: 15, endingAt: T.date(2026, 3, 10, 12), in: context)
        try QuickRecordService.undo(session, in: context)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ScreenSession>()).count, 0)
    }

    func test_insert_countedSession_removesScreenFreeMark() throws {
        let child = UUID()
        context.insert(ScreenFreeDayMark(childId: child, day: T.date(2026, 3, 10)))
        try context.save()
        _ = try QuickRecordService.quickAdd(childId: child, minutes: 20, endingAt: T.date(2026, 3, 10, 16), in: context)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ScreenFreeDayMark>()).count, 0)
    }

    func test_undo_restoresRemovedScreenFreeMark() throws {
        let child = UUID()
        context.insert(ScreenFreeDayMark(childId: child, day: T.date(2026, 3, 10)))
        try context.save()
        let session = try QuickRecordService.quickAdd(childId: child, minutes: 20, endingAt: T.date(2026, 3, 10, 16), in: context)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ScreenFreeDayMark>()).count, 0)
        try QuickRecordService.undo(session, in: context)
        let marks = try context.fetch(FetchDescriptor<ScreenFreeDayMark>())
        XCTAssertEqual(marks.count, 1)
        XCTAssertEqual(marks.first?.day, T.cal.startOfDay(for: T.date(2026, 3, 10)))
    }

    func test_pruneDated_removesOldAndInvalidKeys() {
        let defaults = makeDefaults()
        let now = T.date(2026, 3, 20, 12)
        defaults.set(1, forKey: "record.afterPromptCount.20260319")
        defaults.set(1, forKey: "record.afterPromptCount.20260301")
        defaults.set(["x"], forKey: "record.gainShown.20260305")
        defaults.set(["x"], forKey: "record.gainShown.bozuk")
        RecordDefaultsMaintenance.pruneDated(olderThanDays: 7, now: now, defaults: defaults)
        XCTAssertNotNil(defaults.object(forKey: "record.afterPromptCount.20260319"))
        XCTAssertNil(defaults.object(forKey: "record.afterPromptCount.20260301"))
        XCTAssertNil(defaults.object(forKey: "record.gainShown.20260305"))
        XCTAssertNil(defaults.object(forKey: "record.gainShown.bozuk"))

        defaults.set(true, forKey: "record.detailsExpanded")
        RecordDefaultsMaintenance.removeAll(defaults: defaults)
        XCTAssertNil(defaults.object(forKey: "record.afterPromptCount.20260319"))
        XCTAssertNil(defaults.object(forKey: "record.detailsExpanded"))
    }

    func test_insert_infantVideoCall_keepsScreenFreeMark() throws {
        let child = UUID()
        context.insert(ScreenFreeDayMark(childId: child, day: T.date(2026, 3, 10)))
        try context.save()
        let session = T.session(child: child, start: T.date(2026, 3, 10, 11), minutes: 10)
        session.reason = .videoCall
        try QuickRecordService.insert(session, childAgeMonths: 18, in: context)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ScreenFreeDayMark>()).count, 1)
    }

    // MARK: - ScreenTimerStore

    func test_timer_startStopCancel_persists() {
        let defaults = makeDefaults()
        let child = UUID()
        let store = ScreenTimerStore(defaults: defaults)
        store.start(childId: child)
        XCTAssertTrue(store.isRunning(childId: child))

        // Yeni örnek aynı sayacı diskten okur
        let reloaded = ScreenTimerStore(defaults: defaults)
        XCTAssertTrue(reloaded.isRunning(childId: child))

        // 60 sn'den kısa sayaç kayıt aralığı döndürmez
        XCTAssertNil(reloaded.stop(childId: child))
        XCTAssertFalse(reloaded.isRunning(childId: child))
        XCTAssertNil(defaults.string(forKey: ScreenTimerStore.storageKey))

        reloaded.start(childId: child)
        reloaded.cancel(childId: child)
        XCTAssertFalse(reloaded.isRunning(childId: child))
    }

    func test_timer_stopWhenNotRunning_returnsNil() {
        let store = ScreenTimerStore(defaults: makeDefaults())
        XCTAssertNil(store.stop(childId: UUID()))
    }

    // MARK: - AfterScreenPromptPolicy

    func test_afterScreenPolicy_rules() {
        let defaults = makeDefaults()
        let now = T.date(2026, 3, 10, 18)
        let recentEnd = now.addingTimeInterval(-10 * 60)
        XCTAssertTrue(AfterScreenPromptPolicy.shouldAsk(sessionEnd: recentEnd, childAgeMonths: 60, isEnabled: true, now: now, defaults: defaults))
        XCTAssertFalse(AfterScreenPromptPolicy.shouldAsk(sessionEnd: recentEnd, childAgeMonths: 60, isEnabled: false, now: now, defaults: defaults))
        XCTAssertFalse(AfterScreenPromptPolicy.shouldAsk(sessionEnd: recentEnd, childAgeMonths: 160, isEnabled: true, now: now, defaults: defaults))
        XCTAssertFalse(AfterScreenPromptPolicy.shouldAsk(sessionEnd: now.addingTimeInterval(-3 * 3600), childAgeMonths: 60, isEnabled: true, now: now, defaults: defaults))

        AfterScreenPromptPolicy.noteAsked(now: now, defaults: defaults)
        AfterScreenPromptPolicy.noteAsked(now: now, defaults: defaults)
        XCTAssertFalse(AfterScreenPromptPolicy.shouldAsk(sessionEnd: recentEnd, childAgeMonths: 60, isEnabled: true, now: now, defaults: defaults))
    }

    // MARK: - Yatışa yakınlık

    func test_isNearBedtime() {
        let bedtime = 20 * 60 + 30
        XCTAssertTrue(SessionContextFields.isNearBedtime(start: T.date(2026, 3, 10, 19, 45), end: T.date(2026, 3, 10, 20, 15),
                                                         bedtimeMinuteOfDay: bedtime))
        XCTAssertFalse(SessionContextFields.isNearBedtime(start: T.date(2026, 3, 10, 15), end: T.date(2026, 3, 10, 16),
                                                          bedtimeMinuteOfDay: bedtime))
        XCTAssertFalse(SessionContextFields.isNearBedtime(start: T.date(2026, 3, 10, 19), end: T.date(2026, 3, 10, 20),
                                                          bedtimeMinuteOfDay: nil))
    }

    // MARK: - ScreenFreeCatalog

    func test_catalog_optionsBelongToCategory() {
        for category in ScreenFreeCategory.allCases where category != .other {
            for option in ScreenFreeCatalog.options(for: category, ageMonths: 60) {
                XCTAssertEqual(option.category, category)
                XCTAssertFalse(option.title.isEmpty)
            }
        }
        XCTAssertTrue(ScreenFreeCatalog.options(for: .other, ageMonths: 60).isEmpty)
    }

    func test_gainNote_neverEmpty_andPlaceholdersFilled() {
        for category in ScreenFreeCategory.allCases {
            for age in [6, 30, 60, 120, 180] {
                let note = ScreenFreeCatalog.gainNote(category: category, activityKey: nil, minutes: 20, ageMonths: age)
                XCTAssertFalse(note.body.isEmpty)
                XCTAssertFalse(note.body.contains("{kalan}"))
                XCTAssertFalse(note.body.contains("{kayitli}"))
            }
        }
    }

    func test_recent_deduplicatesAndOrdersNewestFirst() {
        let child = UUID()
        let older = T.activity(child: child, start: T.date(2026, 3, 9, 10), minutes: 30)
        older.title = "Parkta oyun"
        older.createdAt = T.date(2026, 3, 9, 10)
        let newer = T.activity(child: child, start: T.date(2026, 3, 10, 10), minutes: 45)
        newer.title = "Parkta oyun"
        newer.createdAt = T.date(2026, 3, 10, 10)
        let other = T.activity(child: child, start: T.date(2026, 3, 10, 12), minutes: 20, category: .language)
        other.title = "Kitap"
        other.createdAt = T.date(2026, 3, 10, 12)

        let list = ScreenFreeCatalog.recent(from: [older, newer, other], childId: child, limit: 6)
        XCTAssertEqual(list.count, 2)
        XCTAssertEqual(list.first?.title, "Kitap")
        XCTAssertEqual(list.last?.minutes, 45)
    }

    func test_chipTitle() {
        XCTAssertEqual(RecordFormat.chipTitle(minutes: 45), "45 dk")
        XCTAssertEqual(RecordFormat.chipTitle(minutes: 60), "1 saat")
        XCTAssertEqual(RecordFormat.chipTitle(minutes: 90), "1,5 saat")
        XCTAssertEqual(RecordFormat.chipTitle(minutes: 120), "2 saat")
    }
}
