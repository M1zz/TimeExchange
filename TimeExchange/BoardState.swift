import Foundation
import Observation

/// 화면들이 같은 주를 보도록 잡아 두는 상태.
/// 한 화면에서 주를 넘기면 다른 화면도 같이 넘어가야 두 화면이 한 장부로 읽힌다.
@Observable
final class BoardState {
    enum Tab: Hashable { case week, trend }

    var tab: Tab = .week
    var monday: Date = Week.monday(of: .now)
    /// «한 주 묻기»가 열려 있는가. 알림을 눌러서도 열린다.
    var interviewing = false

    func open(week monday: Date) {
        self.monday = monday
        tab = .week
    }

    func weekTitle(calendar: Calendar = .current) -> String {
        let end = calendar.date(byAdding: .day, value: 6, to: monday) ?? monday
        let range = "\(Fmt.day(monday)) – \(Fmt.day(end))"
        guard calendar.isDate(monday, inSameDayAs: Week.monday(of: .now, calendar: calendar)) else { return range }
        return String(localized: "\(range) · 이번 주")
    }
}
