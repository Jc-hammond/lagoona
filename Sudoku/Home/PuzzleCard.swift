import LagoonaKit
import SwiftUI

/// Home has one primary action. The symbol and preview belong to the same button.
struct PuzzleCard<Artwork: View>: View {
    let title: String
    let subtitle: String
    var solved = false
    var progress: Double?
    @ViewBuilder let artwork: () -> Artwork

    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        HStack(spacing: 16) {
            if typeSize < .xxLarge {
                artwork().accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(title).displayFont(21)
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
                .font(.system(size: 20, weight: .bold))
                .offset(x: solved ? 0 : 1)
                .foregroundStyle(solved ? palette.onAccent : palette.surface)
                .frame(width: 52, height: 52)
                .background(solved ? palette.accent : palette.ink, in: .circle)
                .accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(palette.ink)
        .padding(18)
        .frame(minHeight: 104)
        .background {
            shape.fill(palette.surface)
                .shadow(color: .black.opacity(palette.isDark ? 0.16 : 0.07), radius: 12, y: 5)
        }
        .overlay {
            shape.strokeBorder(palette.ink.opacity(contrast == .increased ? 0.45 : 0.08), lineWidth: 1)
        }
        .contentShape(shape)
    }
}

/// A small version of the app's 1–2–3 mark. A single grid keeps the lines crisp.
struct DailyMark: View {
    @Environment(\.palette) private var palette

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Grid(horizontalSpacing: 1, verticalSpacing: 1) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(0..<3, id: \.self) { column in
                        let center = row == 1 && column == 1
                        Rectangle()
                            .fill(center ? palette.accent : palette.ground)
                            .frame(width: 23, height: 23)
                            .overlay {
                                if row == column {
                                    Text("\(row + 1)").font(.digit(16, weight: .bold))
                                        .foregroundStyle(center ? palette.onAccent : palette.ink)
                                }
                            }
                    }
                }
            }
        }
        .background(palette.cellLine)
        .clipShape(outline)
        .overlay { outline.strokeBorder(palette.cellLine, lineWidth: 1) }
    }
}

#Preview("Daily states") {
    VStack(spacing: 16) {
        PuzzleCard(title: "Daily puzzle", subtitle: "Hard · 28 clues") { DailyMark() }
        PuzzleCard(title: "Daily puzzle", subtitle: "Hard · In progress") { DailyMark() }
        PuzzleCard(title: "Daily puzzle", subtitle: "Solved in 8:12", solved: true) { DailyMark() }
    }
    .padding()
    .background(Palette.of(.lagoon, dark: false).ground)
}
