import LagoonaKit
import SwiftUI

struct HomeView: View {
    let app: AppModel

    @Environment(Router.self) private var router
    @Environment(\.palette) private var palette
    let zoom: Namespace.ID

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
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
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(app.today.longLabel).font(.subheadline.weight(.bold)).foregroundStyle(palette.ink2)
                (Text("Lagoona") + Text(".").foregroundStyle(palette.accent))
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
                        Text("\(game.difficulty.name) · ").font(.headline)
                        TimelineView(.periodic(from: .now, by: 1)) { _ in
                            Text(formatElapsed(game.elapsed)).font(.digit(16, weight: .semibold))
                        }
                    }
                    ProgressView(value: game.progress).tint(palette.user)
                }
                Spacer(minLength: 12)
                Button { router.continueGame() } label: {
                    Label("Continue", systemImage: "play.fill").font(.headline)
                }
                .buttonStyle(.glassProminent).controlSize(.large).tint(palette.accent).foregroundStyle(palette.onAccent)
            }
        } else {
            let puzzle = app.dailyPuzzle(for: app.today)
            let solve = app.dailySolve(app.today)
            heroBoard(values: puzzle.givens.cells, givens: puzzle.givens) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TODAY'S DAILY").labelFont().foregroundStyle(palette.accentText)
                    Group {
                        if let solve {
                            Text("\(puzzle.difficulty.name) · Solved in \(formatElapsed(solve.elapsed))")
                        } else {
                            Text("\(puzzle.difficulty.name) · \(app.today.shortLabel)")
                        }
                    }
                    .font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 12)
                Button { router.openDaily(app.today, fromTab: .play) } label: {
                    Label(solve == nil ? "Play" : "View", systemImage: solve == nil ? "play.fill" : "checkmark").font(.headline)
                }
                .buttonStyle(.glassProminent).controlSize(.large).tint(palette.accent).foregroundStyle(palette.onAccent)
                .accessibilityLabel(solve == nil ? "Play today's daily" : "View today's solved daily")
            }
        }
    }

    /// The board is content; the bar floating over it is glass.
    private func heroBoard<Bar: View>(values: [Int], givens: Board, @ViewBuilder bar: () -> Bar) -> some View {
        MiniBoard(values: values, givens: givens)
            .background {
                RoundedRectangle(cornerRadius: BoardShape.outerRadius, style: .continuous)
                    .fill(palette.surface)
                    .shadow(color: palette.ink.opacity(0.12), radius: 20, y: 14)
            }
            .overlay(alignment: .bottom) {
                HStack(spacing: 0, content: bar)
                    .padding(.leading, 20).padding(.trailing, 10)
                    .frame(height: 68)
                    .glassEffect(.regular, in: .capsule)
                    .padding(.horizontal, 14)
                    .offset(y: 62)
            }
            .padding(.bottom, 62)
            .matchedTransitionSource(id: "homeBoard", in: zoom)
    }

    private var newGame: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("New game").displayFont(20, weight: .semibold)
                Spacer()
                Button("More options") { router.showNewGame = true }
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(palette.accentText)
            }
            HStack(spacing: 8) {
                ForEach([Difficulty.easy, .medium, .hard, .expert], id: \.self) { level in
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
        Button { router.tab = .daily } label: {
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
                    Text("Daily challenge").font(.headline).foregroundStyle(.white)
                    Text("\(DailyChallenges.difficulty(for: app.today).name) · a new puzzle every day")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.white)
            }
            .padding(.leading, 12).padding(.trailing, 16)
            .frame(height: 72)
            .background(palette.isDark ? palette.surface : palette.ink, in: .rect(cornerRadius: 22))
        }
        .buttonStyle(PressScaleStyle())
    }

    private var pastDailies: some View {
        Button { router.tab = .daily } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar").font(.system(size: 18, weight: .semibold))
                Text("Past dailies").font(.headline)
                Spacer()
                Text("\(app.unplayedDailies(inMonthOf: app.today)) unplayed")
                    .font(.subheadline.weight(.bold)).foregroundStyle(palette.ink2)
                Image(systemName: "chevron.right").foregroundStyle(palette.boxLine)
            }
            .padding(.horizontal, 16)
            .frame(height: 60)
            .background(palette.surface.opacity(0.6), in: .rect(cornerRadius: 20))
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
