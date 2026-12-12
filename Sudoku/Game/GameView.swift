import LagoonaKit
import SwiftUI

/// One game, regular or daily.
struct GameView: View {
    let game: GameModel
    let app: AppModel

    private enum ResultsDismissAction { case home, nextPuzzle }

    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(Router.self) private var router
    @State private var showSettings = false
    @State private var showHowTo = false
    @State private var confirmRestart = false
    @State private var showResults = false
    @State private var resultsDismissAction: ResultsDismissAction?
    @State private var resultsTask: Task<Void, Never>?
    @State private var confetti = 0
    /// The game was already won when this screen opened: show its summary, not the keypad.
    @State private var openedSolved = false
    @FocusState private var focused: Bool
    @Namespace private var glass
    @Namespace private var zoom

    var body: some View {
        GeometryReader { proxy in
            let landscape = sizeClass == .regular && proxy.size.width > proxy.size.height
            Group {
                if landscape {
                    HStack(alignment: .center, spacing: 28) {
                        VStack(spacing: 14) { statsRow; board }
                            .frame(maxWidth: min(proxy.size.height - 60, proxy.size.width * 0.6))
                        controls(layout: .pad).frame(maxWidth: 380)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 14) {
                        Spacer(minLength: 0)
                        statsRow.frame(maxWidth: sizeClass == .regular ? 640 : .infinity)
                        board.frame(maxWidth: sizeClass == .regular ? 640 : .infinity)
                        Spacer(minLength: 0)
                        controls(layout: .row).frame(maxWidth: sizeClass == .regular ? 640 : .infinity)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, landscape ? 32 : 12)
            .padding(.bottom, 8)
        }
        .background(palette.ground.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .toolbarVisibility(.hidden, for: .tabBar)
        .tint(palette.ink)
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onAppear {
            focused = true
            game.setOnScreen(true)
            openedSolved = game.status == .won
        }
        .onChange(of: game.status) {
            if game.status != .won {
                openedSolved = false
                resultsTask?.cancel()
                resultsTask = nil
            }
        }
        .onDisappear {
            resultsTask?.cancel()
            resultsTask = nil
            game.setOnScreen(false)
        }
        .onKeyPress(phases: .down, action: handleKey)
        .background { undoShortcut }
        .onChange(of: game.feedbackSequence) {
            Haptics.play(game.lastFeedback, enabled: app.settings.haptics)
            Announcements.post(game.lastFeedback, game: game)
            if game.lastFeedback.contains(.solved) {
                if !reduceMotion { confetti += 1 }
                resultsTask?.cancel()
                resultsTask = Task {
                    try? await Task.sleep(for: .seconds(reduceMotion ? 0.35 : 1.0))
                    guard !Task.isCancelled, game.status == .won else { return }
                    showResults = app.lastResult?.puzzle.givens == game.puzzle.givens
                }
            }
        }
        .onChange(of: anySheet) { game.setSheetPresented(anySheet) }
        .sheet(isPresented: $showSettings) {
            GameSettingsSheet(app: app).presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showHowTo) { IntroView(isReplay: true) { showHowTo = false } }
        .confirmationDialog("Restart this puzzle?", isPresented: $confirmRestart, titleVisibility: .visible) {
            Button("Restart", role: .destructive) { game.restart() }
        } message: {
            Text("The board, timer, mistakes and hints start over. Same puzzle.")
        }
        .fullScreenCover(isPresented: $showResults, onDismiss: handleResultsDismiss) {
            if let result = app.lastResult {
                ResultsView(
                    result: result,
                    app: app,
                    onHome: {
                        resultsDismissAction = .home
                        showResults = false
                    },
                    onNextPuzzle: {
                        resultsDismissAction = .nextPuzzle
                        showResults = false
                    }
                )
                .navigationTransition(.zoom(sourceID: "board", in: zoom))
            }
        }
    }

    private func handleResultsDismiss() {
        let action = resultsDismissAction
        resultsDismissAction = nil
        switch action {
        case .home:
            dismiss()
            router.goHome()
        case .nextPuzzle:
            dismiss()
            router.nextPuzzle()
        case nil:
            break
        }
    }

    private var anySheet: Bool { showSettings || showHowTo || confirmRestart || showResults }

    // MARK: Pieces

    private var title: String {
        if case let .daily(key) = game.state.kind, let day = DayKey(key: key) {
            return "Daily · " + day.shortLabel
        }
        return game.difficulty.name
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            VStack(spacing: 0) {
                Text(title).displayFont(17, weight: .semibold)
                if case .daily = game.state.kind {
                    Text(game.difficulty.name).font(.caption.weight(.semibold)).foregroundStyle(palette.ink2)
                }
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                game.status == .paused ? game.resume() : game.pause()
            } label: {
                Image(systemName: game.status == .paused ? "play.fill" : "pause.fill")
            }
            .accessibilityLabel(game.status == .paused ? "Resume" : "Pause")
            .keyboardShortcut(.space, modifiers: [])
            .disabled(game.state.isFinished)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Restart puzzle", systemImage: "arrow.counterclockwise") { confirmRestart = true }
                Button {
                    game.fillAllNotes()
                } label: {
                    Label("Fill in all notes", systemImage: "pencil.and.list.clipboard")
                    Text(game.canFillAllNotes ? "Pencils every candidate. Not a hint." : "Available on Hard and above")
                }
                .disabled(!game.canFillAllNotes || game.status != .playing)
                Toggle("Quiet mode", isOn: Binding(
                    get: { app.settings.options.quietMode },
                    set: { value in app.updateSettings { $0.options.quietMode = value } }
                ))
                Button(
                    app.settings.options.showsTimer ? "Hide timer" : "Show timer",
                    systemImage: app.settings.options.showsTimer ? "eye.slash" : "eye"
                ) {
                    app.updateSettings { $0.options.showTimer.toggle() }
                }
                .disabled(app.settings.options.quietMode)
                Button("How to play", systemImage: "questionmark.circle") { showHowTo = true }
                Button("Game settings", systemImage: "slider.horizontal.3") { showSettings = true }
            } label: {
                Image(systemName: "ellipsis")
            }
            .accessibilityLabel("More options")
        }
    }

    @ViewBuilder
    private var statsRow: some View {
        if app.settings.options.quietMode {
            HStack {
                Text("Quiet mode").font(.headline)
                Spacer()
                Text("\(Int((game.progress * 100).rounded()))%")
                    .font(.headline.monospacedDigit())
                    .accessibilityLabel("\(Int((game.progress * 100).rounded())) percent filled")
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(palette.ink2)
            .padding(.horizontal, 8)
        } else {
            standardStats
        }
    }

    private var standardStats: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("MISTAKES").labelFont().foregroundStyle(palette.ink2)
                if game.isMistakeLimitActive {
                    HStack(spacing: 5) {
                        ForEach(0..<GameState.mistakeLimit, id: \.self) { m in
                            Capsule()
                                .fill(m < game.mistakes ? palette.error : palette.boxLine.opacity(0.6))
                                .frame(width: 18, height: 6)
                                .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.3, dampingFraction: 0.5), value: game.mistakes)
                        }
                    }
                    .frame(height: 20)
                    .accessibilityElement()
                    .accessibilityLabel("\(game.mistakes) of \(GameState.mistakeLimit) mistakes")
                } else {
                    Text(app.settings.options.checksImmediately ? "\(game.mistakes)" : "Hidden").font(.digit(17, weight: .semibold))
                }
            }
            Spacer()
            VStack(spacing: 3) {
                Text("PROGRESS").labelFont().foregroundStyle(palette.ink2)
                Text("\(Int((game.progress * 100).rounded()))%")
                    .font(.digit(17, weight: .semibold))
                    .contentTransition(.numericText())
                    .animation(reduceMotion ? nil : .default, value: game.progress)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text("TIME").labelFont().foregroundStyle(palette.ink2)
                if app.settings.options.showsTimer {
                    if game.isTimerRunning {
                        TimelineView(.periodic(from: .now, by: 1)) { _ in
                            Text(formatElapsed(game.elapsed)).font(.digit(17, weight: .semibold))
                        }
                    } else {
                        Text(formatElapsed(game.elapsed)).font(.digit(17, weight: .semibold))
                    }
                } else {
                    Image(systemName: "eye.slash").font(.system(size: 15, weight: .semibold)).frame(height: 22)
                        .accessibilityLabel("Timer hidden")
                }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .foregroundStyle(palette.ink)
        .padding(.horizontal, 8)
    }

    private var board: some View {
        BoardView(game: game, isInteractive: game.status == .playing)
            .blur(radius: game.status == .paused ? 14 : 0)
            .accessibilityHidden(game.status == .paused)
            .animation(.easeOut(duration: 0.32), value: game.status)
            .overlay { ConfettiView(trigger: confetti).allowsHitTesting(false) }
            .matchedTransitionSource(id: "board", in: zoom)
    }

    /// One glass shape that grows into the pause or lost panel.
    private func controls(layout: DockView.Layout) -> some View {
        GlassEffectContainer {
            Group {
                switch game.status {
                case .paused: pausedPanel
                case .lost: lostPanel
                case .won where openedSolved: solvedPanel
                case .playing, .won: DockView(game: game, layout: layout)
                }
            }
            .frame(maxWidth: .infinity)
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 40))
            .glassEffectID("dock", in: glass)
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.8), value: game.status)
    }

    private var pausedPanel: some View {
        VStack(spacing: 10) {
            Text("PAUSED").labelFont().foregroundStyle(palette.ink2)
            if app.settings.options.showsTimer {
                Text(formatElapsed(game.elapsed)).font(.digit(44, weight: .bold))
            }
            Text("The board is hidden so the clock stays honest.").font(.subheadline.weight(.semibold)).foregroundStyle(palette.ink2)
            Button { game.resume() } label: { Text("Resume").font(.headline).frame(maxWidth: .infinity) }
                .buttonStyle(.glassProminent).controlSize(.large).tint(palette.accent)
                .foregroundStyle(palette.onAccent)
        }
        .padding(24)
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }

    private var lostPanel: some View {
        VStack(spacing: 10) {
            Text("THREE STRIKES").labelFont().foregroundStyle(palette.ink2)
            Text("So close — \(Int((game.progress * 100).rounded()))%").displayFont(28)
            if game.canUseSecondChance {
                Button { game.useSecondChance() } label: { Text("Second chance").font(.headline).frame(maxWidth: .infinity) }
                    .buttonStyle(.glassProminent).controlSize(.large).tint(palette.accent)
                    .foregroundStyle(palette.onAccent)
            } else {
                Text("Second chance already used this game.").font(.subheadline.weight(.semibold)).foregroundStyle(palette.ink2)
            }
            Button("Start over") { game.restart() }
                .buttonStyle(.glass).controlSize(.large)
        }
        .padding(24)
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }

    /// Time, mistakes and hints of the solve that counts (a daily's first), else this game's.
    private var solvedSummary: (elapsed: TimeInterval, mistakes: Int, hints: Int) {
        if case let .daily(key) = game.state.kind, let day = DayKey(key: key), let solve = app.dailySolve(day) {
            return (solve.elapsed, solve.mistakes, solve.hintsUsed)
        }
        return (game.elapsed, game.mistakes, GameState.hintsPerGame - game.hintsLeft)
    }

    private var solvedPanel: some View {
        let summary = solvedSummary
        return VStack(spacing: 10) {
            Text("SOLVED").labelFont().foregroundStyle(palette.ink2)
            Text(formatElapsed(summary.elapsed)).font(.digit(44, weight: .bold))
                .accessibilityLabel("Time \(formatElapsed(summary.elapsed))")
            HStack(spacing: 28) {
                summaryStat("MISTAKES", summary.mistakes)
                summaryStat("HINTS", summary.hints)
            }
            Button { confirmRestart = true } label: { Text("Play again").font(.headline).frame(maxWidth: .infinity) }
                .buttonStyle(.glassProminent).controlSize(.large).tint(palette.accent)
                .foregroundStyle(palette.onAccent)
        }
        .padding(24)
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }

    private func summaryStat(_ label: String, _ value: Int) -> some View {
        VStack(spacing: 3) {
            Text(label).labelFont().foregroundStyle(palette.ink2)
            Text("\(value)").font(.digit(17, weight: .semibold))
        }
        .accessibilityElement(children: .combine)
    }

    private var undoShortcut: some View {
        Button("Undo") { game.undo() }
            .keyboardShortcut("z", modifiers: .command)
            .opacity(0)
            .accessibilityHidden(true)
    }

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        if let digit = Int(press.characters), (1...9).contains(digit) {
            game.place(digit); return .handled
        }
        switch press.key {
        case .upArrow: game.moveSelection(.up)
        case .downArrow: game.moveSelection(.down)
        case .leftArrow: game.moveSelection(.left)
        case .rightArrow: game.moveSelection(.right)
        case .delete, .deleteForward: game.erase()
        default: return .ignored
        }
        return .handled
    }
}

extension DayKey {
    /// "Oct 18"
    var shortLabel: String {
        date.formatted(Date.FormatStyle(timeZone: TimeZone(identifier: "UTC")!).month(.abbreviated).day())
    }
    /// "Sunday, October 18"
    var longLabel: String {
        date.formatted(Date.FormatStyle(date: .complete, time: .omitted, timeZone: TimeZone(identifier: "UTC")!).year(.omitted))
    }
}
