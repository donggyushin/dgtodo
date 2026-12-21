import CloudKit
import CoreData
import XCTest

final class SyncStatusTests: XCTestCase {
    private func ckError(_ code: CKError.Code, _ userInfo: [String: Any] = [:]) -> NSError {
        NSError(domain: CKErrorDomain, code: code.rawValue, userInfo: userInfo)
    }

    private func partial(_ errors: NSError...) -> NSError {
        let byID = Dictionary(uniqueKeysWithValues: errors.enumerated().map {
            (CKRecord.ID(recordName: "\($0.offset)") as AnyHashable, $0.element as Error)
        })
        return ckError(.partialFailure, [CKPartialErrorsByItemIDKey: byID])
    }

    // MARK: - 오류 분류

    func testQuota() {
        XCTAssertEqual(SyncStatus.problem(for: ckError(.quotaExceeded)), .quotaExceeded)
    }

    /// 공간이 부족할 때 Core Data 가 실제로 주는 모양.
    func testQuotaInsidePartialFailure() {
        XCTAssertEqual(SyncStatus.problem(for: partial(ckError(.quotaExceeded), ckError(.batchRequestFailed))),
                       .quotaExceeded)
    }

    func testPartialFailurePrefersWhatUserCanFix() {
        XCTAssertEqual(SyncStatus.problem(for: partial(ckError(.invalidArguments), ckError(.quotaExceeded))),
                       .quotaExceeded)
    }

    func testPartialFailureWithOnlyRetryableErrorsIsIgnored() {
        XCTAssertNil(SyncStatus.problem(for: partial(ckError(.serverRecordChanged), ckError(.batchRequestFailed))))
    }

    func testPartialFailureWithoutDetailsIsReported() {
        XCTAssertEqual(SyncStatus.problem(for: ckError(.partialFailure)), .failed(code: "CKErrorDomain 2"))
    }

    func testAccountErrors() {
        XCTAssertEqual(SyncStatus.problem(for: ckError(.notAuthenticated)), .noAccount)
        XCTAssertEqual(SyncStatus.problem(for: ckError(.accountTemporarilyUnavailable)), .noAccount)
        XCTAssertEqual(SyncStatus.problem(for: NSError(domain: NSCocoaErrorDomain, code: 134_400)), .noAccount)
    }

    func testNetworkErrors() {
        XCTAssertEqual(SyncStatus.problem(for: ckError(.networkUnavailable)), .offline)
        XCTAssertEqual(SyncStatus.problem(for: ckError(.networkFailure)), .offline)
    }

    func testRetryableErrorsAreIgnored() {
        for code in [CKError.Code.requestRateLimited, .zoneBusy, .serviceUnavailable, .operationCancelled] {
            XCTAssertNil(SyncStatus.problem(for: ckError(code)))
        }
    }

    func testOtherErrorsKeepTheirCode() {
        XCTAssertEqual(SyncStatus.problem(for: ckError(.badContainer)), .failed(code: "CKErrorDomain 5"))
        XCTAssertEqual(SyncStatus.problem(for: NSError(domain: "X", code: 7)), .failed(code: "X 7"))
    }

    func testUnderlyingCloudKitErrorIsUsed() {
        let wrapped = NSError(domain: NSCocoaErrorDomain, code: 1,
                              userInfo: [NSUnderlyingErrorKey: ckError(.quotaExceeded)])
        XCTAssertEqual(SyncStatus.problem(for: wrapped), .quotaExceeded)
    }

    // MARK: - 상태 변화

    func testExportProblemSurvivesImportSuccessAndClearsOnExportSuccess() {
        var state = SyncState()
        XCTAssertEqual(state.status, .ok)
        state.finish(.export, error: partial(ckError(.quotaExceeded)))
        XCTAssertEqual(state.status, .quotaExceeded)
        state.finish(.import, error: nil)
        XCTAssertEqual(state.status, .quotaExceeded)
        state.finish(.export, error: ckError(.requestRateLimited))
        XCTAssertEqual(state.status, .quotaExceeded)
        state.finish(.export, error: nil)
        XCTAssertEqual(state.status, .ok)
    }

    func testAnySuccessClearsOffline() {
        var state = SyncState()
        state.finish(.export, error: ckError(.networkUnavailable))
        XCTAssertEqual(state.status, .offline)
        state.finish(.import, error: nil)
        XCTAssertEqual(state.status, .ok)
    }

    func testAccountChanges() {
        var state = SyncState()
        state.finish(.setup, error: NSError(domain: NSCocoaErrorDomain, code: 134_400))
        state.updateAccount(.noAccount)
        XCTAssertEqual(state.status, .noAccount)
        state.updateAccount(.couldNotDetermine)
        XCTAssertEqual(state.status, .noAccount)
        state.updateAccount(.available)
        XCTAssertEqual(state.status, .ok)
    }

    func testSigningInDoesNotHideQuotaProblem() {
        var state = SyncState()
        state.finish(.export, error: ckError(.quotaExceeded))
        state.updateAccount(.available)
        XCTAssertEqual(state.status, .quotaExceeded)
    }

    @MainActor
    func testStoreWithoutCloudKitIsOff() {
        let store = TodoStore(storage: .inMemory)
        XCTAssertEqual(store.syncStatus, .off)
        XCTAssertNil(store.syncProblem)
    }
}
