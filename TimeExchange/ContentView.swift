import LeeoKit
import SwiftUI
import SwiftData

struct ContentView: View {
    @AppStorage("hasStarted") private var hasStarted = false
    @Environment(\.modelContext) private var context
    @Environment(BoardState.self) private var board

    var body: some View {
        Group {
            if hasStarted {
                tabs
                    .leeoCelebrations(appName: TimeSpec.displayName)
                    .leeoSatisfactionCheck(TimeSpec.self)
                    .leeoFeedbackReplyNotice(TimeSpec.self)
            } else {
                WelcomeView { hasStarted = true }
            }
        }
        .onAppear {
            // 이미 기록이 있는 사람에게는 처음 화면을 보이지 않는다.
            let count = (try? context.fetchCount(FetchDescriptor<TimeCell>())) ?? 0
            if count > 0 { hasStarted = true }
        }
    }

    private var tabs: some View {
        TabView(selection: Bindable(board).tab) {
            LoomView()
                .tabItem { Label("이번 주", systemImage: "square.grid.3x3.fill") }
                .tag(BoardState.Tab.week)
            TrendView()
                .tabItem { Label("흐름", systemImage: "chart.bar.xaxis") }
                .tag(BoardState.Tab.trend)
        }
    }
}
