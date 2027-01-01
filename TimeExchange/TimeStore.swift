import SwiftData

/// 기록 저장소. 앱과 단축어가 같은 것을 연다.
enum TimeStore {
    /// 의견을 보내려고 iCloud 권한을 가졌으므로, 기록이 iCloud 로 동기화되지 않게 꺼 둔다.
    static func open(inMemory: Bool = false) throws -> ModelContainer {
        try ModelContainer(for: TimeCell.self, Recovery.self, Exchange.self,
                           configurations: configuration(inMemory: inMemory))
    }

    static func configuration(inMemory: Bool = false) -> ModelConfiguration {
        ModelConfiguration(isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
    }
}
