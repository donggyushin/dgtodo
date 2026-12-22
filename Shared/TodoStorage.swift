import Foundation
import SwiftData

/// 어디에 저장하고 iCloud 와 동기화할지.
struct TodoStorage: Sendable {
    /// SwiftData 저장 파일. nil 이면 메모리에만 둔다.
    var storeURL: URL?
    /// 처음 한 번 옮겨 올 예전 todos.json. 읽기만 한다.
    var legacyJSONURL: URL?
    /// nil 이면 iCloud 를 쓰지 않는다.
    var cloudKitContainer: String?

    /// 두 앱의 entitlements 파일에 적힌 container 와 같아야 한다.
    static let cloudKitContainerID = "iCloud.com.donggyushin.dgtodo"

    static let inMemory = TodoStorage()

    /// 환경 변수 `DGTODO_DATA` 가 있으면 그 경로에 iCloud 없이 저장하고, 없으면 iCloud 와 동기화한다.
    static func current(environment: [String: String] = ProcessInfo.processInfo.environment) -> TodoStorage {
        if let path = environment["DGTODO_DATA"], !path.isEmpty {
            return local(at: URL(fileURLWithPath: path))
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return TodoStorage(
            // 샌드박스가 없는 macOS 에서 SwiftData 기본 위치(default.store)는 다른 앱과 겹치므로 앱 폴더를 정한다.
            storeURL: base.appendingPathComponent("com.donggyushin.dgtodo/todos.store"),
            legacyJSONURL: base.appendingPathComponent("dgtodo/todos.json"),
            cloudKitContainer: cloudKitContainerID
        )
    }

    /// iCloud 없이 `file` 옆에 저장한다. `…/todos.json` 을 주면 `…/todos.store` 에 저장하고 그 JSON 을 옮겨 온다.
    static func local(at file: URL) -> TodoStorage {
        let base = file.deletingPathExtension()
        return TodoStorage(
            storeURL: base.appendingPathExtension("store"),
            legacyJSONURL: base.appendingPathExtension("json"),
            cloudKitContainer: nil
        )
    }

    /// JSON 을 옮겼다는 표시. 저장 파일 옆에 두어, 옮긴 뒤 지운 항목이 다음 실행 때 되살아나지 않게 한다.
    var importMarkerURL: URL? {
        storeURL?.deletingPathExtension().appendingPathExtension("json-imported")
    }

    func makeContainer() throws -> ModelContainer {
        let schema = Schema([TodoRecord.self])
        guard let storeURL else {
            let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: memory)
        }
        try FileManager.default.createDirectory(
            at: storeURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let configuration = ModelConfiguration(
            schema: schema, url: storeURL,
            cloudKitDatabase: cloudKitContainer.map { .private($0) } ?? .none)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
