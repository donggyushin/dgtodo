import SwiftUI

/// 화면 아래 입력 줄. 한 손으로 닿고, 키보드가 올라오면 그 위에 붙는다.
struct AddBar: View {
    @Environment(TodoStore.self) private var store
    let focus: FocusState<TodoField?>.Binding
    /// 항목을 하나 더한 뒤 불린다.
    let onAdd: () -> Void

    @State private var draft = ""

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "plus")
                .font(.body.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            // 한 줄 입력창은 Return 마다 포커스를 놓아 키보드가 내려갔다 올라온다.
            // 여러 줄 입력창은 포커스를 지키므로, 들어온 줄바꿈을 Return 으로 받는다.
            TextField("할 일 추가", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .focused(focus, equals: .add)
                .padding(.vertical, 12)
                .onChange(of: draft) { _, text in if text.contains(where: \.isNewline) { submit() } }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture { focus.wrappedValue = .add }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    /// Return: 적은 글이 있으면 더하고 키보드를 둔 채 다음 글을 받는다. 비어 있으면 키보드를 내린다.
    private func submit() {
        // 여러 줄을 붙여 넣어도 한 항목으로 만든다.
        let title = draft.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        draft = ""
        guard !title.isEmpty else {
            focus.wrappedValue = nil
            return
        }
        withAnimation(.snappy(duration: 0.2)) { store.add(title) }
        onAdd()
    }
}
