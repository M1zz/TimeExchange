import SwiftData
import XCTest
@testable import TimeExchange

final class WeeklyReadingTests: XCTestCase {
    private func read(_ cells: [TimeCell], recoveries: [Recovery] = []) -> WeeklyReading {
        WeeklyReading.compute(days: Week.days(from: Fixture.monday, calendar: Fixture.calendar),
                              throughIndex: 6,
                              allCells: cells,
                              recoveries: recoveries,
                              exchanges: [],
                              today: Fixture.day(7),
                              calendar: Fixture.calendar)
    }

    func test_색마다_붙은_돈을_따로_센다() {
        let r = read([
            TimeCell(day: Fixture.day(0), slot: .forenoon, color: .sold, won: 120_000, tag: "멘토링"),
            TimeCell(day: Fixture.day(0), slot: .evening, color: .joy, won: 30_000),
            TimeCell(day: Fixture.day(1), slot: .dawn, color: .care, won: 15_000)
        ])
        XCTAssertEqual(r.soldTotal, 120_000)
        XCTAssertEqual(r.joyCost, 30_000)
        XCTAssertEqual(r.careCost, 15_000)
        XCTAssertEqual(r.fogCells, 53)
    }

    func test_회수는_지난_주의_파란_칸까지_나눈다() {
        let r = read([
            TimeCell(day: Fixture.day(-3), slot: .night, color: .seed, tag: "글"),
            TimeCell(day: Fixture.day(0), slot: .night, color: .seed, tag: "글")
        ], recoveries: [Recovery(tag: "글", won: 180_000, date: Fixture.day(1))])
        XCTAssertEqual(r.seedTags.first?.perCell, 90_000)
    }
}

final class ExchangeTests: XCTestCase {
    private func buy(won: Double) -> Exchange {
        Exchange(kind: .withdrawal, title: "저녁", won: won, hours: 3, myRateAtTime: 20_000)
    }

    func test_시급보다_싸게_사면_시간이_늘어난다() {
        XCTAssertEqual(buy(won: 40_000).netHours, 1, accuracy: 0.0001)
        XCTAssertGreaterThan(buy(won: 40_000).ratio, 1)
    }

    func test_시급보다_비싸게_사면_시간이_줄어든다() {
        XCTAssertEqual(buy(won: 80_000).netHours, -1, accuracy: 0.0001)
        XCTAssertLessThan(buy(won: 80_000).ratio, 1)
    }
}
