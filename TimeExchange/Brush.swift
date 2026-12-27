import Foundation
import SwiftData

/// 칸 하나를 칠하는 붓. 색칠판과 «한 주 묻기»가 같은 것을 쓴다.
enum Brush {
    /// 색을 칠하거나, 색이 nil이면 안개로 되돌린다.
    /// - Returns: 전표가 붙어 있어 손대지 않았으면 false. 전표는 묻지 않고 지우지 않는다.
    static func paint(_ color: TimeColor?, day: Date, slot: Slot, existing: TimeCell?, in context: ModelContext) -> Bool {
        guard let existing else {
            if let color { context.insert(TimeCell(day: day, slot: slot, color: color)) }
            return true
        }
        if existing.color == color { return true }
        if existing.hasLedger { return false }
        if let color { existing.repaint(to: color) } else { context.delete(existing) }
        return true
    }
}
