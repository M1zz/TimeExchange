import SwiftUI

/// 처음 연 사람이 보는 단 한 장. 색도 전표도 설명하지 않고 질문 하나로 시작한다.
struct WelcomeView: View {
    let onFinish: () -> Void

    @Environment(BoardState.self) private var board
    @State private var interviewing = false
    @State private var finished = false

    private let calendar = Calendar.current

    /// 다 지나간 주 중 가장 최근 주. 끝나지 않은 주로 재면 출발점이 요일마다 달라진다.
    private var lastWeek: Date { week(before: Week.monday(of: .now, calendar: calendar)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("올해는 나를 위해.")
                        .foregroundStyle(Palette.joy)
                    Text("지금은 일주일에\n몇 시간인가요?")
                        .foregroundStyle(Palette.text)
                }
                .font(.largeTitle.weight(.bold))

                Text("네 가지만 묻습니다. 기억나는 것만 답하면 됩니다.")
                    .font(.title3)
                    .foregroundStyle(Palette.mute)

                weekPicker
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(24)
            .padding(.top, 48)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) { startButton }
        .background(Palette.bg.ignoresSafeArea())
        .onAppear { board.monday = lastWeek }
        .sheet(isPresented: $interviewing) {
            // 시트가 내려간 뒤에 화면을 바꿔야 닫히는 동작이 끊기지 않는다.
            if finished { onFinish() }
        } content: {
            WeekInterviewView(monday: board.monday,
                              throughIndex: Week.throughIndex(monday: board.monday, calendar: calendar),
                              onFinish: { finished = true })
        }
    }

    /// 명절이나 휴가가 낀 주를 출발점으로 삼으면 그 뒤의 모든 주가 줄어든 것처럼 보인다.
    private var weekPicker: some View {
        Panel {
            Text("평소 같았던 한 주를 골라 주세요.")
                .font(.body)
                .foregroundStyle(Palette.mute)
            HStack {
                Button { board.monday = week(before: board.monday) } label: {
                    Image(systemName: "chevron.left").frame(width: 44, height: 44)
                }
                .accessibilityLabel("이전 주")
                Text(board.weekTitle(calendar: calendar))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                Button { board.monday = week(after: board.monday) } label: {
                    Image(systemName: "chevron.right").frame(width: 44, height: 44)
                }
                .disabled(board.monday >= lastWeek)
                .accessibilityLabel("다음 주")
            }
            .foregroundStyle(Palette.text)
        }
    }

    private var startButton: some View {
        Button { interviewing = true } label: {
            Text("시작하기")
                .font(.body.weight(.semibold))
                .frame(maxWidth: 560)
                .padding(.vertical, 16)
                .background(Palette.text, in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(Palette.bg)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Palette.bg)
    }

    private func week(before monday: Date) -> Date {
        calendar.date(byAdding: .day, value: -7, to: monday) ?? monday
    }

    private func week(after monday: Date) -> Date {
        calendar.date(byAdding: .day, value: 7, to: monday) ?? monday
    }
}
