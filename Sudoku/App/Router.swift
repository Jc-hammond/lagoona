import LagoonaKit
import SwiftUI

enum AppTab: Hashable { case play, daily, stats, settings }

enum Route: Hashable {
    case regular
    case daily(DayKey)
}

/// Navigation state shared by every screen.
@MainActor
@Observable
final class Router {
    var tab: AppTab = .play
    var playPath: [Route] = []
    var dailyPath: [Route] = []
    var showNewGame = false
    /// Set when a new game would replace one in progress; the root asks to confirm.
    var pendingStart: Difficulty?
    /// Set while a puzzle is being generated because none was ready.
    var generating: Difficulty?

    let app: AppModel

    init(app: AppModel) {
        self.app = app
    }

    /// Starts a regular game, asking first if one is in progress.
    func requestStart(_ difficulty: Difficulty) {
        if app.hasGameInProgress {
            pendingStart = difficulty
        } else {
            start(difficulty)
        }
    }

    func confirmPendingStart() {
        guard let difficulty = pendingStart else { return }
        pendingStart = nil
        start(difficulty)
    }

    private func start(_ difficulty: Difficulty) {
        guard generating == nil else { return }
        if !app.isReady(difficulty) { generating = difficulty }
        Task {
            await app.startGameWhenReady(difficulty)
            generating = nil
            await dismissNewGameSheet()
            show(.regular, on: .play)
        }
    }

    func continueGame() {
        show(.regular, on: .play)
    }

    func openDaily(_ day: DayKey, fromTab tab: AppTab) {
        guard app.openDaily(day) != nil else { return }
        show(.daily(day), on: tab == .daily ? .daily : .play)
    }

    /// Pushing while a sheet is still animating away can be dropped by SwiftUI, so close
    /// the sheet and wait for it to finish first.
    private func dismissNewGameSheet() async {
        guard showNewGame else { return }
        showNewGame = false
        try? await Task.sleep(for: .milliseconds(450))
    }

    /// Opens `route` as the only screen on `tab`'s stack. If the path already says so
    /// (a push that never appeared), reset it first so the push always happens.
    private func show(_ route: Route, on tab: AppTab) {
        self.tab = tab
        let target = [route]
        let current = tab == .daily ? dailyPath : playPath
        guard current == target else { setPath(target, on: tab); return }
        setPath([], on: tab)
        Task { @MainActor in
            await Task.yield()
            self.setPath(target, on: tab)
        }
    }

    private func setPath(_ path: [Route], on tab: AppTab) {
        if tab == .daily { dailyPath = path } else { playPath = path }
    }

    /// From the results screen: back to Home with the New game sheet open.
    func nextPuzzle() {
        playPath = []
        dailyPath = []
        tab = .play
        showNewGame = true
    }

    func goHome() {
        playPath = []
        dailyPath = []
        tab = .play
    }
}
