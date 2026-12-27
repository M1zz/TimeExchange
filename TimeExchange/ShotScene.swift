#if DEBUG
import SwiftData
import SwiftUI

/// 스토어 스크린샷용 장면. `-shot result` 처럼 실행 인자로 부른다.
/// 메모리에만 있는 장부를 쓰므로 진짜 기록은 건드리지 않는다.
struct ShotScene: View {
    static let name = UserDefaults.standard.string(forKey: "shot")

    @State private var board = BoardState()
    private let container: ModelContainer
    private let monday: Date

    init() {
        container = try! ModelContainer(for: TimeCell.self, Recovery.self, Exchange.self,
                                        configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let calendar = Calendar.current
        let thisMonday = Week.monday(of: .now)
        monday = calendar.date(byAdding: .day, value: -7, to: thisMonday)!
        for week in 1...6 {
            let start = calendar.date(byAdding: .day, value: -7 * week, to: thisMonday)!
            Self.paint(start, more: 6 - week, into: container.mainContext, calendar: calendar)
        }
    }

    var body: some View {
        Group {
            switch Self.name {
            case "ask":    WeekInterviewView(monday: monday, throughIndex: 6, step: 1)
            case "result": WeekInterviewView(monday: monday, throughIndex: 6, step: 5)
            default:       ContentView()
            }
        }
        .environment(board)
        .modelContainer(container)
        .onAppear {
            board.monday = monday
            if Self.name == "trend" { board.tab = .trend }
        }
    }

    /// 요일마다 여덟 칸. s 팔았다, p 심었다, j 누렸다, c 돌봤다, m 나를 위한 돌봄, . 안개
    private static let base = ["ccscssjc", "ccscsscc", "ccscss.c", "ccscsscc", "ccscssjc", "c.c.cc.c", "cc.cc..c"]
    /// 주가 지날수록 하나씩 나를 위한 칸으로 바뀐다. (요일, 시간대, 색)
    private static let changes: [[(Int, Int, Character)]] = [
        [], [(5, 4, "j")], [(1, 6, "p"), (6, 2, "j")], [(3, 0, "m")], [(5, 6, "j"), (3, 6, "p")], [(6, 4, "p"), (2, 6, "m")]
    ]

    private static func paint(_ monday: Date, more: Int, into context: ModelContext, calendar: Calendar) {
        var rows = base.map(Array.init)
        for step in changes.prefix(more + 1) { for (d, s, c) in step { rows[d][s] = c } }
        for (d, row) in rows.enumerated() {
            let day = calendar.date(byAdding: .day, value: d, to: monday)!
            for (s, mark) in row.enumerated() {
                guard let color: TimeColor = ["s": .sold, "p": .seed, "j": .joy, "c": .care, "m": .care][mark] else { continue }
                context.insert(TimeCell(day: day, slot: Slot(rawValue: s)!, color: color, selfCare: mark == "m" ? .chosen : nil))
            }
        }
    }
}
#endif
