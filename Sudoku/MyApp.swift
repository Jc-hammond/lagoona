import Combine
import LagoonaKit
import SwiftUI
import UIKit

@main
struct LagoonaApp: App {
    @State private var app: AppModel
    @State private var router: Router
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let store: Store
        #if DEBUG
        if arguments.contains("-uiTesting"),
           let run = ProcessInfo.processInfo.environment["LAGOONA_SAVE_TEST"].flatMap(UUID.init(uuidString:)) {
            let directory = FileManager.default.temporaryDirectory.appending(path: run.uuidString)
            store = FileStore(directory: directory)
        } else {
            store = arguments.contains("-uiTesting") ? MemoryStore() : FileStore()
        }
        #else
        store = FileStore()
        #endif
        let app = AppModel(store: store)
        #if DEBUG
        if arguments.contains("-skipIntro") { app.updateSettings { $0.introSeen = true } }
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

    private var dayChanges: some Publisher<Notification, Never> {
        NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
            .merge(with: NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification))
            .receive(on: RunLoop.main)
    }

    var body: some Scene {
        WindowGroup {
            RootView(app: app, router: router)
                .task {
                    #if DEBUG
                    // UI tests launch with an empty MemoryStore/temp store; skip eager background
                    // generation across all five difficulties (especially Hard/Expert/Master in -Onone)
                    // so XCUITest idle waits aren't starved on CI runners. Started games still generate
                    // on demand through AppModel.startGameWhenReady(_:).
                    if ProcessInfo.processInfo.arguments.contains("-uiTesting") { return }
                    #endif
                    await app.prepareSupply()
                }
                // Midnight, a time zone change or a clock change: Home and Daily follow the new day.
                .onReceive(dayChanges) { _ in app.refreshDay() }
        }
        .onChange(of: scenePhase) { _, phase in
            app.setAppActive(phase == .active)
        }
    }
}
