import LagoonaKit
import SwiftUI

struct HomeView: View {
    let app: AppModel
    let zoom: Namespace.ID

    @Environment(Router.self) private var router
    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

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
                            resumeCard(regular, width: width)
                            if dailyAvailable { dailyRow.padding(.top, 12) }
                        } else if dailyAvailable {
                            dailyCard(width: width)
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
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0.87),
                                                 .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                    .offset(y: -top)
                    .allowsHitTesting(false)
            }
        }
    }

    private func dailyCard(width: CGFloat) -> some View {
        let today = app.today
        let difficulty = DailyChallenges.difficulty(for: today)
        let status = app.dailyStatus(today)
        let solve = app.dailySolve(today)
        return Button { router.openDaily(today, fromTab: .play) } label: {
            puzzleCard(width: width) {
                DailyTiles()
            } details: {
                Text("Daily puzzle").displayFont(23)
                if let solve {
                    Text("Solved in \(formatElapsed(solve.elapsed))").font(.headline)
                } else {
                    HStack {
                        Text(difficulty.name).font(.headline)
                        DifficultyPips(level: difficulty)
                    }
                }
                cardAction(solve != nil ? "View result" : status == .started ? "Continue" : "Play daily",
                           symbol: solve == nil ? "play.fill" : "checkmark")
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(solve != nil ? "View today's solved daily" : status == .started ? "Continue today's daily" : "Play today's daily")
        .accessibilityValue(difficulty.name)
        .matchedTransitionSource(id: "homeBoard", in: zoom)
    }

    private func resumeCard(_ game: GameModel, width: CGFloat) -> some View {
        Button { router.continueGame() } label: {
            puzzleCard(width: width) {
                MiniBoard(values: (0..<81).map { game.cell($0).value }, givens: game.puzzle.givens,
                          digitSize: 8)
            } details: {
                Text(game.difficulty.name).displayFont(23)
                HStack {
                    ProgressView(value: game.progress).tint(palette.user)
                    if app.settings.options.showsTimer {
                        Text(formatElapsed(game.elapsed)).font(.subheadline.monospacedDigit())
                    }
                }
                cardAction("Continue", symbol: "play.fill")
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Continue")
        .accessibilityValue("\(game.difficulty.name), \(Int(game.progress * 100)) percent complete")
        .matchedTransitionSource(id: "homeBoard", in: zoom)
    }

    private func puzzleCard<Art: View, Details: View>(width: CGFloat, @ViewBuilder art: () -> Art,
                                                     @ViewBuilder details: () -> Details) -> some View {
        let size = min(142, width * 0.285)
        return HStack(spacing: 16) {
            if typeSize < .xxLarge && width >= 370 {
                art().frame(width: size, height: size).accessibilityHidden(true)
                Divider().frame(height: size)
            }
            VStack(alignment: .leading, spacing: 5) { details() }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .background {
            RoundedRectangle(cornerRadius: 28)
                .fill(palette.surface.opacity(reduceTransparency ? 1 : 0.97))
                .shadow(color: .black.opacity(palette.isDark ? 0.16 : 0.07), radius: 12, y: 6)
        }
        .contentShape(.rect(cornerRadius: 28))
    }

    private func cardAction(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol).font(.headline)
            .padding(.horizontal, 8).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(palette.surface)
            .background(palette.ink, in: .capsule)
            .padding(.top, 6)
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
            .padding(16)
            .background(palette.surface, in: .rect(cornerRadius: 20))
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

private struct DailyTiles: View {
    @Environment(\.palette) private var palette

    var body: some View {
        Grid(horizontalSpacing: 2, verticalSpacing: 2) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(0..<3, id: \.self) { col in
                        let center = row == 1 && col == 1
                        RoundedRectangle(cornerRadius: 7)
                            .fill(center ? palette.accent : palette.ground)
                            .overlay {
                                if row == col {
                                    Text("\(row + 1)").font(.digit(25, weight: .heavy))
                                        .foregroundStyle(center ? palette.onAccent : palette.ink)
                                }
                            }
                            .shadow(color: palette.boxLine.opacity(0.35), radius: 3, y: 2)
                    }
                }
            }
        }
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
