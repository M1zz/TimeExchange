import SwiftUI

/// «나를 위한 시간» 한 장. «이번 주»와 «한 주 묻기»가 같은 것을 쓴다.
/// 칠한 칸이 없으면 아무것도 그리지 않는다.
struct MyTimePanel: View {
    let time: MyTime

    var body: some View {
        if time.recorded > 0 {
            Panel(title: "나를 위한 시간") { measured }
        }
    }

    private var measured: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Fmt.wholeHours(time.mine))
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Palette.text)
                Text(time.fog > 0
                     ? String(localized: "지나간 \(Fmt.wholeHours(time.pastHours)) 중 적어도 \(Fmt.percent(time.share * 100))")
                     : String(localized: "지나간 \(Fmt.wholeHours(time.pastHours)) 중 \(Fmt.percent(time.share * 100))"))
                    .font(.body)
                    .foregroundStyle(Palette.mute)
            }
            .accessibilityElement(children: .combine)

            MyTimeBar(time: time, total: time.pastHours)
                .frame(height: 16)

            VStack(spacing: 6) {
                row(Palette.joy, "누렸다", time.joy)
                row(Palette.seed, "심었다", time.seed)
                row(Palette.care, "나를 위한 돌봄", time.selfCare)
                if time.mine < time.pastHours {
                    Text("그 밖의 시간")
                        .font(.body)
                        .foregroundStyle(Palette.mute)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 8)
                }
                row(Palette.sold, "팔았다", time.sold)
                row(Palette.care, "그 밖의 돌봄", time.otherCare)
                row(Palette.fog, "안개", time.fog)
            }
        }
        .monospacedDigit()
    }

    /// 0시간인 줄은 그리지 않는다.
    @ViewBuilder
    private func row(_ tint: Color, _ label: LocalizedStringKey, _ hours: Double) -> some View {
        if hours > 0 {
            HStack(spacing: 8) {
                ColorDot(color: tint)
                Text(label).foregroundStyle(Palette.text)
                Spacer()
                Text(Fmt.wholeHours(hours)).foregroundStyle(Palette.mute)
            }
            .font(.body)
            .accessibilityElement(children: .combine)
        }
    }
}

/// 최근 몇 주의 흐름. 한 줄이 한 주이고, 누르면 그 주로 간다.
struct MyTimeTrend: View {
    let weeks: [MyTime]
    /// 지금 보고 있는 주.
    let monday: Date
    let onSelect: (Date) -> Void
    /// 글자가 커져도 모든 막대가 같은 자리에서 시작하도록 양옆 칸의 너비를 고정한다.
    @ScaledMetric(relativeTo: .body) private var sideWidth: CGFloat = 66

    var body: some View {
        Panel(title: "주마다 나를 위한 시간") {
            VStack(spacing: 4) {
                ForEach(weeks) { week in
                    Button { onSelect(week.monday) } label: { row(week) }
                        .buttonStyle(.plain)
                }
            }
            Text("안개가 많은 주는 실제보다 적게 보입니다.")
                .font(.body)
                .foregroundStyle(Palette.mute)
        }
    }

    private func row(_ week: MyTime) -> some View {
        let selected = week.monday == monday
        return HStack(spacing: 10) {
            Text(week.monday, format: .dateTime.month(.defaultDigits).day())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: sideWidth, alignment: .leading)
            // 모든 주를 168시간에 맞춰 그려야 길이를 서로 견줄 수 있다.
            MyTimeBar(time: week, total: MyTime.hoursPerWeek)
                .frame(height: 14)
            Text(week.recorded > 0 ? Fmt.wholeHours(week.mine) : "—")
                .frame(width: sideWidth, alignment: .trailing)
        }
        .font(.body.weight(selected ? .semibold : .regular))
        .monospacedDigit()
        .foregroundStyle(selected ? Palette.text : Palette.mute)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// 시간을 색별 길이로 이어 붙인 막대. 숫자는 늘 옆에 글자로 있으므로 막대는 읽어 주지 않는다.
private struct MyTimeBar: View {
    let time: MyTime
    /// 막대 전체 너비가 뜻하는 시간.
    let total: Double

    /// 나를 위한 시간을 앞에 모은다. 두 초록은 사이에 노랑을 두어 서로 붙지 않게 한다.
    private var segments: [(tint: Color, hours: Double)] {
        [(Palette.joy, time.joy), (Palette.seed, time.seed), (Palette.care, time.selfCare),
         (Palette.sold, time.sold), (Palette.care, time.otherCare), (Palette.fog, time.fog)]
            .filter { $0.1 > 0 }
    }

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                    Rectangle()
                        .fill(segment.tint)
                        .padding(.trailing, 2)
                        // 두 시간짜리도 색이 보이도록 최소 너비를 둔다.
                        .frame(width: max(6, geo.size.width * segment.hours / max(total, 1)))
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .accessibilityHidden(true)
    }
}
