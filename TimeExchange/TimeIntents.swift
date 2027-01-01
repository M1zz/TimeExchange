import AppIntents
import SwiftData

/// "지난주에 나를 위한 시간이 얼마나 됐지?"에 앱을 열지 않고 답한다.
struct MyHoursIntent: AppIntent {
    static let title: LocalizedStringResource = "나를 위한 시간 보기"
    static let description = IntentDescription("고른 주에 나를 위해 쓴 시간을 알려 줍니다.")

    @Parameter(title: "주", default: .last)
    var week: WeekChoice

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$week) 나를 위한 시간 보기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let container = try TimeStore.open()
        let cells = try container.mainContext.fetch(FetchDescriptor<TimeCell>())
        let time = week.myTime(cells: cells)
        guard time.recorded > 0 else {
            return .result(value: 0, dialog: "아직 칠한 시간이 없습니다.")
        }
        let hours = time.mine.formatted(.number.precision(.fractionLength(0...1)))
        return .result(value: time.mine, dialog: "나를 위한 시간은 \(hours)시간입니다.")
    }
}

enum WeekChoice: String, AppEnum {
    case last, this

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "주"
    static let caseDisplayRepresentations: [WeekChoice: DisplayRepresentation] = [
        .last: "지난주",
        .this: "이번 주",
    ]

    func myTime(cells: [TimeCell], today: Date = .now, calendar: Calendar = .current) -> MyTime {
        let thisMonday = Week.monday(of: today, calendar: calendar)
        let monday = self == .this ? thisMonday : calendar.date(byAdding: .day, value: -7, to: thisMonday) ?? thisMonday
        return MyTime(monday: monday, cells: cells, today: today, calendar: calendar)
    }
}

struct TimeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: MyHoursIntent(),
            phrases: [
                "\(.applicationName)에서 나를 위한 시간 알려줘",
                "\(.applicationName)에서 \(\.$week) 나를 위한 시간 알려줘",
            ],
            shortTitle: "나를 위한 시간",
            systemImageName: "square.grid.3x3.fill"
        )
    }
}
