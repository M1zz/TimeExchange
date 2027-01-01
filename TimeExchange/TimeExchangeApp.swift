import LeeoKit
import SwiftUI
import SwiftData
import UserNotifications

@main
struct TimeExchangeApp: App {
    @State private var board: BoardState
    /// 알림 센터는 대리자를 약하게 잡으므로 앱이 들고 있어야 한다.
    private let reminderTap: ReminderTap
    private let container: ModelContainer

    init() {
        // 맨 먼저. 예약된 복원이 기록을 열기 전에 끝나야 한다.
        LeeoKit.bootstrap(TimeSpec.self)
        do {
            container = try TimeStore.open()
        } catch {
            fatalError("기록을 열 수 없습니다: \(error)")
        }
        let board = BoardState()
        _board = State(initialValue: board)
        reminderTap = ReminderTap(board: board)
        UNUserNotificationCenter.current().delegate = reminderTap
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ShotScene.name != nil { ShotScene() } else { ContentView().environment(board) }
            #else
            ContentView().environment(board)
            #endif
        }
        .modelContainer(container)
    }
}
