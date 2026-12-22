import SwiftUI

struct ContentView: View {
    @Environment(TodoStore.self) private var store
    @State private var draft = ""
    @State private var selection = Set<UUID>()
    /// 지금 제목을 수정 중인 항목. 더블클릭(primaryAction)과 메뉴 "수정"이 켠다.
    @State private var editingID: UUID?
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
            input
            progressLine
            if store.items.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .background(VisualEffectBackground().ignoresSafeArea())
        .onAppear { inputFocused = true }
        // 입력창으로 포커스가 가면 행 선택을 풀어 선택 배경이 hover 처럼 남지 않게 한다.
        .onChange(of: inputFocused) { _, focused in if focused { selection.removeAll() } }
    }

    private var header: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            HStack(alignment: .center, spacing: 8) {
                Text(Self.dateFormatter.string(from: context.date))
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                if store.saveBlocked {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.orange)
                        .help("할 일을 저장하지 못하고 있습니다. 변경 내용이 사라질 수 있습니다.")
                }
                if let problem = store.syncProblem {
                    Image(systemName: problem.symbolName)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .help(problem.message)
                        .accessibilityLabel(problem.message)
                }
                if store.doneCount > 0 {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { store.clearDone() }
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("완료 항목 지우기 (⇧⌘⌫)")
                    .accessibilityLabel("완료 항목 지우기")
                    .transition(.opacity)
                }
                Text("\(store.doneCount)/\(store.items.count)")
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 2)
    }

    /// 입력 줄과 목록 사이의 한 줄. 구분선이면서 진행 바다.
    private var progressLine: some View {
        GeometryReader { geo in
            let ratio = store.items.isEmpty ? 0 : CGFloat(store.doneCount) / CGFloat(store.items.count)
            Rectangle().fill(Color.primary.opacity(0.08))
                .overlay(alignment: .leading) {
                    Rectangle().fill(Color.accentColor.opacity(0.85)).frame(width: geo.size.width * ratio)
                }
        }
        .frame(height: 2)
        .animation(.easeOut(duration: 0.25), value: store.doneCount)
        .animation(.easeOut(duration: 0.25), value: store.items.count)
    }

    private var input: some View {
        HStack(spacing: 10) {
            Image(systemName: "plus")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.tertiary)
                .frame(width: 18)
            // 새 디자인에서는 안내 글이 본문처럼 밝게 나온다. .secondary 같은 반투명 색은 무시되므로 .gray 를 준다.
            TextField("할 일 추가", text: $draft, prompt: Text("할 일 추가").foregroundStyle(.gray))
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($inputFocused)
                .onSubmit {
                    withAnimation(.snappy(duration: 0.2)) { store.add(draft) }
                    draft = ""
                }
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    private var list: some View {
        // 행 안에는 탭 제스처를 두지 않는다(List 드래그가 막힌다). 더블클릭 수정은 List 의 primaryAction 으로 받는다.
        List(selection: $selection) {
            ForEach(store.items) { item in
                TodoRow(item: item, selected: selection.contains(item.id), editingID: $editingID)
                    .tag(item.id)
                    .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .onMove { store.move(from: $0, to: $1) }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(HideTableSelection())
        .contextMenu(forSelectionType: UUID.self) { ids in
            rowMenu(ids)
        } primaryAction: { ids in
            if ids.count == 1 { editingID = ids.first }
        }
        .padding(.top, 5)
        .environment(\.defaultMinListRowHeight, 30)
    }

    @ViewBuilder
    private func rowMenu(_ ids: Set<UUID>) -> some View {
        if ids.count == 1, let id = ids.first, let item = store.items.first(where: { $0.id == id }) {
            Button(item.done ? "미완료로 표시" : "완료로 표시") {
                withAnimation(.spring(duration: 0.25, bounce: 0.3)) { store.toggle(id) }
            }
            Button("수정") { editingID = id }
            Divider()
        }
        if !ids.isEmpty {
            Button(ids.count == 1 ? "삭제" : "\(ids.count)개 삭제", role: .destructive) {
                withAnimation(.snappy(duration: 0.2)) { for id in ids { store.delete(id) } }
                selection.subtract(ids)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 26, weight: .light))
            Text("오늘 할 일을 적어 보세요")
                .font(.system(size: 12))
        }
        .foregroundStyle(.tertiary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d일 EEEE"
        return f
    }()
}

/// 창 뒤가 비치는 기본 macOS 머티리얼.
private struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .sidebar
        v.blendingMode = .behindWindow
        v.state = .followsWindowActiveState
        return v
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

/// List(NSTableView)의 기본 선택 하이라이트를 끈다. 선택은 행이 직접 은은한 배경으로 보여 준다.
private struct HideTableSelection: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let table = Self.nearestTable(from: nsView) else { return }
            if table.selectionHighlightStyle != .none { table.selectionHighlightStyle = .none }
        }
    }

    /// 이 뷰의 조상을 가까운 쪽부터 올라가며, 그 아래에서 처음 나오는 NSTableView 를 고른다(배경으로 붙은 List 의 표).
    private static func nearestTable(from view: NSView) -> NSTableView? {
        var ancestor = view.superview
        while let a = ancestor {
            if let t = findTable(in: a) { return t }
            ancestor = a.superview
        }
        return nil
    }

    private static func findTable(in view: NSView) -> NSTableView? {
        if let t = view as? NSTableView { return t }
        for sub in view.subviews { if let t = findTable(in: sub) { return t } }
        return nil
    }
}
