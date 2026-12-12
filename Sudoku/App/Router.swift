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
    private var startAfterDismissal: Difficulty?
    private var incomingDay: DayKey?
    var linkError: String?
    private var opening = false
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
        guard !opening else { return }
        if showNewGame {
            startAfterDismissal = difficulty
            showNewGame = false
            return
        }
        opening = true
        if !app.isReady(difficulty) { generating = difficulty }
        Task {
            await app.startGameWhenReady(difficulty)
            finishOpening(.regular, on: .play)
        }
    }

    func didDismissPicker() {
        let request = startAfterDismissal
        startAfterDismissal = nil
        if incomingDay != nil { openIncomingDay() }
        else if let request { start(request) }
    }

    func continueGame() {
        guard !opening else { return }
        show(.regular, on: .play)
    }

    func receive(_ url: URL) {
        guard let day = DayKey(challengeURL: url) else {
            linkError = "This link doesn’t contain a valid Lagoona date."
            return
        }
        incomingDay = day
        pendingStart = nil
        if showNewGame {
            showNewGame = false
        } else {
            openIncomingDay()
        }
    }

    func openIncomingDay() {
        guard !opening, app.settings.introSeen, let day = incomingDay else { return }
        incomingDay = nil
        guard app.isDailyAvailable(day) else {
            linkError = day > app.today
                ? "This puzzle opens on " + day.key + " in your time zone."
                : "This date is before the first daily challenge."
            return
        }
        openDaily(day, fromTab: .daily)
    }

    func openDaily(_ day: DayKey, fromTab tab: AppTab) {
        guard !opening, app.isDailyAvailable(day) else { return }
        opening = true
        if app.cachedDailyPuzzle(for: day) == nil { generating = DailyChallenges.difficulty(for: day) }
        Task {
            await app.prepareDaily(for: day)
            guard app.openDaily(day) != nil else {
                generating = nil
                opening = false
                openIncomingDay()
                return
            }
            finishOpening(.daily(day), on: tab == .daily ? .daily : .play)
        }
    }

    private func finishOpening(_ route: Route, on tab: AppTab) {
        generating = nil
        opening = false
        if incomingDay != nil { openIncomingDay(); return }
        if tab == .daily { playPath = [] } else { dailyPath = [] }
        show(route, on: tab)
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
