import Foundation
import SwiftData
import XCTest
@testable import ScreenTimeApp

/// Şema bekçisi: yeni model şemaya eklenmeyi unutursa burada kırılır, sahada çökmez.
@MainActor
final class SchemaTests: XCTestCase {
    var container: ModelContainer!
    var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try TestStore.makeContainer()
    }

    override func tearDown() async throws {
        container = nil
    }

    func test_schema_containsAllModels() {
        let names = Set(AppSchema.models.map { String(describing: $0) })
        for expected in ["ScreenSession", "ChildProfile", "CourseSchedule", "AnalysisReport", "DailyTip",
                         "AppSettings", "ContentRatingData", "QuickTemplateModel",
                         "ScreenFreeActivity", "ScreenFreeDayMark", "MediaPlan"] {
            XCTAssertTrue(names.contains(expected), "Şemada eksik model: \(expected)")
        }
    }

    func test_newModels_insertAndFetch() throws {
        let childId = UUID()
        context.insert(T.activity(child: childId, start: T.date(2026, 3, 10, 10), minutes: 30))
        context.insert(ScreenFreeDayMark(childId: childId, day: T.date(2026, 3, 10, 15)))
        context.insert(MediaPlan())
        try context.save()

        XCTAssertEqual(try context.fetch(FetchDescriptor<ScreenFreeActivity>()).count, 1)
        let marks = try context.fetch(FetchDescriptor<ScreenFreeDayMark>())
        XCTAssertEqual(marks.count, 1)
        XCTAssertEqual(marks.first?.day, T.cal.startOfDay(for: T.date(2026, 3, 10)))
        XCTAssertEqual(try context.fetch(FetchDescriptor<MediaPlan>()).count, 1)
    }

    func test_screenSession_newOptionalFields_defaultToNil() throws {
        let session = T.session(child: UUID(), start: T.date(2026, 3, 10, 9), minutes: 20)
        context.insert(session)
        try context.save()
        XCTAssertNil(session.placeRaw)
        XCTAssertNil(session.reasonRaw)
        XCTAssertNil(session.duringMeal)
        XCTAssertNil(session.nearBedtime)
        XCTAssertNil(session.place)
        XCTAssertNil(session.reason)
    }

    func test_screenFreeDayService_markIsIdempotent_andUnmarkRemoves() throws {
        let childId = UUID()
        let day = T.date(2026, 3, 10, 18)
        try ScreenFreeDayService.mark(childId: childId, day: day, in: context)
        try ScreenFreeDayService.mark(childId: childId, day: day, in: context)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ScreenFreeDayMark>()).count, 1)
        XCTAssertTrue(ScreenFreeDayService.isMarked(childId: childId, day: day, in: context))

        try ScreenFreeDayService.unmark(childId: childId, day: day, in: context)
        XCTAssertFalse(ScreenFreeDayService.isMarked(childId: childId, day: day, in: context))
    }

    func test_canMark_falseWhenCountedScreenExists_trueForInfantVideoCall() throws {
        let childId = UUID()
        let day = T.date(2026, 3, 10)
        let session = T.session(child: childId, start: T.date(2026, 3, 10, 11), minutes: 15)
        session.reason = .videoCall
        context.insert(session)
        try context.save()

        XCTAssertFalse(ScreenFreeDayService.canMark(childId: childId, day: day, childAgeMonths: 36, in: context))
        XCTAssertTrue(ScreenFreeDayService.canMark(childId: childId, day: day, childAgeMonths: 18, in: context))
    }
}
