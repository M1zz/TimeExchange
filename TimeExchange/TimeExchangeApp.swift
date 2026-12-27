import SwiftUI
import SwiftData
import UserNotifications

@main
struct TimeExchangeApp: App {
    @State private var board: BoardState
    /// 알림 센터는 대리자를 약하게 잡으므로 앱이 들고 있어야 한다.
    private let reminderTap: ReminderTap

    init() {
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
        .modelContainer(for: [TimeCell.self, Recovery.self, Exchange.self])
    }
}
