import SwiftUI

struct ContentView: View {
    @Environment(TodoStore.self) private var store
    @State private var draft = ""
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
            input
            Divider().opacity(0.5)
            if store.items.isEmpty {
                emptyState
            } else {
                list
            }
            if store.doneCount > 0 { footer }
        }
        .background(VisualEffectBackground().ignoresSafeArea())
        .onAppear { inputFocused = true }
    }

    private var header: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            HStack(alignment: .firstTextBaseline) {
                Text(Self.dateFormatter.string(from: context.date))
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Text("\(store.doneCount)/\(store.items.count)")
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 30)
        .padding(.bottom, 6)
        .overlay(alignment: .bottom) { progressBar }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            let ratio = store.items.isEmpty ? 0 : CGFloat(store.doneCount) / CGFloat(store.items.count)
            Capsule().fill(.quaternary)
                .overlay(alignment: .leading) {
                    Capsule().fill(Color.accentColor).frame(width: geo.size.width * ratio)
                }
        }
        .frame(height: 3)
        .padding(.horizontal, 18)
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
        .padding(.top, 14)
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

    private var footer: some View {
        HStack {
            Spacer()
            Button("완료 항목 지우기") {
                withAnimation(.snappy(duration: 0.2)) { store.clearDone() }
            }
            .buttonStyle(.plain)
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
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
