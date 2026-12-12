import LagoonaKit
import SwiftUI

struct HomeView: View {
    let app: AppModel
    let zoom: Namespace.ID

    @Environment(Router.self) private var router
    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize

    private var regular: GameModel? { app.hasGameInProgress ? app.regularGame : nil }
    private var theme: ThemeID { app.settings.theme }
    private var dailyAvailable: Bool { app.isDailyAvailable(app.today) }

    var body: some View {
        GeometryReader { proxy in
            let framed = proxy.size.width > 640
            let top = framed ? 0 : proxy.safeAreaInsets.top
            let width = min(proxy.size.width, framed ? 580 : 640)
            let compact = typeSize.isAccessibilitySize || proxy.size.height < 440
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    masthead(width: width, top: top, compact: compact, framed: framed)
                    VStack(alignment: .leading, spacing: 0) {
                        if let regular {
                            resumeRow(regular)
                            Divider()
                            if dailyAvailable {
                                dailyRow
                                Divider()
                            }
                        } else if dailyAvailable {
                            featuredDaily
                            Divider()
                        }
                        Text("New game")
                            .displayFont(25, weight: .bold)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, 22)
                            .padding(.bottom, 4)
                        level("Easy", art: "WaveEasy", action: "Start Easy") { router.requestStart(.easy) }
                        Divider()
                        level("Medium", art: "WaveMedium", action: "Start Medium") { router.requestStart(.medium) }
                        Divider()
                        level("More levels", art: "WaveMore", action: "More levels") { router.showNewGame = true }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 20)
                }
                .frame(width: width)
                .frame(maxWidth: .infinity)
                .padding(.top, framed ? 20 : 0)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(palette.ink)
        .background(palette.ground.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .task(id: app.today) { await app.prepareDaily(for: app.today) }
    }

    private func masthead(width: CGFloat, top: CGFloat, compact: Bool, framed: Bool) -> some View {
        let height = width * 0.93
        return HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Lagoona\(Text(".").foregroundStyle(palette.accent))")
                    .displayFont(40, weight: .heavy)
                    .lineLimit(1).minimumScaleFactor(0.72)
                    .accessibilityAddTraits(.isHeader)
                Text(typeSize >= .xxLarge ? app.today.shortLabel : app.today.longLabel)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(palette.ink.opacity(0.8))
            }
            Spacer(minLength: 4)
            Button("New game", systemImage: "plus") { router.showNewGame = true }
                .labelStyle(.iconOnly)
                .font(.system(size: 18, weight: .bold))
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .matchedTransitionSource(id: "newGame", in: zoom)
        }
        .padding(.horizontal, 22)
        .padding(.top, framed ? 24 : 9)
        .padding(.bottom, 18)
        .frame(minHeight: compact ? nil : height - top, alignment: .top)
        .background(alignment: .top) {
            if !compact {
                Image(decorative: theme.coast)
                    .resizable()
                    .frame(width: width, height: width)
                    .overlay {
                        if palette.isDark && !theme.isAlwaysDark {
                            LinearGradient(colors: [palette.ground.opacity(0.92), palette.ground.opacity(0.8),
                                                    palette.ground.opacity(0.18)], startPoint: .top, endPoint: .bottom)
                        }
                    }
                    .clipShape(.rect(cornerRadius: framed ? 32 : 0))
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0.83),
                                                 .init(color: .clear, location: 0.95)], startPoint: .top, endPoint: .bottom))
                    .offset(y: -top)
                    .allowsHitTesting(false)
            }
        }
    }

    private var featuredDaily: some View {
        let today = app.today
        let difficulty = DailyChallenges.difficulty(for: today).name
        let started = app.dailyStatus(today) == .started
        let solve = app.dailySolve(today)
        let subtitle: String
        if let solve {
            subtitle = "Solved in \(formatElapsed(solve.elapsed))"
        } else if started {
            subtitle = "\(difficulty) · In progress"
        } else if let puzzle = app.cachedDailyPuzzle(for: today) {
            subtitle = "\(difficulty) · \(counted(puzzle.givens.clueCount, "clue"))"
        } else {
            subtitle = difficulty
        }

        return Button { router.openDaily(today, fromTab: .play) } label: {
            HomePuzzleRow(title: "Daily puzzle", subtitle: subtitle, solved: solve != nil) {}
        }
        .buttonStyle(.plain)
        .accessibilityLabel(solve != nil ? "View today's solved daily" : started ? "Continue today's daily" : "Play today's daily")
        .accessibilityValue(solve != nil ? "\(difficulty), \(subtitle)" : subtitle)
        .matchedTransitionSource(id: "homeBoard", in: zoom)
    }

    private func resumeRow(_ game: GameModel) -> some View {
        let difficulty = game.difficulty.name
        let detail = app.settings.options.showsTimer ? "\(difficulty) · \(formatElapsed(game.elapsed))" : difficulty
        return Button { router.continueGame() } label: {
            HomePuzzleRow(title: "Continue", subtitle: detail, progress: game.progress) {
                MiniBoard(values: (0..<81).map { game.cell($0).value }, givens: game.puzzle.givens, digitSize: 7)
                    .frame(width: 92, height: 92)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Continue")
        .accessibilityValue("\(detail), \(Int(game.progress * 100)) percent complete")
        .matchedTransitionSource(id: "homeBoard", in: zoom)
    }

    private var dailyRow: some View {
        let today = app.today
        let status = app.dailyStatus(today)
        return Button { router.openDaily(today, fromTab: .play) } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar").foregroundStyle(palette.accentText)
                Text(status == .started ? "Continue today’s daily" : status == .solved ? "View daily result" : "Daily puzzle")
                Spacer()
                Image(systemName: "chevron.right")
            }
            .font(.headline)
            .padding(.vertical, 16)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func level(_ title: String, art: String, action: String, start: @escaping () -> Void) -> some View {
        Button(action: start) {
            HStack(spacing: 16) {
                if !typeSize.isAccessibilitySize {
                    Image(decorative: art)
                        .resizable().scaledToFit()
                        .hueRotation(.degrees(theme.waveHue))
                        .frame(width: 108, height: 54)
                }
                Text(title).font(.system(.title3, design: .rounded, weight: .bold))
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.headline)
            }
            .padding(.vertical, 5)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(action)
    }
}

extension ThemeID {
    var coast: String { "Coast" + name }

    fileprivate var waveHue: Double {
        switch self {
        case .lagoon: 0
        case .ink: 43
        case .paper: 20
        case .grape: 88
        case .night: 6
        }
    }
}
