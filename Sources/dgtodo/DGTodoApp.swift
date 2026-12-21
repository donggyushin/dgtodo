import AppKit
import SwiftUI

@main
struct DGTodoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store = TodoStore()

    var body: some Scene {
        Window("dgtodo", id: "main") {
            ContentView()
                .environment(store)
                .frame(minWidth: 260, minHeight: 300)
        }
        .defaultSize(width: 320, height: 460)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("할 일") {
                Button("완료 항목 지우기") {
                    withAnimation(.snappy(duration: 0.2)) { store.clearDone() }
                }
                    .keyboardShortcut(.delete, modifiers: [.command, .shift])
                    .disabled(store.doneCount == 0)
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // .app 번들 없이 swift run 으로 띄워도 Dock·메뉴 막대가 붙도록 한다.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
