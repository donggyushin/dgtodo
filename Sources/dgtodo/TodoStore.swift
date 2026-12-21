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
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let file = try? decoder.decode(FileFormat.self, from: data) {
            items = file.items
        } else {
            // 읽을 수 없는 파일은 덮어쓰기 전에 옆에 남겨 둔다.
            let backup = fileURL.deletingPathExtension().appendingPathExtension("broken.json")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.copyItem(at: fileURL, to: backup)
        }
    }

    private func save() {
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
