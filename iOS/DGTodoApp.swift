import SwiftUI

@main
struct DGTodoApp: App {
    @State private var store = TodoStore()

    var body: some Scene {
        WindowGroup {
            TodoListView()
                .environment(store)
        }
    }
}
