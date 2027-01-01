import LeeoKit
import SwiftUI
import SwiftData

/// 설정. 매주 쓰지 않는 것은 모두 여기 있다.
struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderWeekday") private var weekday = Reminder.defaultWeekday
    @AppStorage("reminderMinutes") private var minutes = Reminder.defaultMinutes
    @State private var confirmExchanges = false
    @State private var confirmEverything = false

    private let calendar = Calendar.current

    var body: some View {
        NavigationStack {
            Form {
                Section("알림") {
                    ReminderToggle()
                    if reminderOn {
                        Picker("요일", selection: $weekday) {
                            ForEach(1...7, id: \.self) { Text(calendar.standaloneWeekdaySymbols[$0 - 1]).tag($0) }
                        }
                        DatePicker("시각", selection: time, displayedComponents: .hourAndMinute)
                    }
                }
                Section {
                    NavigationLink("주간 읽기") { WeeklyReadingView() }
                    NavigationLink("자산") { AssetsView() }
                    NavigationLink("환율") { RateView() }
                    NavigationLink("개념") { ConceptView() }
                } header: {
                    Text("시간의 장부")
                } footer: {
                    Text("시간에 붙은 돈까지 보고 싶을 때 쓰는 곳입니다. 쓰지 않아도 됩니다.")
                        .font(.body)
                }
                Section("기록") {
                    Button("출금 기록만 삭제", role: .destructive) { confirmExchanges = true }
                    Button("모든 기록 삭제", role: .destructive) { confirmEverything = true }
                }
                Section {
                    NavigationLink(LeeoRoadmapText.entry) { LeeoRoadmapView<TimeSpec>() }
                }
                Section {
                    LeeoSupportSection<TimeSpec>()
                }
                #if DEBUG
                Section {
                    Button(String("데모 데이터 채우기")) { SeedData.install(into: context) }
                }
                #endif
            }
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("완료") { dismiss() } }
            }
            .onChange(of: weekday) { reschedule() }
            .onChange(of: minutes) { reschedule() }
            .confirmationDialog("출금 기록을 모두 삭제할까요?", isPresented: $confirmExchanges, titleVisibility: .visible) {
                Button("삭제", role: .destructive) { delete(Exchange.self) }
            }
            .confirmationDialog("칠한 칸, 전표, 회수 기록까지 전부 삭제할까요?", isPresented: $confirmEverything, titleVisibility: .visible) {
                Button("전부 삭제", role: .destructive) {
                    delete(Exchange.self)
                    delete(TimeCell.self)
                    delete(Recovery.self)
                }
            } message: {
                Text("되돌릴 수 없습니다.")
            }
        }
        .tint(Palette.text)
    }

    /// 시각은 자정부터의 분으로 저장한다. 날짜로 저장하면 시간대가 바뀔 때 어긋난다.
    private var time: Binding<Date> {
        Binding {
            calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: {
            let c = calendar.dateComponents([.hour, .minute], from: $0)
            minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }
    }

    private func reschedule() {
        guard reminderOn else { return }
        Task { _ = await Reminder.schedule(weekday: weekday, minutes: minutes) }
    }

    private func delete<T: PersistentModel>(_ type: T.Type) {
        do {
            for item in try context.fetch(FetchDescriptor<T>()) { context.delete(item) }
        } catch {
            print("삭제 실패: \(error)")
        }
    }
}
