import AppKit
import SwiftUI

struct TodoRow: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem
    let selected: Bool
    @Binding var editingID: UUID?

    @State private var hovering = false
    @State private var editText = ""
    @State private var escMonitor: Any?
    /// 이번 수정을 이미 준비했는지. 수정 중 onChange(initial:) 이 다시 불려도 editText 를 덮지 않게 한다.
    @State private var editPrepared = false
    @FocusState private var editFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            checkButton
            title
            Spacer(minLength: 4)
            if hovering && !editing { deleteButton }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color.primary.opacity(editing ? 0.07 : (hovering || selected) ? 0.05 : 0))
        )
        .contentShape(Rectangle())
        .onHover { h in withAnimation(.easeOut(duration: 0.12)) { hovering = h } }
        .onChange(of: editing, initial: true) { was, on in
            if on {
                beginEdit()
            } else if was {
                editPrepared = false
                // 끝나는 경로(Enter·포커스 이동·다른 행 수정 시작)와 상관없이 여기서 한 번만 저장한다.
                // Esc 는 editText 를 원래 제목으로 되돌려 두므로 rename 이 아무것도 하지 않는다.
                removeEscMonitor()
                store.rename(item.id, to: editText)
            }
        }
        .onDisappear(perform: removeEscMonitor)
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

    private var deleteButton: some View {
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

    private var editing: Bool { editingID == item.id }

    @ViewBuilder
    private var title: some View {
        if editing {
            TextField("", text: $editText)
                .textFieldStyle(.plain)
                .focusEffectDisabled()
                .font(.system(size: 13))
                .focused($editFocused)
                .onSubmit(commitEdit)
                .onChange(of: editFocused) { _, focused in if !focused { commitEdit() } }
        } else {
            Text(item.title)
                .font(.system(size: 13))
                .strikethrough(item.done, color: .secondary)
                .foregroundStyle(item.done ? .secondary : .primary)
                .opacity(item.done ? 0.6 : 1)
                .lineLimit(2)
        }
    }

    private func toggle() {
        withAnimation(.spring(duration: 0.25, bounce: 0.3)) { store.toggle(item.id) }
    }

    /// editingID 가 이 항목으로 바뀌면 불린다.
    private func beginEdit() {
        guard !editPrepared else {
            // 행이 사라졌다 다시 붙으며 onDisappear 가 모니터를 뗐을 수 있다. 글은 그대로 두고 Esc 만 다시 잡는다.
            if escMonitor == nil { installEscMonitor() }
            return
        }
        editPrepared = true
        editText = item.title
        installEscMonitor()
        DispatchQueue.main.async {
            editFocused = true
            // 리스트 안 필드 에디터가 그리는 사각 배경을 끄고 행의 둥근 배경만 보이게 한다.
            DispatchQueue.main.async {
                if let editor = NSApp.keyWindow?.firstResponder as? NSTextView {
                    editor.drawsBackground = false
                    editor.backgroundColor = .clear
                }
            }
        }
    }

    private func commitEdit() {
        guard editing else { return }
        editingID = nil
    }

    /// Esc: 바꾼 글을 버리고 원래 제목으로 돌아간다. editText 를 먼저 되돌려 저장이 바뀐 글을 쓰지 않게 한다.
    private func cancelEdit() {
        guard editing else { return }
        editText = item.title
        editingID = nil
    }

    // 필드 에디터가 Esc(cancelOperation)를 먹어 .onExitCommand·.onKeyPress 가 불리지 않으므로 앱 수준에서 잡는다.
    private func installEscMonitor() {
        removeEscMonitor()
        escMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.keyCode == 53 else { return event }   // 53 = Esc
            // 한글 조합 중 Esc 는 조합 취소에 쓰이므로 그대로 넘긴다.
            if let editor = NSApp.keyWindow?.firstResponder as? NSTextView, editor.hasMarkedText() { return event }
            cancelEdit()
            return nil
        }
    }

    private func removeEscMonitor() {
        if let m = escMonitor { NSEvent.removeMonitor(m) }
        escMonitor = nil
    }
}
