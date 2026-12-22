import CloudKit
import Combine
import CoreData
import Observation

/// CloudKit 동기화 이벤트와 iCloud 계정 변화를 지켜본다.
///
/// 첫 이벤트를 놓치지 않도록 `ModelContainer` 보다 먼저 만든다.
@MainActor
@Observable
final class SyncMonitor {
    private var state = SyncState()
    var status: SyncStatus { state.status }

    @ObservationIgnored private var subscriptions = Set<AnyCancellable>()

    init(containerID: String) {
        // 두 알림 모두 다른 큐에서 온다. main 큐로 옮기기 전에는 클로저를 끼우지 않는다.
        NotificationCenter.default
            .publisher(for: NSPersistentCloudKitContainer.eventChangedNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.handle($0) }
            .store(in: &subscriptions)
        NotificationCenter.default
            .publisher(for: .CKAccountChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.checkAccount(containerID) }
            .store(in: &subscriptions)
        checkAccount(containerID)
    }

    private func handle(_ notification: Notification) {
        let key = NSPersistentCloudKitContainer.eventNotificationUserInfoKey
        // 이벤트는 시작할 때와 끝날 때 한 번씩 온다.
        guard let event = notification.userInfo?[key] as? NSPersistentCloudKitContainer.Event,
              event.endDate != nil else { return }
        let before = status
        state.finish(event.type, error: event.error)
        if status != before { NSLog("dgtodo: iCloud 동기화 상태 \(status) \(event.error.map { "\($0)" } ?? "")") }
    }

    private func checkAccount(_ containerID: String) {
        Task { [weak self] in
            guard let account = try? await CKContainer(identifier: containerID).accountStatus() else { return }
            self?.state.updateAccount(account)
        }
    }
}
