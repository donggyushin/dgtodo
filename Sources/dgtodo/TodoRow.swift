import AppKit
import SwiftUI

struct TodoRow: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem

    @State private var hovering = false
    @State private var editing = false
    @State private var editText = ""
    @State private var escMonitor: Any?
    @FocusState private var editFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            checkButton
            // 체크 버튼을 뺀 나머지 행 전체가 더블클릭 수정 영역이다.
            HStack(spacing: 4) {
                title
                Spacer(minLength: 4)
                if hovering && !editing { deleteButton }
            }
            .contentShape(Rectangle())
            // onTapGesture 는 List 의 드래그 시작을 막으므로 동시 제스처로 붙인다.
            .simultaneousGesture(TapGesture(count: 2).onEnded { if !editing { beginEdit() } })
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color.primary.opacity(editing ? 0.07 : hovering ? 0.05 : 0))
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

    private func beginEdit() {
        editText = item.title
        editing = true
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
        editing = false
        removeEscMonitor()
        store.rename(item.id, to: editText)
    }

    /// Esc: 바꾼 글을 버리고 원래 제목으로 돌아간다. editing 을 먼저 내려 포커스 해제 시 commit 이 안 돌게 한다.
    private func cancelEdit() {
        guard editing else { return }
        editing = false
        removeEscMonitor()
        editText = item.title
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
