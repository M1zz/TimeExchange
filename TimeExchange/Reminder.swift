import SwiftUI
import UserNotifications

/// 일주일에 한 번, 한 주를 물어보는 알림. 재촉하지 않도록 이것 하나만 보낸다.
enum Reminder {
    static let id = "weekly-interview"
    static let defaultWeekday = 1        // 일요일
    static let defaultMinutes = 20 * 60  // 저녁 8시

    static func trigger(weekday: Int, minutes: Int) -> DateComponents {
        DateComponents(hour: minutes / 60, minute: minutes % 60, weekday: weekday)
    }

    /// - Returns: 알림을 보낼 수 있으면 true. 사용자가 막아 두었으면 false.
    static func schedule(weekday: Int, minutes: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "이번 주, 나를 위한 시간은 몇 시간이었나요?")
        content.body = String(localized: "기억나는 것만 답하면 됩니다.")
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: id,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: trigger(weekday: weekday, minutes: minutes), repeats: true))
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}

/// 알림을 누르면 알림이 온 그 주를 묻는다. 월요일에 눌러도 지난 주가 열려야 한다.
final class ReminderTap: NSObject, UNUserNotificationCenterDelegate {
    private let board: BoardState

    init(board: BoardState) { self.board = board }

    @MainActor
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        guard response.notification.request.identifier == Reminder.id else { return }
        board.open(week: Week.monday(of: response.notification.date))
        board.interviewing = true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

/// 알림을 켜는 스위치. 설정과 «한 주 묻기»의 마지막 장이 같이 쓴다.
struct ReminderToggle: View {
    @AppStorage("reminderOn") private var isOn = false
    @AppStorage("reminderWeekday") private var weekday = Reminder.defaultWeekday
    @AppStorage("reminderMinutes") private var minutes = Reminder.defaultMinutes
    @State private var denied = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        Toggle("일주일에 한 번 물어보기", isOn: Binding(get: { isOn }, set: turn))
            .font(.body)
            .tint(Palette.care)
            .alert("알림이 꺼져 있습니다", isPresented: $denied) {
                Button("취소", role: .cancel) {}
                Button("설정 열기") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
            } message: {
                Text("아이폰 설정에서 알림을 허용하면 물어볼 수 있습니다.")
            }
    }

    private func turn(_ on: Bool) {
        isOn = on
        guard on else { Reminder.cancel(); return }
        Task {
            if await !Reminder.schedule(weekday: weekday, minutes: minutes) {
                isOn = false
                denied = true
            }
        }
    }
}
