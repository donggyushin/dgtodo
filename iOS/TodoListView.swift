import SwiftUI

/// 공용 TodoStore 가 iOS 에서 동작하는지 보이는 뼈대 화면.
struct TodoListView: View {
    @Environment(TodoStore.self) private var store
    @State private var draft = ""

    var body: some View {
        NavigationStack {
            List {
                TextField("할 일 추가", text: $draft)
                    .onSubmit {
                        store.add(draft)
                        draft = ""
                    }
                ForEach(store.items) { item in
                    Button {
                        store.toggle(item.id)
                    } label: {
                        Label(item.title, systemImage: item.done ? "checkmark.circle.fill" : "circle")
                    }
                }
                .onDelete { offsets in
                    for id in offsets.map({ store.items[$0].id }) { store.delete(id) }
                }
            }
            .navigationTitle("dgtodo")
        }
    }
}
