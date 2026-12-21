import SwiftUI

/// 화면 맨 위의 날짜, 완료 항목 지우기, 완료/전체 숫자. 아래 끝의 선은 구분선이면서 진행 바다.
struct TodoHeader: View {
    @Environment(TodoStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var now = Date()
    @State private var confirmingClear = false
    @State private var showingSyncProblem = false

    var body: some View {
        VStack(spacing: 0) {
            titleLine
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            if store.saveBlocked { saveBlockedNotice }
            progressLine
        }
        // 고정된 영역이라 글자가 끝없이 커지면 목록이 보일 자리가 없어진다.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        // 어제 띄워 둔 앱으로 돌아와도 오늘 날짜가 보여야 한다. 켜 둔 채 자정을 넘기면 두 번째 알림이 온다.
        .onChange(of: scenePhase) { _, phase in if phase == .active { now = Date() } }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            now = Date()
        }
    }

    @ViewBuilder
    private var titleLine: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                date
                HStack(spacing: 4) {
                    count
                    Spacer()
                    syncButton
                    clearButton
                }
                .frame(minHeight: 44)
            }
        } else {
            HStack(spacing: 4) {
                date
                Spacer()
                syncButton
                clearButton
                count
            }
            .frame(minHeight: 44)
        }
    }

    private var date: some View {
        Text(Self.dateFormatter.string(from: now))
            .font(.title2.weight(.semibold))
            .accessibilityAddTraits(.isHeader)
    }

    private var count: some View {
        Text("\(store.doneCount)/\(store.items.count)")
            .font(.body.weight(.medium).monospacedDigit())
            .foregroundStyle(.secondary)
            .contentTransition(.numericText())
            .accessibilityLabel("전체 \(store.items.count)개 중 \(store.doneCount)개 완료")
    }

    @ViewBuilder
    private var clearButton: some View {
        if store.doneCount > 0 {
            Button {
                confirmingClear = true
            } label: {
                Image(systemName: "trash")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("완료 항목 지우기")
            .transition(.opacity)
            // 손가락은 잘못 누르기 쉽고 되돌리기가 없어, macOS 와 달리 한 번 묻는다.
            .confirmationDialog("완료한 항목을 지울까요?", isPresented: $confirmingClear, titleVisibility: .visible) {
                Button("\(store.doneCount)개 지우기", role: .destructive) {
                    withAnimation(.snappy(duration: 0.2)) { store.clearDone() }
                }
                Button("취소", role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var syncButton: some View {
        if let problem = store.syncProblem {
            Button {
                showingSyncProblem = true
            } label: {
                Image(systemName: problem.symbolName)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(problem.title)
            .accessibilityHint("이유를 봅니다")
            // 설명을 보는 동안 문제가 풀리면 버튼째 사라진다. 다음에 문제가 생겼을 때 저절로 열리지 않게 한다.
            .onDisappear { showingSyncProblem = false }
            .alert(problem.title, isPresented: $showingSyncProblem) {
                Button("확인", role: .cancel) {}
            } message: {
                Text(problem.message)
            }
        }
    }

    private var saveBlockedNotice: some View {
        Label("할 일을 저장하지 못하고 있습니다. 변경 내용이 사라질 수 있습니다.", systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .symbolRenderingMode(.multicolor)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(Color.orange.opacity(0.15))
            .accessibilityElement(children: .combine)
    }

    private var progressLine: some View {
        GeometryReader { geo in
            let ratio = store.items.isEmpty ? 0 : CGFloat(store.doneCount) / CGFloat(store.items.count)
            Rectangle().fill(Color.primary.opacity(0.08))
                .overlay(alignment: .leading) {
                    Rectangle().fill(Color.accentColor.opacity(0.85)).frame(width: geo.size.width * ratio)
                }
        }
        .frame(height: 3)
        .animation(.easeOut(duration: 0.25), value: store.doneCount)
        .animation(.easeOut(duration: 0.25), value: store.items.count)
        .accessibilityHidden(true)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = "M월 d일 EEEE"
        return formatter
    }()
}
