import Foundation

/// 한 주의 시간 중 얼마가 나를 위해 쓰였는가.
///
/// 새로 묻지 않고 이미 칠한 색에서 읽는다. 누린 시간과 심은 시간은 나를 위한 시간이고,
/// 돌본 시간은 생활이 굴러가게 한 시간, 판 시간은 돈을 받고 내준 시간이다.
/// 칸은 길이가 다르므로(점심 2시간, 밤 7시간) 칸 수가 아니라 시간으로 잰다.
struct MyTime: Identifiable {
    /// 나를 위한 시간으로 세는 색. 정의는 여기 한 곳에만 있다.
    static let colors: [TimeColor] = [.joy, .seed]
    /// 막대에 놓는 순서. 나를 위한 색을 앞에 모아 길이로 바로 읽히게 한다.
    static let barOrder: [TimeColor] = colors + [.care, .sold]

    static let hoursPerWeek = 7.0 * 24.0

    let monday: Date
    /// 이 주에서 지나간 날의 시간. 비율의 분모다.
    let pastHours: Double
    private let hoursByColor: [TimeColor: Double]

    var id: Date { monday }

    init(monday: Date, cells: [TimeCell], today: Date = .now, calendar: Calendar = .current) {
        self.monday = monday
        let through = Week.throughIndex(monday: monday, today: today, calendar: calendar)
        let days = Set(Week.days(from: monday, calendar: calendar).prefix(through + 1))
        pastHours = Double(days.count) * 24
        hoursByColor = cells
            .filter { days.contains(calendar.startOfDay(for: $0.day)) }
            .reduce(into: [:]) { $0[$1.color, default: 0] += $1.slot.hours }
    }

    func hours(_ color: TimeColor) -> Double { hoursByColor[color] ?? 0 }

    var mine: Double { Self.colors.reduce(0) { $0 + hours($1) } }
    var recorded: Double { hoursByColor.values.reduce(0, +) }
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
}
