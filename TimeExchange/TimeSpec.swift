import Foundation
import LeeoKit

/// LeeoKit 계약. 의견 · 리뷰 요청 · 사용 기록 · 오류 기록이 여기서 켜진다.
/// 칠한 시간과 금액, 이름표는 개발자에게 보내지 않는다. 기기와 사용자 본인의 iCloud 백업에만 남는다.
enum TimeSpec: LeeoAppSpec {
    static let appName = "내 몫의 시간"
    static let developerEmail = "leeo@kakao.com"

    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.devkoan.TimeForMe"
    )

    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: String(localized: "https://m1zz.github.io/TimeExchange/ko/privacy.html"))!,
        supportURL: URL(string: String(localized: "https://m1zz.github.io/TimeExchange/ko/support.html"))!,
        createsAccounts: false
    )

    static let monetization = LeeoMonetization.free
    static let analytics: any LeeoAnalytics = LeeoUsageAnalytics(spec: TimeSpec.self)
    static let dataPromise = LeeoDataPromise(onDevice: [String(localized: "칠한 시간, 금액과 이름표")],
                                             worksOffline: true)

    static let capabilities = LeeoCapabilities(
        implemented: [.crashReporting, .analytics, .feedbackChannel, .policyLinks, .supportPage, .darkMode, .automatedTests],
        notApplicable: [
            .accountDeletion: "계정이 없다.",
            .pushNotifications: "주 1회 알림은 기기 안에서 예약한다. 서버가 보내는 알림은 없다.",
        ]
    )

    /// 설정 ▸ 앞으로 만들 기능. id 는 바꾸지 않는다.
    static var roadmap: [LeeoRoadmapItem] {[
        .init(id: "trend.weekday", status: .building,
              title: String(localized: "요일마다 나를 위한 시간"),
              detail: String(localized: "어느 요일에 내 시간이 있었는지 흐름에서 봅니다."),
              preview: true),
        .init(id: "widget.week", status: .planned,
              title: String(localized: "홈 화면 위젯"),
              detail: String(localized: "앱을 열지 않고 나를 위한 시간을 홈 화면에서 봅니다.")),
    ]}
}
