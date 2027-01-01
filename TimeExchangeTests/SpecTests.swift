import LeeoKit
import SwiftData
import XCTest
@testable import TimeExchange

final class SpecTests: XCTestCase {
    func testSpecIsReleasable() {
        let errors = LeeoPreflight.audit(TimeSpec.self).filter { $0.severity == .error }
        XCTAssertTrue(errors.isEmpty, "\(errors)")
    }

    /// iCloud 권한이 생겨도 기록은 동기화하지 않는다.
    func testRecordsNeverSync() throws {
        let store = try TimeStore.open(inMemory: true)
        XCTAssertEqual(store.configurations.count, 1)
        XCTAssertNil(store.configurations.first?.cloudKitContainerIdentifier)
    }

    func testShortcutReadsTheChosenWeek() {
        let calendar = Calendar.current
        let thisMonday = Week.monday(of: .now, calendar: calendar)
        let lastMonday = calendar.date(byAdding: .day, value: -7, to: thisMonday)!
        XCTAssertEqual(WeekChoice.this.myTime(cells: []).monday, thisMonday)
        XCTAssertEqual(WeekChoice.last.myTime(cells: []).monday, lastMonday)
    }
}
