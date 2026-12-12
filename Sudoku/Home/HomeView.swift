import LagoonaKit
import SwiftUI

struct HomeView: View {
    let app: AppModel

    @Environment(Router.self) private var router
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var typeSize
    let zoom: Namespace.ID

    private var stacked: Bool { typeSize >= .xxLarge }
    private var firstGame: Bool {
        !app.hasGameInProgress && app.records.isEmpty && app.dailyStatus(app.today) == .today
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                if firstGame {
                    Button { router.requestStart(.easy) } label: {
                        Label("Start Easy", systemImage: "play.fill").font(.headline).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent).controlSize(.large)
                    .tint(palette.accent).foregroundStyle(palette.onAccent)
                    .padding(.top, 14)
                }
                hero.padding(.top, 16)
                newGame.padding(.top, 22)
                if app.hasGameInProgress { dailyStrip.padding(.top, 12) } else { pastDailies.padding(.top, 12) }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(palette.ground.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .foregroundStyle(palette.ink)
        .task(id: app.today) {
            await app.prepareDaily(for: app.today)
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(typeSize.isAccessibilitySize ? app.today.shortLabel : app.today.longLabel).font(.subheadline.weight(.bold)).foregroundStyle(palette.ink2)
                Text("Lagoona\(Text(".").foregroundStyle(palette.accent))")
                    .displayFont(36)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer()
            Button("New game", systemImage: "plus") { router.showNewGame = true }
                .labelStyle(.iconOnly)
                .font(.system(size: 18, weight: .bold))
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .matchedTransitionSource(id: "newGame", in: zoom)
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var hero: some View {
        if app.hasGameInProgress, let game = app.regularGame {
            heroBoard(values: (0..<81).map { game.cell($0).value }, givens: game.puzzle.givens) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 0) {
                        Text(game.difficulty.name).font(.headline)
                        if app.settings.options.showsTimer {
                            Text(" · " + formatElapsed(game.elapsed)).font(.digit(16, weight: .semibold))
                        }
                    }
                    ProgressView(value: game.progress).tint(palette.user)
                }
                if !stacked { Spacer(minLength: 12) }
                Button { router.continueGame() } label: {
                    Label("Continue", systemImage: "play.fill").font(.headline)
                }
                .buttonStyle(.glassProminent).controlSize(.large).tint(palette.accent).foregroundStyle(palette.onAccent)
            }
        } else {
            let today = app.today
            let difficulty = DailyChallenges.difficulty(for: today)
            let puzzle = app.cachedDailyPuzzle(for: today)
            let previewValues = app.dailyPreviewValues(for: today) ?? Array(repeating: 0, count: 81)
            let status = app.dailyStatus(today)
            let solve = app.dailySolve(today)
            heroBoard(values: previewValues, givens: puzzle?.givens ?? Board()) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TODAY'S DAILY").labelFont().foregroundStyle(palette.accentText)
                    Group {
                        if let solve {
                            Text("\(difficulty.name) · Solved in \(formatElapsed(solve.elapsed))")
                        } else if status == .started {
                            Text("\(difficulty.name) · In progress")
                        } else {
                            Text("\(difficulty.name) · \(today.shortLabel)")
                        }
                    }
                    .font(.headline).lineLimit(stacked ? nil : 1).minimumScaleFactor(0.8)
                }
                if !stacked { Spacer(minLength: 12) }
                Button { router.openDaily(today, fromTab: .play) } label: {
                    let buttonTitle = solve != nil ? "View" : status == .started ? "Continue" : "Play"
                    let buttonIcon = solve != nil ? "checkmark" : "play.fill"
                    Label(buttonTitle, systemImage: buttonIcon).font(.headline)
                }
                .buttonStyle(.glassProminent).controlSize(.large).tint(palette.accent).foregroundStyle(palette.onAccent)
                .accessibilityLabel(solve != nil ? "View today's solved daily" : status == .started ? "Continue today's daily" : "Play today's daily")
            }
        }
    }

    /// The board is content; the bar floating over it is glass.
    private func heroBoard<Bar: View>(values: [Int], givens: Board, @ViewBuilder bar: () -> Bar) -> some View {
        VStack(spacing: stacked ? 12 : -6) {
            if !typeSize.isAccessibilitySize {
                MiniBoard(values: values, givens: givens)
                    .background {
                        RoundedRectangle(cornerRadius: BoardShape.outerRadius, style: .continuous)
                            .fill(palette.surface)
                            .shadow(color: palette.ink.opacity(0.12), radius: 20, y: 14)
                    }
            }
            let layout = stacked ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 0))
            layout { bar() }
                .padding(.leading, stacked ? 12 : 20).padding(.trailing, 10)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 68)
                .glassEffect(.regular, in: .rect(cornerRadius: stacked ? 24 : 38))
                .padding(.horizontal, stacked ? 0 : 14)
        }
        .matchedTransitionSource(id: "homeBoard", in: zoom)
    }

    private var newGame: some View {
        VStack(alignment: .leading, spacing: 12) {
            let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            layout {
                Text(firstGame ? "More challenges" : "New game").displayFont(20, weight: .semibold)
                if !stacked { Spacer() }
                Button("More options") { router.showNewGame = true }
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(palette.accentText)
            }
            let levels: [Difficulty] = firstGame ? [.medium, .hard, .expert] : [.easy, .medium, .hard, .expert]
            let count = typeSize.isAccessibilitySize ? 1 : stacked ? 2 : levels.count
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: count), spacing: 8) {
                ForEach(levels, id: \.self) { level in
                    Button { router.requestStart(level) } label: {
                        VStack(spacing: 8) {
                            Text(level.name).font(.subheadline.weight(.heavy))
                            DifficultyPips(level: level, count: 4)
                        }
                        .frame(maxWidth: .infinity, minHeight: 66)
                        .background(palette.surface, in: .rect(cornerRadius: 20))
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel("Start \(level.name)")
                }
            }
        }
    }

    private var dailyStrip: some View {
        let status = app.dailyStatus(app.today)
        return Button { router.openDaily(app.today, fromTab: .play) } label: {
            HStack(spacing: 14) {
                VStack(spacing: 0) {
                    Text(app.today.date.formatted(Date.FormatStyle(timeZone: TimeZone(identifier: "UTC")!).month(.abbreviated)).uppercased())
                        .font(.system(size: 9, weight: .heavy))
                    Text("\(app.today.day)").font(.digit(21, weight: .bold))
                }
                .foregroundStyle(palette.onAccent)
                .frame(width: 48, height: 48)
                .background(palette.accent, in: .rect(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text(status == .started ? "Continue today’s daily" : status == .solved ? "View daily result" : "Daily challenge").font(.headline).foregroundStyle(.white)
                    Text("\(DailyChallenges.difficulty(for: app.today).name) · a new puzzle every day")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.white)
            }
            .padding(.leading, 12).padding(.trailing, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 72)
            .background(palette.isDark ? palette.surface : palette.ink, in: .rect(cornerRadius: 22))
        }
        .buttonStyle(PressScaleStyle())
    }

    private var pastDailies: some View {
        Button { router.tab = .daily } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar").font(.system(size: 18, weight: .semibold))
                Text("Browse dailies").font(.headline)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(palette.boxLine)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 60)
            .background(reduceTransparency ? palette.surface : palette.surface.opacity(0.6), in: .rect(cornerRadius: 20))
            .overlay {
                if reduceTransparency {
                    RoundedRectangle(cornerRadius: 20).strokeBorder(palette.cellLine, lineWidth: 1)
                }
            }
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct DifficultyPips: View {
    let level: Difficulty
    var count = 5
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<count, id: \.self) { i in
                Capsule().fill(i <= level.rawValue ? palette.accent : palette.cellLine).frame(width: 6, height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}
