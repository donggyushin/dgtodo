import SwiftUI

struct ContentView: View {
    @Environment(TodoStore.self) private var store
    @State private var draft = ""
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
                        .help("저장 파일을 읽지 못했습니다. 변경 내용이 저장되지 않습니다.")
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
            TextField("할 일 추가", text: $draft)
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
        List {
            ForEach(store.items) { item in
                TodoRow(item: item)
                    .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .onMove { store.move(from: $0, to: $1) }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .padding(.top, 5)
        .environment(\.defaultMinListRowHeight, 30)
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
