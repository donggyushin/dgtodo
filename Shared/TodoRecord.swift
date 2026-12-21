import Foundation
import SwiftData

/// SwiftData 에 저장하고 CloudKit 으로 동기화하는 한 줄. 화면에는 값 타입 `TodoItem` 으로 바꿔 넘긴다.
///
/// CloudKit 제약: 모든 속성에 기본값이 있거나 optional 이어야 하고, unique 제약을 쓸 수 없다.
/// 클래스 이름과 속성 이름은 CloudKit 스키마가 된다. Production 에 배포한 뒤에는 이름을 바꾸거나 지울 수 없다.
@Model
final class TodoRecord {
    /// `TodoItem.id`. 겹칠 수 있으므로 읽을 때 정리한다.
    var uuid: UUID = UUID()
    var title: String = ""
    var done: Bool = false
    var createdAt: Date = Date.distantPast
    var doneAt: Date?
    /// 목록에서의 위치. 옮긴 항목만 고치면 되도록 앞뒤 값의 사이를 쓴다.
    var order: Double = 0
    /// 마지막으로 고친 때. `uuid` 가 겹치면 가장 최근 것을 남긴다.
    var updatedAt: Date = Date.distantPast
    /// 레코드마다 다른 값. `updatedAt` 까지 같을 때 모든 기기가 같은 레코드를 남기게 한다.
    var copyID: UUID = UUID()

    init(_ item: TodoItem, order: Double, updatedAt: Date) {
        uuid = item.id
        title = item.title
        done = item.done
        createdAt = item.createdAt
        doneAt = item.doneAt
        self.order = order
        self.updatedAt = updatedAt
        copyID = UUID()
    }

    var item: TodoItem {
        TodoItem(id: uuid, title: title, done: done, createdAt: createdAt, doneAt: doneAt)
    }

    /// 모든 기기에서 같은 순서가 나오도록 `order` 가 같으면 만든 때와 id 로 정한다.
    static func isBefore(_ a: TodoRecord, _ b: TodoRecord) -> Bool {
        (a.order, a.createdAt, a.uuid.uuidString) < (b.order, b.createdAt, b.uuid.uuidString)
    }

    /// `uuid` 가 같은 두 레코드 중 `a` 를 남길지.
    static func isNewer(_ a: TodoRecord, than b: TodoRecord) -> Bool {
        (a.updatedAt, a.copyID.uuidString) > (b.updatedAt, b.copyID.uuidString)
    }
}
