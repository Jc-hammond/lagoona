import SwiftUI

/// A short burst from the board's centre, replayed each time `trigger` changes.
struct ConfettiView: View {
    let trigger: Int

    @Environment(\.palette) private var palette

    private struct Piece: Identifiable {
        let id: Int
        let dx: Double, dy: Double, spin: Double, colorIndex: Int
    }

    private let pieces: [Piece] = (0..<28).map { k in
        let angle = Double(k) / 28 * 2 * .pi
        let radius = 120.0 + Double(k % 4) * 30
        return Piece(id: k, dx: cos(angle) * radius, dy: sin(angle) * radius * 0.75 + 40,
                     spin: Double((k * 67) % 360), colorIndex: k % 4)
    }

    var body: some View {
        ZStack {
            ForEach(pieces) { piece in
                RoundedRectangle(cornerRadius: 2)
                    .fill([palette.accent, palette.user, palette.noteHighlight, palette.ink][piece.colorIndex])
                    .frame(width: 7, height: 12)
                    .keyframeAnimator(initialValue: Burst(), trigger: trigger) { content, b in
                        content
                            .rotationEffect(.degrees(b.spin))
                            .offset(x: b.x, y: b.y)
                            .opacity(b.opacity)
                    } keyframes: { _ in
                        KeyframeTrack(\.x) {
                            LinearKeyframe(0, duration: 0.7)
                            CubicKeyframe(piece.dx, duration: 0.95)
                        }
                        KeyframeTrack(\.y) {
                            LinearKeyframe(0, duration: 0.7)
                            CubicKeyframe(piece.dy, duration: 0.95)
                        }
                        KeyframeTrack(\.spin) {
                            LinearKeyframe(0, duration: 0.7)
                            LinearKeyframe(piece.spin, duration: 0.95)
                        }
                        KeyframeTrack(\.opacity) {
                            LinearKeyframe(0, duration: 0.7)
                            LinearKeyframe(1, duration: 0.1)
                            LinearKeyframe(1, duration: 0.5)
                            LinearKeyframe(0, duration: 0.35)
                        }
                    }
            }
        }
        .accessibilityHidden(true)
    }

    private struct Burst {
        var x = 0.0, y = 0.0, spin = 0.0, opacity = 0.0
    }
}
