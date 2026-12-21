import CloudKit
import CoreData

/// iCloud 동기화 상태. 어느 경우든 이 기기에는 저장된다(저장 자체의 실패는 `TodoStore.saveBlocked`).
enum SyncStatus: Equatable, Sendable {
    /// iCloud 를 쓰지 않는다(`DGTODO_DATA`, 메모리 저장소).
    case off
    case ok
    /// 로그인하지 않았거나, 이 앱의 iCloud 가 꺼졌거나, 계정을 지금 쓸 수 없다.
    case noAccount
    case quotaExceeded
    case offline
    /// 그 밖의 오류. `code` 는 원인을 찾을 때 쓸 도메인과 번호다.
    case failed(code: String)

    var title: String {
        switch self {
        case .off, .ok: ""
        case .noAccount: "iCloud를 쓸 수 없음"
        case .quotaExceeded: "iCloud 저장 공간 부족"
        case .offline: "iCloud에 연결할 수 없음"
        case .failed: "iCloud 동기화 오류"
        }
    }

    /// Core Data 는 공간 부족으로 거절당한 내보내기를 앱이 켜져 있는 동안 다시 시도하지 않고, 다시 켜면 시도한다
    /// (macOS 에서 확인). 그래서 공간 부족 설명에 앱을 다시 열라고 적는다.
    var message: String {
        switch self {
        case .off, .ok: ""
        case .noAccount:
            "iCloud에 로그인하지 않았거나 이 앱의 iCloud가 꺼져 있어 다른 기기와 동기화되지 않습니다. 이 기기에는 저장됩니다."
        case .quotaExceeded:
            "iCloud 저장 공간이 부족해 다른 기기와 동기화되지 않습니다. 이 기기에는 저장됩니다. 공간을 확보한 뒤 앱을 종료했다가 다시 열어 주세요."
        case .offline:
            "iCloud에 연결할 수 없어 다른 기기와 동기화되지 않습니다. 이 기기에는 저장되고, 연결되면 다시 동기화합니다."
        case .failed(let code):
            "오류가 생겨 다른 기기와 동기화되지 않습니다. 이 기기에는 저장됩니다. (\(code))"
        }
    }

    var symbolName: String {
        self == .noAccount ? "icloud.slash" : "exclamationmark.icloud"
    }

    /// 동기화 오류를 상태로 바꾼다. Core Data 가 스스로 다시 시도해 풀리는 오류면 nil 이다.
    static func problem(for error: Error) -> SyncStatus? {
        let error = error as NSError
        guard error.domain == CKErrorDomain, let code = CKError.Code(rawValue: error.code) else {
            // Core Data 가 계정 없이 동기화를 준비할 때 내는 오류. 이름이 공개되어 있지 않다.
            if error.domain == NSCocoaErrorDomain, error.code == 134_400 { return .noAccount }
            if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError, underlying.domain == CKErrorDomain {
                return problem(for: underlying)
            }
            return .failed(code: "\(error.domain) \(error.code)")
        }
        switch code {
        case .quotaExceeded:
            return .quotaExceeded
        case .notAuthenticated, .accountTemporarilyUnavailable, .managedAccountRestricted:
            return .noAccount
        case .networkUnavailable, .networkFailure:
            return .offline
        case .requestRateLimited, .zoneBusy, .serviceUnavailable, .operationCancelled,
             .serverRecordChanged, .changeTokenExpired, .batchRequestFailed:
            return nil
        case .partialFailure:
            // 진짜 원인은 레코드별 오류에 있다.
            let partial = error.userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: Error] ?? [:]
            guard !partial.isEmpty else { break }
            return partial.values.compactMap(problem(for:)).max { $0.priority < $1.priority }
        default:
            break
        }
        return .failed(code: "\(error.domain) \(error.code)")
    }

    /// 여러 문제가 겹칠 때 먼저 보일 순서. 사용자가 풀 수 있는 것이 앞선다.
    fileprivate var priority: Int {
        switch self {
        case .off, .ok: 0
        case .offline: 1
        case .failed: 2
        case .quotaExceeded: 3
        case .noAccount: 4
        }
    }
}

/// 동기화 이벤트와 계정 상태를 모아 지금 상태를 정한다.
struct SyncState {
    /// 종류마다 따로 둔다. 공간이 부족해도 가져오기는 성공하므로, 그 성공이 내보내기 실패를 지우면 안 된다.
    private var problems: [NSPersistentCloudKitContainer.EventType: SyncStatus] = [:]
    private var accountUnavailable = false

    var status: SyncStatus {
        if accountUnavailable { return .noAccount }
        return problems.values.max { $0.priority < $1.priority } ?? .ok
    }

    mutating func finish(_ type: NSPersistentCloudKitContainer.EventType, error: Error?) {
        guard let error else {
            problems[type] = nil
            // 무엇이든 성공했으면 연결은 된 것이다.
            problems = problems.filter { $0.value != .offline }
            return
        }
        if let problem = SyncStatus.problem(for: error) { problems[type] = problem }
    }

    mutating func updateAccount(_ status: CKAccountStatus) {
        switch status {
        case .available:
            accountUnavailable = false
            problems = problems.filter { $0.value != .noAccount }
        case .noAccount, .restricted, .temporarilyUnavailable:
            accountUnavailable = true
        case .couldNotDetermine:
            break
        @unknown default:
            break
        }
    }
}
