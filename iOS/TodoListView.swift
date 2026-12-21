import SwiftUI

/// 키보드 입력을 받는 곳. 화면에서 한 번에 하나만 포커스를 갖는다.
enum TodoField: Hashable {
    case add
    case title(UUID)
}

struct TodoListView: View {
    /// 제목 수정 한 번. 행은 화면 밖으로 나가면 상태를 잃으므로 목록이 들고 있는다.
    private struct Edit {
        let id: UUID
        let original: String
        var text: String
    }

    @Environment(TodoStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var edit: Edit?
    @FocusState private var focus: TodoField?

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                TodoHeader()
                list
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                AddBar(focus: $focus) {
                    guard let id = store.items.last?.id else { return }
                    // 새 행이 목록에 들어간 다음이라야 그 행으로 갈 수 있다.
                    DispatchQueue.main.async {
                        withAnimation(.snappy(duration: 0.2)) { proxy.scrollTo(id, anchor: .bottom) }
                    }
                }
            }
        }
        // 제목 입력창이 화면에 생긴 다음이라야 포커스를 받는다.
        .onChange(of: edit?.id) { _, id in
            guard let id else { return }
            DispatchQueue.main.async { if edit?.id == id { focus = .title(id) } }
        }
        // Return, 다른 곳 탭, 스크롤로 키보드 내리기가 모두 포커스 이동으로 모인다. 저장은 여기서 한 번만 한다.
        .onChange(of: focus) { old, new in
            if let edit, old == .title(edit.id), new != old { commitEdit() }
        }
        // 뒤로 간 앱은 언제든 종료될 수 있으므로 적던 제목을 먼저 저장한다.
        .onChange(of: scenePhase) { _, phase in if phase == .background { commitEdit() } }
        // 수정 중인 항목이 다른 기기에서 지워지면 수정도 끝낸다.
        .onChange(of: store.items) { _, items in
            if let edit, !items.contains(where: { $0.id == edit.id }) { self.edit = nil }
        }
    }

    private var list: some View {
        List {
            ForEach(store.items) { item in
                TodoRow(item: item, editText: editText(for: item.id), focus: $focus) { beginEdit(item) }
                    .listRowInsets(EdgeInsets(top: 0, leading: 9, bottom: 0, trailing: 20))
                    .listRowSeparator(.hidden)
                    .swipeActions(edge: .trailing) {
                        Button("삭제", systemImage: "trash", role: .destructive) {
                            withAnimation(.snappy(duration: 0.2)) { store.delete(item.id) }
                        }
                    }
            }
            .onMove(perform: move)
        }
        .listStyle(.plain)
        .environment(\.defaultMinListRowHeight, 44)
        .contentMargins(.vertical, 6, for: .scrollContent)
        .scrollDismissesKeyboard(.interactively)
        .overlay { if store.items.isEmpty { emptyState } }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle")
                .font(.system(.largeTitle, weight: .light))
                .accessibilityHidden(true)
            Text("오늘 할 일을 적어 보세요")
                .font(.subheadline)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 20)
    }

    private func editText(for id: UUID) -> Binding<String>? {
        guard let edit, edit.id == id else { return nil }
        // 행이 사라지는 순간에도 불릴 수 있어 강제로 풀지 않는다.
        return Binding(get: { self.edit?.text ?? edit.text }, set: { if self.edit?.id == id { self.edit?.text = $0 } })
    }

    private func beginEdit(_ item: TodoItem) {
        commitEdit()
        edit = Edit(id: item.id, original: item.title, text: item.title)
    }

    private func commitEdit() {
        guard let edit else { return }
        self.edit = nil
        // 고치지 않았으면 쓰지 않는다. 그사이 다른 기기가 바꾼 제목을 옛 제목으로 덮게 된다.
        guard edit.text != edit.original else { return }
        store.rename(edit.id, to: edit.text)
    }

    private func move(from source: IndexSet, to destination: Int) {
        // 끄는 동안 다른 기기의 변경으로 목록이 짧아졌을 수 있다.
        guard let last = source.last, last < store.items.count, destination <= store.items.count else { return }
        store.move(from: source, to: destination)
    }
}
