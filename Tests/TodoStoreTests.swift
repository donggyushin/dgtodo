import SwiftData
import XCTest

@MainActor
final class TodoStoreTests: XCTestCase {
    private var directory: URL!
    /// iCloud 없이 임시 폴더에 저장한다.
    private var storage: TodoStorage { .local(at: jsonURL) }
    private var jsonURL: URL { directory.appendingPathComponent("todos.json") }

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("dgtodoTests-\(UUID().uuidString)")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func makeStore(_ titles: String...) -> TodoStore {
        let store = TodoStore(storage: storage)
        titles.forEach(store.add)
        return store
    }

    /// 같은 저장소를 새로 열어 저장된 제목을 읽는다.
    private func savedTitles() -> [String] {
        TodoStore(storage: storage).items.map(\.title)
    }

    func testAddTrimsTitleAndSaves() {
        let store = makeStore("  우유 사기\n")
        XCTAssertEqual(store.items.map(\.title), ["우유 사기"])
        XCTAssertEqual(savedTitles(), ["우유 사기"])
    }

    func testAddIgnoresBlankTitle() {
        let store = makeStore("", "  \n")
        XCTAssertTrue(store.items.isEmpty)
        XCTAssertEqual(savedTitles(), [])
    }

    func testToggleSetsAndClearsDoneAt() {
        let store = makeStore("a", "b")
        let id = store.items[0].id

        store.toggle(id)
        XCTAssertTrue(store.items[0].done)
        XCTAssertNotNil(store.items[0].doneAt)
        XCTAssertEqual(store.doneCount, 1)
        XCTAssertEqual(TodoStore(storage: storage).items.map(\.done), [true, false])

        store.toggle(id)
        XCTAssertFalse(store.items[0].done)
        XCTAssertNil(store.items[0].doneAt)
        XCTAssertEqual(TodoStore(storage: storage).items.map(\.done), [false, false])
    }

    func testRenameTrimsAndIgnoresBlank() {
        let store = makeStore("a", "b")
        let id = store.items[1].id

        store.rename(id, to: " c ")
        XCTAssertEqual(savedTitles(), ["a", "c"])

        store.rename(id, to: "   ")
        XCTAssertEqual(store.items.map(\.title), ["a", "c"])
        XCTAssertEqual(savedTitles(), ["a", "c"])
    }

    func testDeleteRemovesOnlyThatItem() {
        let store = makeStore("a", "b", "c")
        store.delete(store.items[1].id)
        XCTAssertEqual(store.items.map(\.title), ["a", "c"])
        XCTAssertEqual(savedTitles(), ["a", "c"])
    }

    func testMoveDown() {
        let store = makeStore("a", "b", "c", "d")
        store.move(from: IndexSet(integer: 0), to: 3)
        XCTAssertEqual(store.items.map(\.title), ["b", "c", "a", "d"])
        XCTAssertEqual(savedTitles(), ["b", "c", "a", "d"])
    }

    func testMoveUp() {
        let store = makeStore("a", "b", "c", "d")
        store.move(from: IndexSet(integer: 3), to: 1)
        XCTAssertEqual(savedTitles(), ["a", "d", "b", "c"])
    }

    func testMoveSeveralAcrossDestination() {
        let store = makeStore("a", "b", "c", "d")
        store.move(from: IndexSet([0, 3]), to: 2)
        XCTAssertEqual(savedTitles(), ["b", "a", "d", "c"])
    }

    func testClearDoneKeepsUnfinishedItems() {
        let store = makeStore("a", "b", "c")
        store.toggle(store.items[0].id)
        store.toggle(store.items[2].id)
        store.clearDone()
        XCTAssertEqual(store.items.map(\.title), ["b"])
        XCTAssertEqual(savedTitles(), ["b"])
    }

    func testClearDoneKeepsItemsDoneElsewhereButNotShownYet() throws {
        let store = makeStore("a", "b")
        store.toggle(store.items[0].id)
        // 화면이 새로 읽기 전에 다른 기기에서 b 를 완료했다.
        try edit { records in records.first { $0.title == "b" }?.done = true }
        store.clearDone()
        XCTAssertEqual(savedTitles(), ["b"])
    }

    func testMoveRepeatedlyIntoSameGapKeepsOrder() {
        let store = makeStore("a", "b", "c")
        // 같은 틈에 계속 끼워 넣어 번호를 새로 매기는 길까지 지난다.
        for _ in 0..<60 { store.move(from: IndexSet(integer: 2), to: 1) }
        XCTAssertEqual(store.items.map(\.title), ["a", "b", "c"])
        store.move(from: IndexSet(integer: 2), to: 1)
        XCTAssertEqual(savedTitles(), ["a", "c", "b"])
    }

    func testMoveOutOfRangeIsIgnored() {
        let store = makeStore("a", "b")
        store.move(from: IndexSet(integer: 2), to: 0)
        store.move(from: IndexSet(integer: 0), to: 3)
        store.move(from: IndexSet(integer: 0), to: -1)
        store.move(from: IndexSet(), to: 1)
        XCTAssertEqual(store.items.map(\.title), ["a", "b"])
    }

    func testInMemoryStorage() {
        let store = TodoStore(storage: .inMemory)
        store.add("a")
        store.toggle(store.items[0].id)
        XCTAssertEqual(store.doneCount, 1)
        XCTAssertFalse(store.saveBlocked)
        XCTAssertTrue(TodoStore(storage: .inMemory).items.isEmpty)
    }

    // MARK: - 저장 위치

    func testEnvironmentVariableTurnsOffCloudKit() {
        let local = TodoStorage.current(environment: ["DGTODO_DATA": "/tmp/x/todos.json"])
        XCTAssertNil(local.cloudKitContainer)
        XCTAssertEqual(local.storeURL?.path, "/tmp/x/todos.store")
        XCTAssertEqual(local.legacyJSONURL?.path, "/tmp/x/todos.json")

        let standard = TodoStorage.current(environment: [:])
        XCTAssertEqual(standard.cloudKitContainer, "iCloud.com.donggyushin.dgtodo")
    }

    func testUnopenableStoreShowsWarningAndLeavesFileAlone() throws {
        let garbage = Data(repeating: 0x41, count: 8192)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try garbage.write(to: XCTUnwrap(storage.storeURL))

        let store = makeStore("a")
        XCTAssertTrue(store.saveBlocked)
        XCTAssertEqual(store.items.map(\.title), ["a"])
        XCTAssertEqual(try Data(contentsOf: XCTUnwrap(storage.storeURL)), garbage)
    }

    // MARK: - 다른 기기의 변경

    func testOutsideChangeUpdatesItems() async throws {
        let store = makeStore("a")
        try edit { records in records[0].title = "다른 기기에서 고침" }

        let deadline = Date().addingTimeInterval(5)
        while store.items.map(\.title) == ["a"], Date() < deadline {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertEqual(store.items.map(\.title), ["다른 기기에서 고침"])
    }

    func testDuplicatesKeepNewestAndAreRemovedFromStore() throws {
        let id = UUID()
        let created = Date(timeIntervalSince1970: 1_000)
        func record(_ title: String, updated: TimeInterval) -> TodoRecord {
            TodoRecord(TodoItem(id: id, title: title, createdAt: created), order: 0,
                       updatedAt: Date(timeIntervalSince1970: updated))
        }
        try insert(record("옛것", updated: 1_000), record("최신", updated: 3_000), record("중간", updated: 2_000))

        XCTAssertEqual(TodoStore(storage: storage).items.map(\.title), ["최신"])
        try edit { XCTAssertEqual($0.map(\.title), ["최신"]) }
    }

    func testDuplicateTieIsDecidedByCopyIDNotByReadOrder() {
        let item = TodoItem(title: "a")
        let now = Date()
        let x = TodoRecord(item, order: 0, updatedAt: now)
        let y = TodoRecord(item, order: 0, updatedAt: now)
        XCTAssertNotEqual(TodoRecord.isNewer(x, than: y), TodoRecord.isNewer(y, than: x))
    }

    // MARK: - 예전 todos.json 옮기기

    private static let legacyJSON = """
    {
      "items" : [
        { "createdAt" : "2026-01-02T03:04:05Z", "done" : false,
          "id" : "11111111-1111-1111-1111-111111111111", "title" : "둘째로 만든 첫 줄" },
        { "createdAt" : "2026-01-01T03:04:05Z", "done" : true, "doneAt" : "2026-01-03T00:00:00Z",
          "id" : "22222222-2222-2222-2222-222222222222", "title" : "완료한 줄" }
      ],
      "version" : 1
    }
    """

    private func writeLegacyJSON(_ text: String = legacyJSON) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: jsonURL)
    }

    func testImportKeepsIDsOrderAndOriginalFile() throws {
        try writeLegacyJSON()
        let before = try FileManager.default.attributesOfItem(atPath: jsonURL.path)[.modificationDate] as? Date

        let items = TodoStore(storage: storage).items
        XCTAssertEqual(items.map(\.title), ["둘째로 만든 첫 줄", "완료한 줄"])
        XCTAssertEqual(items.map(\.id.uuidString),
                       ["11111111-1111-1111-1111-111111111111", "22222222-2222-2222-2222-222222222222"])
        XCTAssertEqual(items.map(\.done), [false, true])
        XCTAssertEqual(items[1].doneAt, ISO8601DateFormatter().date(from: "2026-01-03T00:00:00Z"))

        XCTAssertEqual(try String(contentsOf: jsonURL, encoding: .utf8), Self.legacyJSON)
        let after = try FileManager.default.attributesOfItem(atPath: jsonURL.path)[.modificationDate] as? Date
        XCTAssertEqual(before, after)
    }

    func testImportRunsOnce() throws {
        try writeLegacyJSON()
        let first = TodoStore(storage: storage)
        first.delete(first.items[0].id)
        // 다시 실행해도 중복되지 않고, 옮긴 뒤 지운 항목이 되살아나지 않는다.
        XCTAssertEqual(savedTitles(), ["완료한 줄"])
    }

    func testImportSkipsItemsAlreadyInStore() throws {
        let id = try XCTUnwrap(UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        try insert(TodoRecord(TodoItem(id: id, title: "iCloud 에서 고친 제목"), order: 0, updatedAt: Date()))
        try writeLegacyJSON()
        XCTAssertEqual(savedTitles(), ["iCloud 에서 고친 제목", "완료한 줄"])
    }

    func testImportedCopyLosesToLaterCloudEdit() throws {
        try writeLegacyJSON()
        _ = TodoStore(storage: storage)
        let id = try XCTUnwrap(UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        let edited = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-01-05T00:00:00Z"))
        try insert(TodoRecord(TodoItem(id: id, title: "나중에 도착한 제목"), order: 0, updatedAt: edited))
        XCTAssertEqual(savedTitles(), ["나중에 도착한 제목", "완료한 줄"])
    }

    func testBrokenJSONIsLeftAloneAndRetried() throws {
        try writeLegacyJSON("{ 깨진 파일")
        let store = makeStore("새 항목")
        XCTAssertFalse(store.saveBlocked)
        XCTAssertEqual(try String(contentsOf: jsonURL, encoding: .utf8), "{ 깨진 파일")

        try writeLegacyJSON()
        XCTAssertEqual(savedTitles(), ["새 항목", "둘째로 만든 첫 줄", "완료한 줄"])
    }

    // MARK: - TodoStore 를 거치지 않는 접근

    /// 다른 기기처럼 저장소를 따로 열어 고친다.
    private func edit(_ body: ([TodoRecord]) throws -> Void) throws {
        let context = ModelContext(try storage.makeContainer())
        try body(context.fetch(FetchDescriptor<TodoRecord>(sortBy: [SortDescriptor(\.order)])))
        try context.save()
    }

    private func insert(_ records: TodoRecord...) throws {
        let context = ModelContext(try storage.makeContainer())
        records.forEach(context.insert)
        try context.save()
    }
}
