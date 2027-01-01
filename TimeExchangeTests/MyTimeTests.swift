import SwiftData
import XCTest
@testable import TimeExchange

/// 2026-12-21(월)부터의 한 주를 기준으로 삼는다.
enum Fixture {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return c
    }()

    static let monday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 21))!

    static func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: monday)!
    }
}

final class MyTimeTests: XCTestCase {
    func test_요일마다_다_지나간_최근_주만_더한다() {
        let hours = MyTime.byWeekday(cells: [
            TimeCell(day: Fixture.day(0), slot: .night, color: .joy),      // 월 7
            TimeCell(day: Fixture.day(-7), slot: .lunch, color: .seed),    // 앞 주 월 2
            TimeCell(day: Fixture.day(6), slot: .lunch, color: .joy),      // 일 2
            TimeCell(day: Fixture.day(1), slot: .forenoon, color: .sold),  // 판 시간
            TimeCell(day: Fixture.day(7), slot: .night, color: .joy),      // 이번 주
            TimeCell(day: Fixture.day(-56), slot: .night, color: .joy)     // 아홉 주 전
        ], today: Fixture.day(8), calendar: Fixture.calendar)
        XCTAssertEqual(hours, [9, 0, 0, 0, 0, 0, 2])
    }

    private func measure(_ cells: [TimeCell], today: Int, monday: Date = Fixture.monday) -> MyTime {
        MyTime(monday: monday, cells: cells, today: Fixture.day(today), calendar: Fixture.calendar)
    }

    func test_누린_시간과_심은_시간만_시간_길이로_더한다() {
        let t = measure([
            TimeCell(day: Fixture.day(0), slot: .night, color: .joy),       // 7
            TimeCell(day: Fixture.day(1), slot: .lunch, color: .seed),      // 2
            TimeCell(day: Fixture.day(1), slot: .forenoon, color: .sold),   // 3
            TimeCell(day: Fixture.day(2), slot: .dawn, color: .care)        // 2
        ], today: 7)
        XCTAssertEqual(t.mine, 9)
        XCTAssertEqual(t.recorded, 14)
        XCTAssertEqual(t.pastHours, 168)
        XCTAssertEqual(t.fog, 154)
        XCTAssertEqual(t.share, 9.0 / 168, accuracy: 0.0001)
    }

    func test_돌봄은_운동이거나_직접_고른_칸만_센다() {
        let t = measure([
            TimeCell(day: Fixture.day(0), slot: .night, color: .care),                          // 고르지 않은 잠 7
            TimeCell(day: Fixture.day(1), slot: .night, color: .care, selfCare: .chosen),       // 나를 위한 잠 7
            TimeCell(day: Fixture.day(1), slot: .dawn, color: .care, selfCare: .exercise)       // 운동 2
        ], today: 7)
        XCTAssertEqual(t.selfCare, 9)
        XCTAssertEqual(t.otherCare, 7)
        XCTAssertEqual(t.mine, 9)
        XCTAssertEqual(t.recorded, 16)
    }

    func test_색을_바꾸면_나를_위한_표시도_지워진다() {
        let cell = TimeCell(day: Fixture.day(0), slot: .dawn, color: .care, selfCare: .exercise)
        XCTAssertTrue(cell.hasLedger)
        cell.repaint(to: .sold)
        cell.repaint(to: .care)
        XCTAssertFalse(cell.isMine)
    }

    func test_주_중간이면_오늘까지만_분모에_넣는다() {
        let t = measure([
            TimeCell(day: Fixture.day(0), slot: .evening, color: .joy),
            TimeCell(day: Fixture.day(4), slot: .evening, color: .joy)      // 아직 오지 않은 날
        ], today: 1)
        XCTAssertEqual(t.pastHours, 48)
        XCTAssertEqual(t.mine, 3)
    }

    func test_다른_주의_칸은_세지_않는다() {
        let t = measure([
            TimeCell(day: Fixture.day(-1), slot: .night, color: .joy),
            TimeCell(day: Fixture.day(7), slot: .night, color: .joy)
        ], today: 7)
        XCTAssertEqual(t.recorded, 0)
    }

    func test_아직_오지_않은_주는_0으로_나누지_않는다() {
        let t = measure([], today: -1)
        XCTAssertEqual(t.pastHours, 0)
        XCTAssertEqual(t.share, 0)
    }

    func test_흐름은_처음_기록한_주부터_이번_주까지다() {
        let cells = [
            TimeCell(day: Fixture.day(-14), slot: .lunch, color: .seed),
            TimeCell(day: Fixture.day(0), slot: .night, color: .joy)
        ]
        let weeks = MyTime.recentWeeks(cells: cells, today: Fixture.day(0), calendar: Fixture.calendar)
        XCTAssertEqual(weeks.map(\.monday), [Fixture.day(-14), Fixture.day(-7), Fixture.day(0)])
        XCTAssertEqual(weeks.map(\.mine), [2, 0, 7])
    }

    func test_첫_주와_최근_주는_다_지나간_주만_견준다() {
        let cells = [
            TimeCell(day: Fixture.day(-14), slot: .lunch, color: .seed),    // 첫 주 2
            TimeCell(day: Fixture.day(-7), slot: .evening, color: .joy),    // 최근 주 3
            TimeCell(day: Fixture.day(0), slot: .night, color: .joy)        // 아직 끝나지 않은 이번 주
        ]
        let pair = MyTime.firstAndLatest(cells: cells, today: Fixture.day(1), calendar: Fixture.calendar)
        XCTAssertEqual(pair?.first.mine, 2)
        XCTAssertEqual(pair?.latest.mine, 3)
    }

    func test_지나간_주가_하나뿐이면_견주지_않는다() {
        let cells = [
            TimeCell(day: Fixture.day(-7), slot: .lunch, color: .seed),
            TimeCell(day: Fixture.day(0), slot: .night, color: .joy)
        ]
        XCTAssertNil(MyTime.firstAndLatest(cells: cells, today: Fixture.day(1), calendar: Fixture.calendar))
    }
}

final class ReminderTests: XCTestCase {
    func test_고른_요일과_시각에_한_주에_한_번_울린다() {
        let c = Reminder.trigger(weekday: 1, minutes: 20 * 60 + 30)
        XCTAssertEqual(c, DateComponents(hour: 20, minute: 30, weekday: 1))
    }
}

final class ShareImageTests: XCTestCase {
    @MainActor
    func test_한_주를_그림으로_만든다() throws {
        let cells = [TimeCell(day: Fixture.day(0), slot: .night, color: .joy)]
        let time = MyTime(monday: Fixture.monday, cells: cells, today: Fixture.day(7), calendar: Fixture.calendar)
        let colors: [[TimeColor?]] = Array(repeating: Array(repeating: .joy, count: 8), count: 7)
        let data = try ShareImage(title: "12월 21일", time: time, colors: colors).png()
        let image = try XCTUnwrap(UIImage(data: data))
        XCTAssertGreaterThan(image.size.width, 1000)
        add(XCTAttachment(image: image))
    }
}
