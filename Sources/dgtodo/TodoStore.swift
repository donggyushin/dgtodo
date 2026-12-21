import Foundation
import Observation

struct TodoItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var done = false
    var createdAt = Date()
    var doneAt: Date?
}

/// 할 일 목록과 JSON 저장. 날짜가 바뀌어도 항목을 지우지 않는다(미완료는 자연히 이월).
@MainActor
@Observable
final class TodoStore {
    private(set) var items: [TodoItem] = []
    @ObservationIgnored let fileURL: URL
    /// 기존 파일을 읽지 못해 원본을 지키려고 저장을 멈춘 상태.
    private(set) var saveBlocked = false

    private struct FileFormat: Codable {
        var version = 1
        var items: [TodoItem]
    }

    init(fileURL: URL = TodoStore.defaultFileURL) {
        self.fileURL = fileURL
        load()
    }

    /// ~/Library/Application Support/dgtodo/todos.json (환경 변수 DGTODO_DATA 로 바꿀 수 있다)
    nonisolated static var defaultFileURL: URL {
        if let path = ProcessInfo.processInfo.environment["DGTODO_DATA"], !path.isEmpty {
            return URL(fileURLWithPath: path)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("dgtodo/todos.json")
    }

    var doneCount: Int { items.filter(\.done).count }

    func add(_ title: String) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        items.append(TodoItem(title: t))
        save()
    }

    func toggle(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].done.toggle()
        items[i].doneAt = items[i].done ? Date() : nil
        save()
    }

    func rename(_ id: UUID, to title: String) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, let i = items.firstIndex(where: { $0.id == id }), items[i].title != t else { return }
        items[i].title = t
        save()
    }

    func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
        save()
    }

    func move(from source: IndexSet, to destination: Int) {
        let moving = source.sorted().map { items[$0] }
        for i in source.sorted(by: >) { items.remove(at: i) }
        let shift = source.filter { $0 < destination }.count
        items.insert(contentsOf: moving, at: destination - shift)
        save()
    }

    func clearDone() {
        items.removeAll(where: \.done)
        save()
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        guard let data = try? Data(contentsOf: fileURL) else {
            // 파일은 있는데 못 읽었다(권한·I/O). 빈 목록으로 덮어쓰지 않도록 이 실행 동안 저장을 막는다.
            saveBlocked = true
            NSLog("dgtodo: \(fileURL.path) 을 읽지 못해 저장을 멈춥니다")
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let file = try? decoder.decode(FileFormat.self, from: data) {
            items = file.items
            return
        }
        // 읽을 수 없는 내용은 덮어쓰기 전에 시각을 붙인 이름으로 옆에 남긴다. 백업을 못 남기면 저장을 막는다.
        let stamp = Self.backupStamp.string(from: Date())
        let backup = fileURL.deletingPathExtension().appendingPathExtension("broken-\(stamp).json")
        do {
            try FileManager.default.copyItem(at: fileURL, to: backup)
        } catch {
            saveBlocked = true
            NSLog("dgtodo: 깨진 파일을 백업하지 못해 저장을 멈춥니다 \(error.localizedDescription)")
        }
    }

    private static let backupStamp: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd-HHmmss"
        return f
    }()

    private func save() {
        guard !saveBlocked else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try encoder.encode(FileFormat(items: items)).write(to: fileURL, options: .atomic)
        } catch {
            NSLog("dgtodo: 저장 실패 \(error.localizedDescription)")
        }
    }
}
