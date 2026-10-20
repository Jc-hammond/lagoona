import LagoonaKit
import SwiftUI

struct RootView: View {
    let app: AppModel
    @Bindable var router: Router

    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var zoom

    private var palette: Palette {
        let dark: Bool = switch app.settings.effectiveAppearance {
        case .system: systemScheme == .dark
        case .light: false
        case .dark: true
        }
        return Palette.of(app.settings.theme, dark: dark)
    }

    private var forcedScheme: ColorScheme? {
        switch app.settings.effectiveAppearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var body: some View {
        TabView(selection: $router.tab) {
            Tab("Play", systemImage: "square.grid.3x3", value: AppTab.play) {
                NavigationStack(path: $router.playPath) {
                    HomeView(app: app, zoom: zoom).navigationDestination(for: Route.self, destination: destination)
                }
            }
            Tab("Daily", systemImage: "calendar", value: AppTab.daily) {
                NavigationStack(path: $router.dailyPath) {
                    DailyView(app: app).navigationDestination(for: Route.self, destination: destination)
                }
            }
            Tab("Stats", systemImage: "chart.bar", value: AppTab.stats) {
                NavigationStack { StatsView(app: app) }
            }
            Tab("Settings", systemImage: "slider.horizontal.3", value: AppTab.settings) {
                NavigationStack { SettingsView(app: app) }
            }
        }
        .overlay {
            if let level = router.generating {
                Label("Making a fresh \(level.name) puzzle…", systemImage: "sparkles")
                    .font(.headline)
                    .padding(.horizontal, 20).frame(height: 52)
                    .glassEffect(.regular, in: .capsule)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .animation(.snappy, value: router.generating)
        .tabViewStyle(.sidebarAdaptable)
        .tabBarMinimizeBehavior(.onScrollDown)
        .tint(palette.accentText)
        .environment(\.palette, palette)
        .environment(router)
        .preferredColorScheme(forcedScheme)
        .sheet(isPresented: $router.showNewGame) {
            NewGameSheet(app: app)
                .environment(\.palette, palette)
                .environment(router)
                .navigationTransition(.zoom(sourceID: "newGame", in: zoom))
        }
        // While the New game sheet is up, the sheet shows this instead.
        .startConfirmation(router: router, app: app, active: !router.showNewGame)
        .fullScreenCover(isPresented: Binding(
            get: { !app.settings.introSeen },
            set: { _ in }
        )) {
            IntroView { app.updateSettings { $0.introSeen = true } }.environment(\.palette, palette)
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .regular:
            if let game = app.regularGame {
                GameView(game: game, app: app).navigationTransition(.zoom(sourceID: "homeBoard", in: zoom))
            }
        case let .daily(day):
            if let game = app.openDailyGame, game.state.kind == .daily(day.key) {
                GameView(game: game, app: app).navigationTransition(.zoom(sourceID: "homeBoard", in: zoom))
            }
        }
    }
}

/// "Start a new game?" when one is in progress. Attached to whichever screen is on top,
/// since an alert can't appear from a view hidden under a sheet.
struct StartConfirmation: ViewModifier {
    @Bindable var router: Router
    let app: AppModel
    let active: Bool

    func body(content: Content) -> some View {
        content.alert("Start a new game?", isPresented: Binding(
            get: { active && router.pendingStart != nil },
            set: { if !$0 { router.pendingStart = nil } }
        )) {
            Button("Start new game", role: .destructive) { router.confirmPendingStart() }
            Button("Keep playing", role: .cancel) { router.pendingStart = nil }
        } message: {
            if let game = app.regularGame {
                Text("Your \(game.difficulty.name) game in progress will end.")
            }
        }
    }
}

extension View {
    func startConfirmation(router: Router, app: AppModel, active: Bool) -> some View {
        modifier(StartConfirmation(router: router, app: app, active: active))
    }
}
