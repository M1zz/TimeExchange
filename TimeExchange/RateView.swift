import SwiftUI
import SwiftData

/// 환율. 월급과 자산에서 한 시간의 값을 끌어낸다.
struct RateView: View {
    @AppStorage("monthlyNetPay") private var monthlyNetPay = RateDefaults.monthlyNetPay
    @AppStorage("weeklyWorkHours") private var weeklyWorkHours = RateDefaults.weeklyWorkHours
    @AppStorage("workDaysPerMonth") private var workDaysPerMonth = RateDefaults.workDaysPerMonth
    @AppStorage("dailyCommuteHours") private var dailyCommuteHours = RateDefaults.dailyCommuteHours
    @AppStorage("totalAssets") private var totalAssets = RateDefaults.totalAssets
    @AppStorage("annualReturnPercent") private var annualReturnPercent = RateDefaults.annualReturnPercent

    @Query private var cells: [TimeCell]

    private var profile: RateProfile {
        RateProfile(monthlyNetPay: monthlyNetPay,
                    weeklyWorkHours: weeklyWorkHours,
                    workDaysPerMonth: workDaysPerMonth,
                    dailyCommuteHours: dailyCommuteHours,
                    totalAssets: totalAssets,
                    annualReturnPercent: annualReturnPercent)
    }

    var body: some View {
            Form {
                incomeSection
                derivedRateSection
                soldRateSection
                assetSection
                assetRateSection
                guideSection
            }
            .navigationTitle("환율")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .dismissesKeyboardOnTap()
            .toolbar { KeyboardDoneButton() }
    }

    // MARK: - 월급

    @ViewBuilder
    private var incomeSection: some View {
        Section("월급") {
            LabeledContent("월 실수령액 (세후)") {
                numberField(value: $monthlyNetPay, unit: Fmt.currencyUnit)
            }
            LabeledContent("주당 근무시간") {
                numberField(value: $weeklyWorkHours, unit: String(localized: "시간"))
            }
            LabeledContent("월 근무일수") {
                numberField(value: $workDaysPerMonth, unit: String(localized: "일"))
            }
            LabeledContent("하루 통근 (왕복)") {
                numberField(value: $dailyCommuteHours, unit: String(localized: "시간"))
            }
            Text("세금·4대보험을 뗀 뒤 실제로 통장에 꽂히는 금액을 넣으세요. 세전 연봉으로 넣으면 시급이 30~40% 부풀려집니다. 통근은 급여에 안 잡히지만 회사 때문에 쓰는 시간이므로 판 시간에 포함합니다.")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 도출된 노동 환율

    @ViewBuilder
    private var derivedRateSection: some View {
        Section("내 시급 (노동 환율)") {
            LabeledContent("월 근무시간", value: Fmt.hours(profile.monthlyWorkHours))
            LabeledContent("월 통근시간", value: Fmt.hours(profile.monthlyCommuteHours))
            LabeledContent("월 구속시간", value: Fmt.hours(profile.monthlyCommittedHours))
                .fontWeight(.semibold)

            HStack {
                Text("1시간의 값")
                Spacer()
                Text(Fmt.won(profile.laborRate) + "/h")
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.orange)
            }

            if profile.monthlyCommuteHours > 0 {
                Text("통근을 빼고 계산하면 \(Fmt.won(profile.rateIgnoringCommute))/h로 \(Fmt.percent(profile.commuteInflationPercent)) 부풀려집니다. 환율이 높을수록 모든 출금이 이득처럼 보이므로 낮게 잡는 편이 안전합니다.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - 판 시간 시급

    /// 이번 달 월급 칸. 출근한 시간 중 실제로 노랑으로 칠한 것만 센다.
    private var salaryCellsThisMonth: [TimeCell] {
        let key = Week.monthKey(of: .now)
        return cells.filter { $0.color == .sold && $0.fromSalary && Week.monthKey(of: $0.day) == key }
    }

    private var soldHoursThisMonth: Double {
        salaryCellsThisMonth.reduce(0) { $0 + $1.slot.hours }
    }

    private var monthSpan: (elapsed: Int, total: Int) {
        WeeklyReading.monthSpan(key: Week.monthKey(of: .now), today: .now)
    }

    /// 이번 달에서 지금까지 벌어들인 몫. 아직 지나지 않은 날의 월급까지 나누면 값이 부풀려진다.
    private var paySoFar: Double {
        monthSpan.total > 0 ? monthlyNetPay * Double(monthSpan.elapsed) / Double(monthSpan.total) : 0
    }

    /// 월급을 실제로 판 시간으로만 나눈 값. 관측값이며 출금 판단에는 쓰지 않는다.
    private var soldRate: Double {
        soldHoursThisMonth > 0 ? paySoFar / soldHoursThisMonth : 0
    }

    @ViewBuilder
    private var soldRateSection: some View {
        if !salaryCellsThisMonth.isEmpty {
            Section("판 시간 시급 (이번 달)") {
                LabeledContent("이번 달 월급 칸", value: String(localized: "\(salaryCellsThisMonth.count)칸 · \(Fmt.hours(soldHoursThisMonth))"))
                LabeledContent("지금까지의 급여", value: String(localized: "\(monthSpan.elapsed)/\(monthSpan.total)일 · \(Fmt.won(paySoFar))"))

                HStack {
                    Text("판 시간 시급")
                    Spacer()
                    Text(Fmt.won(soldRate) + "/h")
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(Color.orange)
                }
                LabeledContent("구속 시급", value: Fmt.won(profile.laborRate) + "/h")
                if profile.laborRate > 0 {
                    LabeledContent("간극", value: Fmt.percent((soldRate - profile.laborRate) / profile.laborRate * 100))
                }

                Text("출근한 시간을 전부 노랑으로 칠하지 않으면 이 값은 올라갑니다. 판 시간의 밀도가 높다는 뜻이며, 그 자체로는 좋은 신호입니다.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                Text("다만 출금 판단에는 쓰지 않습니다. 회사는 판 시간이 아니라 매인 시간 전체에 돈을 주기 때문입니다. 이 값으로 판단하면 모든 출금이 이득으로 보입니다.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                Text("이번 달에 아직 칠하지 않은 날이 있으면 이 값은 실제보다 높게 나옵니다.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - 자산

    @ViewBuilder
    private var assetSection: some View {
        Section("자산") {
            LabeledContent("총 자산") {
                numberField(value: $totalAssets, unit: Fmt.currencyUnit)
            }
            LabeledContent("연 기대수익률") {
                numberField(value: $annualReturnPercent, unit: "%")
            }
        }
    }

    @ViewBuilder
    private var assetRateSection: some View {
        Section("자산 환율 (돈이 버는 시급)") {
            HStack {
                Text("1시간에 버는 돈")
                Spacer()
                Text(Fmt.won(profile.assetRate) + "/h")
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.teal)
            }
            Text("자산 × 수익률을 1년 8,760시간으로 나눈 값입니다. 근무시간이 아니라 달력 시간으로 나누는 이유는 자산이 자는 동안에도 일하기 때문입니다. 이 값은 참고 지표일 뿐, 출금 순증 계산에는 노동 환율만 씁니다.")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 안내

    @ViewBuilder
    private var guideSection: some View {
        Section("이 환율이 쓰이는 곳") {
            Text("초록 칸을 돈으로 사서 다른 색으로 바꿀 때, 그 거래의 순증을 이 노동 환율로 계산합니다. 색칠판의 나머지 색에는 이 숫자가 닿지 않습니다.")
                .foregroundStyle(.secondary)
            Text("번 ÷ 산 > 1 : 시간이 실제로 늘어남")
            Text("번 ÷ 산 = 1 : 시간이 이동만 함")
            Text("번 ÷ 산 < 1 : 다른 날에서 빌려옴")
        }
        .font(.body)
    }

    // MARK: - 입력 필드

    private func numberField(value: Binding<Double>, unit: String) -> some View {
        VStack(alignment: .trailing, spacing: 3) {
            HStack(spacing: 4) {
                TextField(unit, value: value, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                Text(unit)
                    .foregroundStyle(.secondary)
            }
            // 월급과 자산은 자릿수가 커서 눈으로는 틀린 걸 못 잡는다.
            if unit == Fmt.currencyUnit, Fmt.isKorean, value.wrappedValue > 0 {
                Text(verbatim: Fmt.korean(value.wrappedValue) + "원")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
