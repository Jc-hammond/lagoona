import LagoonaKit
import SwiftUI

@main
struct LagoonaApp: App {
    @State private var app: AppModel
    @State private var router: Router
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let store: Store = arguments.contains("-uiTesting") ? MemoryStore() : FileStore()
        let app = AppModel(store: store)
        if arguments.contains("-skipIntro") { app.updateSettings { $0.introSeen = true } }
        _app = State(initialValue: app)
        _router = State(initialValue: Router(app: app))
    }

    var body: some Scene {
        WindowGroup {
            RootView(app: app, router: router)
                .task { await app.prepareSupply() }
        }
        .onChange(of: scenePhase) { _, phase in
            app.setAppActive(phase == .active)
        }
    }
}
