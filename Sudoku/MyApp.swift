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
        #if DEBUG
        if arguments.contains("-debugNearlySolved") {
            app.updateSettings { $0.introSeen = true }
            app.startGame(.easy).debugFill(leaving: 2)
        }
        if arguments.contains("-debugNearlySolvedDaily") {
            app.updateSettings { $0.introSeen = true }
            app.openDaily(app.today)?.debugFill(leaving: 2)
        }
        #endif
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
