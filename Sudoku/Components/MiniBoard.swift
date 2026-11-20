import LagoonaKit
import SwiftUI

/// A non-interactive board: Home previews and the results screen.
struct MiniBoard: View {
    let values: [Int]
    let givens: Board
    var digitSize: CGFloat = 21
    /// Replays a diagonal pink wave when this changes.
    var waveTrigger: Int?

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { br in
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { bc in
                        let b = br * 3 + bc
                        VStack(spacing: 1) {
                            ForEach(0..<3, id: \.self) { r in
                                HStack(spacing: 1) {
                                    ForEach(0..<3, id: \.self) { c in
                                        cell((br * 3 + r) * 9 + bc * 3 + c)
                                    }
                                }
                            }
                        }
                        .background(palette.cellLine, in: BoardShape.boxShape(b))
                    }
                }
            }
        }
        .padding(BoardShape.inset)
        .background(palette.boxLine, in: .rect(cornerRadius: BoardShape.outerRadius, style: .continuous))
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func cell(_ i: Int) -> some View {
        let v = values[i]
        let given = givens[i] != 0
        let steps = Double(i / 9 + i % 9)
        let accent = palette.accent // the animation closure is Sendable
        return Text(v == 0 ? " " : "\(v)")
            .font(.digit(digitSize, weight: given ? .semibold : .medium))
            .foregroundStyle(given ? palette.ink : palette.user)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .background(palette.surface, in: BoardShape.cellShape(i))
            .clipShape(BoardShape.cellShape(i))
            .keyframeAnimator(initialValue: 0.0, trigger: waveTrigger) { content, flash in
                content.overlay(BoardShape.cellShape(i).fill(accent.opacity(flash)))
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0, duration: reduceMotion || waveTrigger == nil ? 0.001 : max(0.001, steps * 0.04))
                    CubicKeyframe(waveTrigger == nil ? 0 : 0.9, duration: 0.25)
                    CubicKeyframe(0, duration: 0.45)
                }
            }
    }
}
