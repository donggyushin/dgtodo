import Combine
import CoreData
import Foundation
import Observation
import SwiftData

/// 할 일 목록. SwiftData 에 저장하고 iCloud 로 동기화한다. 날짜가 바뀌어도 항목을 지우지 않는다(미완료는 자연히 이월).
///
/// CloudKit 이 언제든 뒤에서 저장소를 바꾸므로, 읽고 쓸 때마다 새 `ModelContext` 를 열어 최신 값에서 시작한다.
@MainActor
@Observable
final class TodoStore {
    private(set) var items: [TodoItem] = []
    /// 변경 내용이 저장되지 않는 상태. 저장소를 열지 못했거나 마지막 저장이 실패했다.
    private(set) var saveBlocked = false
    /// iCloud 와 동기화되지 않는 이유. 문제가 없거나 iCloud 를 쓰지 않으면 nil 이다.
    /// 저장이 막혔을 때는 "이 기기에는 저장됩니다" 가 거짓이 되므로 그 경고만 보인다.
    var syncProblem: SyncStatus? {
        saveBlocked || syncStatus == .ok || syncStatus == .off ? nil : syncStatus
    }
    var syncStatus: SyncStatus { syncMonitor?.status ?? .off }

    @ObservationIgnored private let syncMonitor: SyncMonitor?
    @ObservationIgnored private let container: ModelContainer?
    /// 저장소를 열지 못해 메모리에만 두고 있다. 이 실행 동안은 저장이 되살아나지 않는다.
    @ObservationIgnored private let isFallback: Bool
    @ObservationIgnored private var remoteChanges: AnyCancellable?

    init(storage: TodoStorage = .current()) {
        let monitor = storage.cloudKitContainer.map(SyncMonitor.init(containerID:))
        do {
            container = try storage.makeContainer()
            syncMonitor = monitor
            isFallback = false
        } catch {
            NSLog("dgtodo: 저장소를 열지 못해 저장을 멈춥니다 \(error)")
            container = try? TodoStorage.inMemory.makeContainer()
            syncMonitor = nil
            isFallback = true
            saveBlocked = true
        }
        if !isFallback { importLegacyJSON(from: storage) }
        reload()

        // CloudKit 이 받은 변경과 다른 프로세스의 저장이 모두 이 알림으로 온다. 한꺼번에 많이 오므로 묶어서 읽는다.
        // 알림은 Core Data 의 큐에서 온다. main 큐로 옮기기 전에는 (MainActor 에 묶이는) 클로저를 끼우지 않는다.
        remoteChanges = NotificationCenter.default
            .publisher(for: .NSPersistentStoreRemoteChange)
            .throttle(for: .milliseconds(200), scheduler: DispatchQueue.main, latest: true)
            .sink { [weak self] _ in self?.reload() }
    }

    var doneCount: Int { items.filter(\.done).count }

    func add(_ title: String) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        write { context, records in
            let order = (records.last?.order ?? -1) + 1
            context.insert(TodoRecord(TodoItem(title: t), order: order, updatedAt: Date()))
        }
    }

    func toggle(_ id: UUID) {
        update(id) { record in
            record.done.toggle()
            record.doneAt = record.done ? Date() : nil
        }
    }

    func rename(_ id: UUID, to title: String) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, let item = items.first(where: { $0.id == id }), item.title != t else { return }
        update(id) { $0.title = t }
    }

    func delete(_ id: UUID) {
        write { context, records in
            records.filter { $0.uuid == id }.forEach(context.delete)
        }
    }

    func move(from source: IndexSet, to destination: Int) {
        // 끄는 동안 다른 기기의 변경으로 목록이 짧아졌을 수 있다.
        guard let last = source.last, last < items.count, (0...items.count).contains(destination) else { return }
        // 위치는 화면에 보이는 목록 기준이다. 그 사이 저장소가 바뀌었을 수 있으므로 id 로 바꿔서 적용한다.
        let moving = source.map { items[$0].id }
        var ids = items.map(\.id)
        for i in source.reversed() { ids.remove(at: i) }
        let start = destination - source.count(in: 0..<destination)
        ids.insert(contentsOf: moving, at: start)
        guard ids != items.map(\.id) else { return }

        write { _, records in
            let byID = Dictionary(uniqueKeysWithValues: records.map { ($0.uuid, $0) })
            let before = ids[..<start].last { byID[$0] != nil }.flatMap { byID[$0]?.order }
            let after = ids[(start + moving.count)...].first { byID[$0] != nil }.flatMap { byID[$0]?.order }
            let moved = moving.compactMap { byID[$0] }
            let now = Date()

            // 앞뒤 값 사이에 넣어 옮긴 항목만 고친다. 다른 기기가 동시에 고친 항목과 덜 부딪힌다.
            let step: Double
            let first: Double
            switch (before, after) {
            case let (before?, after?):
                step = (after - before) / Double(moved.count + 1)
                first = before + step
            case let (before?, nil): (first, step) = (before + 1, 1)
            case let (nil, after?): (first, step) = (after - Double(moved.count), 1)
            case (nil, nil): (first, step) = (0, 1)
            }
            if step > 1e-6 {
                for (i, record) in moved.enumerated() {
                    record.order = first + Double(i) * step
                    record.updatedAt = now
                }
            } else {
                // 사이가 너무 좁으면 전체에 번호를 새로 매긴다. 화면에 아직 없던 항목은 맨 뒤로 간다.
                let known = Set(ids)
                let ordered = ids.compactMap { byID[$0] } + records.filter { !known.contains($0.uuid) }
                for (i, record) in ordered.enumerated() where record.order != Double(i) {
                    record.order = Double(i)
                    record.updatedAt = now
                }
            }
        }
    }

    func clearDone() {
        // 화면에 완료로 보이는 것만 지운다. 다른 기기에서 막 완료된 항목은 사용자가 아직 보지 못했다.
        let ids = Set(items.filter(\.done).map(\.id))
        write { context, records in
            records.filter { $0.done && ids.contains($0.uuid) }.forEach(context.delete)
        }
    }

    // MARK: - 읽기와 쓰기

    private func update(_ id: UUID, _ change: (TodoRecord) -> Void) {
        write { _, records in
            guard let record = records.first(where: { $0.uuid == id }) else { return }
            change(record)
            record.updatedAt = Date()
        }
    }

    /// 최신 레코드를 순서대로 읽어 `body` 로 고치고 저장한 뒤 `items` 를 새로 읽는다.
    private func write(_ body: (ModelContext, [TodoRecord]) -> Void) {
        guard let container else { return }
        let context = ModelContext(container)
        do {
            body(context, try Self.fetchUnique(in: context))
            if context.hasChanges { try context.save() }
            if !isFallback { saveBlocked = false }
        } catch {
            NSLog("dgtodo: 저장 실패 \(error)")
            saveBlocked = true
        }
        reload()
    }

    private func reload() {
        guard let container else { return }
        let context = ModelContext(container)
        do {
            let latest = try Self.fetchUnique(in: context).map(\.item)
            if latest != items { items = latest }
        } catch {
            NSLog("dgtodo: 읽기 실패 \(error)")
            saveBlocked = true
            return
        }
        do {
            if context.hasChanges { try context.save() }
        } catch {
            // 중복 정리를 저장하지 못했다. 목록은 이미 정리된 모습이고, 다음에 읽을 때 다시 정리한다.
            NSLog("dgtodo: 중복 정리 저장 실패 \(error)")
        }
    }

    /// 순서대로 읽는다. `uuid` 가 겹치는 레코드는 하나만 남기고 `context` 에서 지운다(저장은 부르는 쪽이 한다).
    ///
    /// CloudKit 은 unique 제약을 지원하지 않아 겹칠 수 있다(예: 같은 todos.json 을 두 Mac 에서 옮겼을 때).
    private static func fetchUnique(in context: ModelContext) throws -> [TodoRecord] {
        var kept: [UUID: TodoRecord] = [:]
        for record in try context.fetch(FetchDescriptor<TodoRecord>()) {
            guard let other = kept[record.uuid] else {
                kept[record.uuid] = record
                continue
            }
            let recordWins = TodoRecord.isNewer(record, than: other)
            kept[record.uuid] = recordWins ? record : other
            context.delete(recordWins ? other : record)
        }
        return kept.values.sorted(by: TodoRecord.isBefore)
    }

    // MARK: - 예전 todos.json 옮기기

    private struct LegacyFile: Decodable {
        var items: [TodoItem]
    }

    /// 예전 todos.json 을 한 번만 옮긴다. 원본은 읽기만 한다. 실패하면 표시를 남기지 않아 다음 실행 때 다시 시도한다.
    private func importLegacyJSON(from storage: TodoStorage) {
        guard let container, let source = storage.legacyJSONURL, let marker = storage.importMarkerURL,
              FileManager.default.fileExists(atPath: source.path),
              !FileManager.default.fileExists(atPath: marker.path)
        else { return }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let legacy = try decoder.decode(LegacyFile.self, from: Data(contentsOf: source)).items

            let context = ModelContext(container)
            let existing = try Self.fetchUnique(in: context)
            var seen = Set(existing.map(\.uuid))
            var order = (existing.last?.order ?? -1) + 1
            for item in legacy where seen.insert(item.id).inserted {
                // iCloud 에 이미 있는 같은 항목이 나중에 도착하면 그쪽이 이기도록, 옮긴 때가 아니라 원래 고친 때를 적는다.
                let changed = max(item.createdAt, item.doneAt ?? item.createdAt)
                context.insert(TodoRecord(item, order: order, updatedAt: changed))
                order += 1
            }
            if context.hasChanges { try context.save() }
            try Data().write(to: marker)
            NSLog("dgtodo: \(source.path) 의 항목 \(legacy.count)개를 새 저장소로 옮겼습니다")
        } catch {
            NSLog("dgtodo: \(source.path) 을 옮기지 못했습니다. 원본은 그대로 두고 다음 실행 때 다시 시도합니다 \(error)")
        }
    }
}
