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
            showNewGame = false
            tab = .play
            playPath = [.regular]
        }
    }

    func continueGame() {
        tab = .play
        playPath = [.regular]
    }

    func openDaily(_ day: DayKey, fromTab tab: AppTab) {
        guard app.openDaily(day) != nil else { return }
        if tab == .daily { dailyPath = [.daily(day)] } else { self.tab = .play; playPath = [.daily(day)] }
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
