import SwiftUI

/// 어느 요일에 나를 위한 시간이 있었나. 나를 위한 시간이 하나도 없으면 그리지 않는다.
struct WeekdayPanel: View {
    /// 월요일부터 일곱 개.
    let hours: [Double]
    /// 글자가 커져도 모든 막대가 같은 자리에서 시작하도록 양옆 칸의 너비를 고정한다.
    @ScaledMetric(relativeTo: .body) private var sideWidth: CGFloat = 66

    var body: some View {
        let most = hours.max() ?? 0
        if most > 0 {
            Panel(title: "요일마다 나를 위한 시간") {
                ForEach(Array(hours.enumerated()), id: \.offset) { day, value in
                    HStack(spacing: 10) {
                        Text(Week.dayLabels[day])
                            .frame(width: sideWidth, alignment: .leading)
                        GeometryReader { geo in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Palette.joy)
                                .frame(width: geo.size.width * value / most)
                        }
                        .frame(height: 14)
                        .accessibilityHidden(true)
                        Text(Fmt.wholeHours(value))
                            .frame(width: sideWidth, alignment: .trailing)
                    }
                    .foregroundStyle(Palette.text)
                    .frame(minHeight: 32)
                    .accessibilityElement(children: .combine)
                }
                Text("다 지나간 최근 여덟 주를 더했습니다.")
                    .foregroundStyle(Palette.mute)
            }
            .font(.body)
            .monospacedDigit()
        }
    }
}
