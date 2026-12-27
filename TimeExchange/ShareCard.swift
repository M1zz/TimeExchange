import SwiftUI
import UniformTypeIdentifiers

/// 회고에 붙여 넣을 그림 한 장. 색과 시간만 담고, 금액과 태그는 담지 않는다.
struct ShareCard: View {
    let title: String
    let time: MyTime
    /// 요일 × 시간대. 비어 있으면 안개다.
    let colors: [[TimeColor?]]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Palette.mute)
                Text("나를 위한 시간")
                    .font(.system(size: 22, weight: .semibold))
                Text(Fmt.wholeHours(time.mine))
                    .font(.system(size: 64, weight: .bold))
            }
            HStack(spacing: 6) {
                ForEach(Array(colors.enumerated()), id: \.offset) { index, day in
                    VStack(spacing: 6) {
                        Text(Week.dayLabels[index])
                            .font(.system(size: 17))
                            .foregroundStyle(Palette.mute)
                        ForEach(Array(day.enumerated()), id: \.offset) { _, color in
                            RoundedRectangle(cornerRadius: 6)
                                .fill(color?.tint ?? Palette.fog)
                                .frame(height: 30)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .foregroundStyle(Palette.text)
        .padding(32)
        .frame(width: 400)
        .background(Palette.bg)
        .environment(\.colorScheme, .light)
    }
}

/// 그림은 실제로 보낼 때 그린다. 화면을 그릴 때마다 만들면 칠하는 손이 느려진다.
struct ShareImage: Transferable {
    let title: String
    let time: MyTime
    let colors: [[TimeColor?]]

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { try await $0.png() }
    }

    @MainActor
    func png() throws -> Data {
        let renderer = ImageRenderer(content: ShareCard(title: title, time: time, colors: colors))
        renderer.scale = 3
        guard let data = renderer.uiImage?.pngData() else { throw CocoaError(.fileWriteUnknown) }
        return data
    }
}

/// 그 주를 그림으로 내보내는 버튼.
struct ShareWeekButton: View {
    let title: String
    let time: MyTime
    let cells: [TimeCell]

    var body: some View {
        ShareLink(item: ShareImage(title: title, time: time, colors: colors),
                  preview: SharePreview(Text("나를 위한 시간"))) {
            Label("그림으로 공유", systemImage: "square.and.arrow.up")
        }
    }

    private var colors: [[TimeColor?]] {
        let calendar = Calendar.current
        return Week.days(from: time.monday, calendar: calendar).map { day in
            let today = cells.filter { calendar.isDate($0.day, inSameDayAs: day) }
            return Slot.allCases.map { slot in today.first { $0.slot == slot }?.color }
        }
    }
}
