import LeeoKit
import SwiftUI
import SwiftData

/// 흐름. 첫 주와 요즘을 나란히 두고, 주마다 얼마였는지 보여 준다.
struct TrendView: View {
    @Environment(BoardState.self) private var board
    @Query(sort: \TimeCell.day) private var cells: [TimeCell]
    /// 미리 써 보기. 정식으로 낼 때 이 줄과 아래 조건을 걷어 낸다.
    @AppStorage(LeeoPreview.key("trend.weekday")) private var showsWeekdays = false

    var body: some View {
        let weeks = MyTime.recentWeeks(cells: cells)
        let pair = MyTime.firstAndLatest(cells: cells)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let pair {
                        comparison(pair.first, pair.latest)
                    } else {
                        Panel {
                            Text("아직 견줄 주가 없습니다.")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Palette.text)
                            Text("다 지나간 주가 두 번 쌓이면 첫 주와 나란히 놓입니다.")
                                .font(.body)
                                .foregroundStyle(Palette.mute)
                        }
                    }
                    if !weeks.isEmpty {
                        MyTimeTrend(weeks: weeks, monday: board.monday) { board.open(week: $0) }
                    }
                    if showsWeekdays {
                        WeekdayPanel(hours: MyTime.byWeekday(cells: cells))
                    }
                }
                .padding(16)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationTitle("흐름")
            .navigationBarTitleDisplayMode(.inline)
        }
        .tint(Palette.text)
    }

    /// 늘었는지 줄었는지는 말하지 않는다. 두 숫자가 나란히 있으면 본인이 안다.
    private func comparison(_ first: MyTime, _ latest: MyTime) -> some View {
        Panel(title: "나를 위한 시간") {
            HStack(alignment: .top, spacing: 16) {
                column("첫 주", first)
                column("가장 최근 주", latest)
            }
        }
    }

    private func column(_ label: LocalizedStringKey, _ week: MyTime) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).foregroundStyle(Palette.mute)
            Text(Fmt.wholeHours(week.mine))
                .font(.largeTitle.weight(.bold))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .foregroundStyle(Palette.text)
            Text(Fmt.day(week.monday)).foregroundStyle(Palette.mute)
        }
        .font(.body)
        .monospacedDigit()
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
