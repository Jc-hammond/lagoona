import LagoonaKit
import SwiftUI

/// The primary puzzle shares the Home screen's background and heading alignment.
struct HomePuzzleRow<Artwork: View>: View {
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

#Preview("Daily states") {
    VStack(spacing: 0) {
        HomePuzzleRow(title: "Daily puzzle", subtitle: "Hard · 28 clues") {}
        Divider()
        HomePuzzleRow(title: "Daily puzzle", subtitle: "Hard · In progress") {}
        Divider()
        HomePuzzleRow(title: "Daily puzzle", subtitle: "Solved in 8:12", solved: true) {}
    }
    .padding(.horizontal, 18)
    .background(Palette.of(.lagoon, dark: false).ground)
}
