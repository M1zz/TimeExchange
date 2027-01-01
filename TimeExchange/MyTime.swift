import Foundation

/// 한 주의 시간 중 얼마가 나를 위해 쓰였는가.
///
/// 누린 시간과 심은 시간, 그리고 돌본 시간 중 운동이거나 나를 위해 썼다고 직접 고른 시간이다.
/// 나머지 돌본 시간은 생활이 굴러가게 한 시간, 판 시간은 돈을 받고 내준 시간이다.
/// 칸은 길이가 다르므로(점심 2시간, 밤 7시간) 칸 수가 아니라 시간으로 잰다.
struct MyTime: Identifiable {
    static let hoursPerWeek = 7.0 * 24.0

    let monday: Date
    /// 이 주에서 지나간 날의 시간. 비율의 분모다.
    let pastHours: Double
    let joy: Double
    let seed: Double
    /// 나를 위한 돌봄.
    let selfCare: Double
    /// 그 밖의 돌봄.
    let otherCare: Double
    let sold: Double

    var id: Date { monday }

    init(monday: Date, cells: [TimeCell], today: Date = .now, calendar: Calendar = .current) {
        self.monday = monday
        let through = Week.throughIndex(monday: monday, today: today, calendar: calendar)
        let days = Set(Week.days(from: monday, calendar: calendar).prefix(through + 1))
        pastHours = Double(days.count) * 24
        let past = cells.filter { days.contains(calendar.startOfDay(for: $0.day)) }
        func hours(_ color: TimeColor, mine: Bool) -> Double {
            past.filter { $0.color == color && $0.isMine == mine }.reduce(0) { $0 + $1.slot.hours }
        }
        joy = hours(.joy, mine: true)
        seed = hours(.seed, mine: true)
        selfCare = hours(.care, mine: true)
        otherCare = hours(.care, mine: false)
        sold = hours(.sold, mine: false)
    }

    var mine: Double { joy + seed + selfCare }
    var recorded: Double { mine + otherCare + sold }
    /// 무엇이었는지 모르는 시간.
    var fog: Double { max(0, pastHours - recorded) }

    /// 지나간 시간 전체에 대한 몫. 칠한 시간으로만 나누면 한 칸만 칠한 주가 100%가 된다.
    /// 안개 속에 나를 위한 시간이 더 있을 수 있으므로, 안개가 있으면 이 값은 «적어도»다.
    var share: Double { pastHours > 0 ? mine / pastHours : 0 }

    /// 이번 주까지 최근 몇 주. 처음 기록한 주보다 앞은 빼서 없던 기록이 0시간으로 읽히지 않게 한다.
    static func recentWeeks(_ count: Int = 8,
                            cells: [TimeCell],
                            today: Date = .now,
                            calendar: Calendar = .current) -> [MyTime] {
        let thisMonday = Week.monday(of: today, calendar: calendar)
        let weeks = (0..<count).reversed()
            .compactMap { calendar.date(byAdding: .day, value: -7 * $0, to: thisMonday) }
            .map { MyTime(monday: $0, cells: cells, today: today, calendar: calendar) }
        return Array(weeks.drop { $0.recorded == 0 })
    }

    /// 월요일부터 요일마다 나를 위한 시간을 더한다. 다 지나간 주만 센다.
    /// 이번 주를 넣으면 이미 지나간 요일만 한 번 더 세어져 많아 보인다.
    static func byWeekday(_ count: Int = 8,
                          cells: [TimeCell],
                          today: Date = .now,
                          calendar: Calendar = .current) -> [Double] {
        let thisMonday = Week.monday(of: today, calendar: calendar)
        let first = calendar.date(byAdding: .day, value: -7 * count, to: thisMonday) ?? thisMonday
        var hours = Array(repeating: 0.0, count: 7)
        for cell in cells where cell.isMine {
            let day = calendar.startOfDay(for: cell.day)
            guard day >= first, day < thisMonday else { continue }
            hours[(calendar.component(.weekday, from: day) + 5) % 7] += cell.slot.hours   // 월 = 0 … 일 = 6
        }
        return hours
    }

    /// 처음 기록한 주와 가장 최근에 기록한 주. 다 지나간 주만 견준다.
    /// 이틀 지난 이번 주를 첫 주와 나란히 놓으면 늘 줄어든 것처럼 보인다.
    static func firstAndLatest(cells: [TimeCell],
                               today: Date = .now,
                               calendar: Calendar = .current) -> (first: MyTime, latest: MyTime)? {
        let thisMonday = Week.monday(of: today, calendar: calendar)
        let mondays = Set(cells.map { Week.monday(of: $0.day, calendar: calendar) }).filter { $0 < thisMonday }
        guard let first = mondays.min(), let latest = mondays.max(), first < latest else { return nil }
        func week(_ monday: Date) -> MyTime {
            MyTime(monday: monday, cells: cells, today: today, calendar: calendar)
        }
        return (week(first), week(latest))
    }
}
