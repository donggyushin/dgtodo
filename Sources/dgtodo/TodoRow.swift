import SwiftUI

struct TodoRow: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem

    @State private var hovering = false
    @State private var editing = false
    @State private var editText = ""
    @FocusState private var editFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            checkButton
            title
            Spacer(minLength: 4)
            if hovering && !editing {
                Button {
                    withAnimation(.snappy(duration: 0.2)) { store.delete(item.id) }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.tertiary)
                        .frame(width: 18, height: 18)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("삭제")
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(hovering ? Color.primary.opacity(0.05) : .clear)
        )
        .contentShape(Rectangle())
        .onHover { h in withAnimation(.easeOut(duration: 0.12)) { hovering = h } }
        .contextMenu {
            Button(item.done ? "미완료로 표시" : "완료로 표시") { toggle() }
            Button("수정") { beginEdit() }
            Divider()
            Button("삭제", role: .destructive) {
                withAnimation(.snappy(duration: 0.2)) { store.delete(item.id) }
            }
        }
    }

    private var checkButton: some View {
        Button(action: toggle) {
            ZStack {
                Circle()
                    .strokeBorder(item.done ? Color.accentColor : Color.secondary.opacity(0.5), lineWidth: 1.3)
                if item.done {
                    Circle().fill(Color.accentColor)
                    Image(systemName: "checkmark")
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: 16, height: 16)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var title: some View {
        if editing {
            TextField("", text: $editText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($editFocused)
                .onSubmit(commitEdit)
                .onExitCommand { editing = false }
                .onChange(of: editFocused) { _, focused in if !focused { commitEdit() } }
        } else {
            Text(item.title)
                .font(.system(size: 13))
                .strikethrough(item.done, color: .secondary)
                .foregroundStyle(item.done ? .secondary : .primary)
                .opacity(item.done ? 0.6 : 1)
                .lineLimit(2)
                .onTapGesture(count: 2, perform: beginEdit)
        }
    }

    private func toggle() {
        withAnimation(.spring(duration: 0.25, bounce: 0.3)) { store.toggle(item.id) }
    }

    private func beginEdit() {
        editText = item.title
        editing = true
        DispatchQueue.main.async { editFocused = true }
    }

    private func commitEdit() {
        guard editing else { return }
        store.rename(item.id, to: editText)
        editing = false
    }
}
