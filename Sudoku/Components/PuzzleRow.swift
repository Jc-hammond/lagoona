import LagoonaKit
import SwiftUI

/// Use the same tappable row for a daily challenge and a saved board.
struct PuzzleRow<Artwork: View>: View {
    let title: String
    let subtitle: String
    var solved = false
    var progress: Double?
    @ViewBuilder let artwork: () -> Artwork

    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        HStack(spacing: 16) {
            if typeSize < .xxLarge {
                artwork().accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title).displayFont(25)
                Text(subtitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(contrast == .increased ? palette.ink : palette.ink2)
                if let progress {
                    ProgressView(value: progress)
                        .tint(palette.user)
                        .padding(.top, 4)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: solved ? "checkmark" : "play.fill")
                .font(.system(size: 17, weight: .bold))
                .offset(x: solved ? 0 : 1)
                .foregroundStyle(solved ? palette.accentText : palette.ink)
                .frame(width: 46, height: 46)
                .background(palette.ink.opacity(0.07), in: .circle)
                .accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(palette.ink)
        .padding(.top, 24)
        .padding(.bottom, 20)
        .contentShape(.rect)
    }
}

struct DailyPuzzleRow: View {
    let app: AppModel
    let onOpen: (DayKey) -> Void

    var body: some View {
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

        return Button { onOpen(today) } label: {
            PuzzleRow(title: "Daily Sudoku", subtitle: subtitle, solved: solve != nil) {}
        }
        .buttonStyle(.plain)
        .accessibilityLabel(solve != nil ? "View daily Sudoku result" : started ? "Continue daily Sudoku" : "Play daily Sudoku")
        .accessibilityValue(solve != nil ? "\(difficulty), \(subtitle)" : subtitle)
        .task(id: today) { await app.prepareDaily(for: today) }
    }
}

#Preview("Daily states") {
    VStack(spacing: 0) {
        PuzzleRow(title: "Daily Sudoku", subtitle: "Hard · 28 clues") {}
        Divider()
        PuzzleRow(title: "Daily Sudoku", subtitle: "Hard · In progress") {}
        Divider()
        PuzzleRow(title: "Daily Sudoku", subtitle: "Solved in 8:12", solved: true) {}
    }
    .padding(.horizontal, 18)
    .background(Palette.of(.lagoon, dark: false).ground)
}
