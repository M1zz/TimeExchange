import SwiftData
import XCTest
@testable import TimeExchange

@MainActor
final class BrushTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try ModelContainer(for: TimeCell.self, Recovery.self, Exchange.self,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    private func cells() throws -> [TimeCell] { try context.fetch(FetchDescriptor<TimeCell>()) }

    @discardableResult
    private func paint(_ color: TimeColor?, _ day: Int, _ slot: Slot) throws -> Bool {
        let date = Fixture.day(day)
        let existing = try cells().first { $0.day == date && $0.slot == slot }
        return Brush.paint(color, day: date, slot: slot, existing: existing, in: context)
    }

    func test_네_질문에_답하면_나를_위한_시간이_나온다() throws {
        try paint(.sold, 0, .forenoon)      // 3
        try paint(.joy, 0, .evening)        // 3
        try paint(.seed, 1, .lunch)         // 2
        try paint(.care, 1, .night)         // 7, 나를 위한 잠
        try paint(.care, 2, .night)         // 7, 고르지 않은 잠
        try cells().first { $0.day == Fixture.day(1) && $0.slot == .night }?.selfCare = .chosen

        let time = MyTime(monday: Fixture.monday, cells: try cells(), today: Fixture.day(7), calendar: Fixture.calendar)
        XCTAssertEqual(time.mine, 12)
        XCTAssertEqual(time.recorded, 22)
    }

    func test_다시_칠하면_칸이_늘지_않고_색만_바뀐다() throws {
        try paint(.sold, 0, .lunch)
        try paint(.joy, 0, .lunch)
        XCTAssertEqual(try cells().map(\.color), [.joy])
    }

    func test_지우면_안개로_돌아간다() throws {
        try paint(.joy, 0, .lunch)
        try paint(nil, 0, .lunch)
        XCTAssertTrue(try cells().isEmpty)
    }

    func test_전표가_붙은_칸은_칠하지도_지우지도_않는다() throws {
        context.insert(TimeCell(day: Fixture.day(0), slot: .lunch, color: .sold, won: 1000))
        XCTAssertFalse(try paint(.joy, 0, .lunch))
        XCTAssertFalse(try paint(nil, 0, .lunch))
        XCTAssertEqual(try cells().first?.color, .sold)
        XCTAssertEqual(try cells().first?.won, 1000)
    }
}
