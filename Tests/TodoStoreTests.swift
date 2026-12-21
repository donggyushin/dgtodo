import XCTest

@MainActor
final class TodoStoreTests: XCTestCase {
    private var directory: URL!
    private var fileURL: URL { directory.appendingPathComponent("todos.json") }

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("dgtodoTests-\(UUID().uuidString)")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func makeStore(_ titles: String...) -> TodoStore {
        let store = TodoStore(fileURL: fileURL)
        titles.forEach(store.add)
        return store
    }

    /// 같은 파일을 새로 열어 저장된 제목을 읽는다.
    private func savedTitles() -> [String] {
        TodoStore(fileURL: fileURL).items.map(\.title)
    }

    func testAddTrimsTitleAndSaves() {
        let store = makeStore("  우유 사기\n")
        XCTAssertEqual(store.items.map(\.title), ["우유 사기"])
        XCTAssertEqual(savedTitles(), ["우유 사기"])
    }

    func testAddIgnoresBlankTitle() {
        let store = makeStore("", "  \n")
        XCTAssertTrue(store.items.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
    }

    func testToggleSetsAndClearsDoneAt() {
        let store = makeStore("a", "b")
        let id = store.items[0].id

        store.toggle(id)
        XCTAssertTrue(store.items[0].done)
        XCTAssertNotNil(store.items[0].doneAt)
        XCTAssertEqual(store.doneCount, 1)
        XCTAssertEqual(TodoStore(fileURL: fileURL).items.map(\.done), [true, false])

        store.toggle(id)
        XCTAssertFalse(store.items[0].done)
        XCTAssertNil(store.items[0].doneAt)
        XCTAssertEqual(TodoStore(fileURL: fileURL).items.map(\.done), [false, false])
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
}
