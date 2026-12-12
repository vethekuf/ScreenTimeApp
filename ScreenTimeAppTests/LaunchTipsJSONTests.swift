import Foundation
import XCTest
@testable import ScreenTimeApp

final class LaunchTipsJSONTests: XCTestCase {
    private func tips() throws -> [LaunchTip] {
        try LaunchTipService.loadTips(from: .main)
    }

    func test_decodes_strictly_and_count() throws {
        let list = try tips()
        XCTAssertEqual(list.count, 224)
    }

    func test_ids_unique() throws {
        let ids = try tips().map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count)
    }

    func test_everyTip_hasKnownEvidenceTag() throws {
        for tip in try tips() {
            XCTAssertNotNil(EvidenceTier(contentTag: tip.evidenceTag), tip.id)
        }
    }

    func test_category_hasExplicitIcon() throws {
        for tip in try tips() {
            XCTAssertNotEqual(tip.categoryIcon, "sparkles", tip.id + " " + tip.category)
        }
    }

    func test_ageRange_valid() throws {
        for tip in try tips() {
            let minAge = tip.ageMinMonths ?? 0
            let maxAge = tip.ageMaxMonths ?? 216
            XCTAssertLessThanOrEqual(minAge, maxAge, tip.id)
        }
    }

    func test_rawBytes_noBOM() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "launch_tips_tr", withExtension: "json"))
        let data = try Data(contentsOf: url)
        XCTAssertEqual(data.first, 0x5B)
    }

    func test_service_nextTip_respectsAge() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: UUID().uuidString))
        let service = LaunchTipService(bundle: .main, defaults: defaults)
        for _ in 0..<20 {
            let tip = try XCTUnwrap(service.nextTip(ageMonths: 30))
            XCTAssertTrue(tip.fits(ageMonths: 30), tip.id)
            service.markShown(tip)
        }
    }

    func test_service_noRepeatUntilAllShown() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: UUID().uuidString))
        let service = LaunchTipService(bundle: .main, defaults: defaults)
        var seen = Set<String>()
        for _ in 0..<service.allTips.count {
            let tip = try XCTUnwrap(service.nextTip())
            XCTAssertFalse(seen.contains(tip.id), tip.id)
            seen.insert(tip.id)
            service.markShown(tip)
        }
    }

    func test_generalInsights_idsUnique_andTier() {
        let ids = GeneralInsights.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertEqual(GeneralInsights.all.first?.tier, .expert)
    }

    func test_pdfFileName_asciiSafe() {
        XCTAssertEqual(ReportPDFRenderer.sanitize("Ayşe Nur/Çağ:"), "Ayse_NurCag")
    }
}
