import SwiftUI

struct TodoRow: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem
    /// 이 행의 제목을 수정 중이면 그 내용. 아니면 nil.
    let editText: Binding<String>?
    let focus: FocusState<TodoField?>.Binding
    let onEdit: () -> Void

    @State private var toggleCount = 0
    @ScaledMetric(relativeTo: .body) private var scaledCircle: CGFloat = 22
    /// 글자 baseline 에서 첫 줄 가운데까지의 높이. 여러 줄 제목에서도 체크 원을 첫 줄에 맞춘다.
    @ScaledMetric(relativeTo: .body) private var firstLineCenter: CGFloat = 6

    /// 원은 44pt 터치 영역 안에 머문다. 끝까지 키우면 제목에 붙고 제목이 쓸 폭을 뺏는다.
    private var circleSize: CGFloat { min(scaledCircle, 36) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            checkButton
            title
        }
        .frame(minHeight: 44)
        // VoiceOver 는 행 하나를 한 번에 읽고, 두 번 탭하면 체크한다. 삭제는 swipeActions 가 동작 목록에 넣어 준다.
        .accessibilityElement(children: editText == nil ? .ignore : .contain)
        .accessibilityLabel(item.title)
        .accessibilityValue(item.done ? "완료" : "미완료")
        .accessibilityAddTraits(editText == nil ? .isButton : [])
        .accessibilityAction(.default, toggle)
        .accessibilityAction(named: "수정", onEdit)
        .accessibilityAction(named: "위로 이동") { move(by: -1) }
        .accessibilityAction(named: "아래로 이동") { move(by: 1) }
        .sensoryFeedback(.impact(weight: .light), trigger: toggleCount)
    }

    private var checkButton: some View {
        Button(action: toggle) {
            ZStack {
                Circle()
                    .strokeBorder(item.done ? Color.accentColor : Color.secondary, lineWidth: 1.5)
                if item.done {
                    Circle().fill(Color.accentColor)
                    Image(systemName: "checkmark")
                        .font(.system(size: circleSize * 0.5, weight: .heavy))
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: circleSize, height: circleSize)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .alignmentGuide(.firstTextBaseline) { [firstLineCenter] in $0[VerticalAlignment.center] + firstLineCenter }
    }

    @ViewBuilder
    private var title: some View {
        if let editText {
            TextField("제목", text: editText)
                .focused(focus, equals: .title(item.id))
                .padding(.vertical, 11)
        } else {
            Button(action: onEdit) {
                Text(item.title)
                    .strikethrough(item.done, color: .secondary)
                    .foregroundStyle(item.done ? .secondary : .primary)
                    .multilineTextAlignment(.leading)
                    .padding(.vertical, 11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func toggle() {
        toggleCount += 1
        withAnimation(.spring(duration: 0.25, bounce: 0.3)) { store.toggle(item.id) }
    }

    private func move(by step: Int) {
        guard let from = store.items.firstIndex(where: { $0.id == item.id }),
              store.items.indices.contains(from + step) else { return }
        withAnimation(.snappy(duration: 0.2)) {
            store.move(from: IndexSet(integer: from), to: step > 0 ? from + step + 1 : from + step)
        }
    }
}
