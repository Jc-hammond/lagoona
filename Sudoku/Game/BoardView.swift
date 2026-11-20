import LagoonaKit
import SwiftUI

/// Board corner rounding: the outer frame and, concentric inside it, the four corner cells.
/// Pure geometry, so it can be used from animation closures off the main actor.
nonisolated enum BoardShape {
    static let outerRadius: CGFloat = 18
    static let inset: CGFloat = 2
    static var innerRadius: CGFloat { outerRadius - inset }

    /// The cell's own shape: rounded only on the board's outer corner, if it sits on one.
    static func cellShape(_ i: Int) -> UnevenRoundedRectangle {
        let r = innerRadius
        return UnevenRoundedRectangle(
            topLeadingRadius: i == 0 ? r : 0,
            bottomLeadingRadius: i == 72 ? r : 0,
            bottomTrailingRadius: i == 80 ? r : 0,
            topTrailingRadius: i == 8 ? r : 0,
            style: .continuous
        )
    }

    /// A 3×3 box's background, rounded only on the board's outer corner.
    static func boxShape(_ b: Int) -> UnevenRoundedRectangle {
        let r = innerRadius
        return UnevenRoundedRectangle(
            topLeadingRadius: b == 0 ? r : 0,
            bottomLeadingRadius: b == 6 ? r : 0,
            bottomTrailingRadius: b == 8 ? r : 0,
            topTrailingRadius: b == 2 ? r : 0,
            style: .continuous
        )
    }
}

/// A one-off animation on a cell, restarted whenever `token` changes.
struct CellEffect: Equatable {
    enum Kind: Equatable { case ripple, shake, sweep, hint, celebrate, flash }
    var kind: Kind
    var delay: Double
    var token: Int
}

/// The 9×9 board. Opaque content layer: never glass.
struct BoardView: View {
    let game: GameModel
    var isInteractive = true

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var effects: [Int: CellEffect] = [:]
    @State private var token = 0
    @State private var boardSize = CGSize.zero
    @Namespace private var boardSpace

    /// Box gaps are 2 pt, cell gaps 1 pt, plus the outer inset on both sides.
    private static let fixedSpacing = 2 * BoardShape.inset + 2 * 2 + 6 * 1

    var body: some View {
        // Measure once and give every cell the same exact size, so nothing inside
        // a cell (notes, digits, animations) can change how the grid divides up.
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .onGeometryChange(for: CGSize.self, of: \.size) { boardSize = $0 }
            .overlay {
                let side = min(boardSize.width, boardSize.height)
                let cellSize = max(0, (side - Self.fixedSpacing) / 9).rounded(.down)
                VStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { boxRow in
                        HStack(spacing: 2) {
                            ForEach(0..<3, id: \.self) { boxColumn in
                                box(boxRow * 3 + boxColumn, cellSize: cellSize)
                            }
                        }
                    }
                }
                .padding(BoardShape.inset)
                .background(palette.boxLine, in: .rect(cornerRadius: BoardShape.outerRadius, style: .continuous))
                .opacity(cellSize > 0 ? 1 : 0)
            }
        .simultaneousGesture(dragToSelect)
        .onChange(of: game.feedbackSequence) { apply(game.lastFeedback) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Sudoku board")
        .accessibilityRotor("Boxes") {
            ForEach(0..<9, id: \.self) { b in
                AccessibilityRotorEntry("Box \(b + 1)", id: (b / 3) * 27 + (b % 3) * 3, in: boardSpace)
            }
        }
    }

    /// Sliding a finger across the board moves the selection, one tick per cell.
    private var dragToSelect: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard isInteractive, boardSize.width > 0 else { return }
                let column = Int(value.location.x / (boardSize.width / 9))
                let row = Int(value.location.y / (boardSize.height / 9))
                guard (0..<9).contains(column), (0..<9).contains(row) else { return }
                let i = row * 9 + column
                if i != game.selected { game.select(i) }
            }
    }

    private func box(_ b: Int, cellSize: CGFloat) -> some View {
        let first = (b / 3) * 27 + (b % 3) * 3
        return VStack(spacing: 1) {
            ForEach(0..<3, id: \.self) { r in
                HStack(spacing: 1) {
                    ForEach(0..<3, id: \.self) { c in
                        let i = first + r * 9 + c
                        CellView(cell: game.cell(i), selectedValue: game.cell(game.selected).value, effect: effects[i], reduceMotion: reduceMotion)
                            .frame(width: cellSize, height: cellSize)
                            .onTapGesture { if isInteractive { game.select(i) } }
                            .onLongPressGesture(minimumDuration: 0.45) { if isInteractive { game.select(i); game.erase() } }
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction { game.select(i) }
                            .accessibilityRotorEntry(id: i, in: boardSpace)
                    }
                }
            }
        }
        .background(palette.cellLine, in: BoardShape.boxShape(b))
    }

    private func apply(_ events: [Feedback]) {
        token += 1
        var next: [Int: CellEffect] = [:]
        for event in events {
            switch event {
            case let .selected(_, ripple):
                guard !reduceMotion else { break }
                for (cell, steps) in ripple { next[cell] = CellEffect(kind: .ripple, delay: Double(steps) * 0.028, token: token) }
            case let .mistake(cell):
                next[cell] = CellEffect(kind: reduceMotion ? .flash : .shake, delay: 0, token: token)
            case let .unitsCompleted(stagger, _):
                for (cell, steps) in stagger {
                    next[cell] = CellEffect(kind: reduceMotion ? .flash : .sweep, delay: reduceMotion ? 0 : Double(steps) * 0.04, token: token)
                }
            case let .hint(cell):
                next[cell] = CellEffect(kind: reduceMotion ? .flash : .hint, delay: 0, token: token)
            case .solved:
                for i in 0..<81 {
                    let steps = (8 - i / 9) + (8 - i % 9)
                    next[i] = CellEffect(kind: reduceMotion ? .flash : .celebrate, delay: reduceMotion ? 0 : Double(steps) * 0.035, token: token)
                }
            default: break
            }
        }
        if !next.isEmpty { effects.merge(next) { $1 } }
    }
}

struct CellView: View {
    let cell: GameModel.CellState
    let selectedValue: Int
    let effect: CellEffect?
    let reduceMotion: Bool

    @Environment(\.palette) private var palette

    private struct Motion {
        var scale = 1.0
        var x = 0.0
        var y = 0.0
        var flash = 0.0
        var cover = 0.0
        var ring = 0.0
    }

    var body: some View {
        // Animation closures are Sendable, so they take colours, not the palette.
        let shape = BoardShape.cellShape(cell.index)
        let surface = palette.surface, accent = palette.accent
        // The cell's size comes only from the board: a square that fills its slot.
        // Digits and notes are overlays, so they can never stretch a row.
        Color.clear
            .background {
                background
                    .keyframeAnimator(initialValue: Motion(), trigger: effect?.token) { content, m in
                        content
                            .overlay(shape.fill(surface.opacity(m.cover)))
                            .overlay(shape.fill(accent.opacity(m.flash)))
                    } keyframes: { _ in
                        keyframes(for: effect)
                    }
            }
            .overlay {
                ZStack {
                    if cell.value != 0 {
                        Text("\(cell.value)")
                            .font(.digit(25, weight: cell.isGiven ? .semibold : .medium))
                            .minimumScaleFactor(0.5)
                            .foregroundStyle(cell.isGiven ? palette.ink : cell.isWrongVisible ? palette.error : palette.user)
                            .underline(cell.isWrongVisible, color: palette.error)
                            .id(cell.value)
                            .transition(reduceMotion ? .opacity : .scale(scale: 0.55).combined(with: .opacity))
                    } else if !cell.notes.isEmpty {
                        notes.transition(.opacity)
                    }
                }
                .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.32, dampingFraction: 0.62), value: cell.value)
                .animation(.easeOut(duration: 0.18), value: cell.notes)
            }
        .contentShape(.rect)
        .clipShape(BoardShape.cellShape(cell.index))
        .keyframeAnimator(initialValue: Motion(), trigger: effect?.token) { content, m in
            content
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(accent.opacity(m.ring), lineWidth: 6).padding(-4))
                .scaleEffect(m.scale)
                .offset(x: m.x, y: m.y)
                .zIndex(m.scale > 1 ? 1 : 0)
        } keyframes: { _ in
            keyframes(for: effect)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(cell.isSelected ? .isSelected : [])
    }

    @KeyframesBuilder<Motion>
    private func keyframes(for effect: CellEffect?) -> some Keyframes<Motion> {
        let p = KeyframeParams(effect)
        KeyframeTrack(\.cover) {
            LinearKeyframe(p.cover, duration: 0.001)
            LinearKeyframe(p.cover, duration: p.coverHold)
            CubicKeyframe(0, duration: 0.22)
        }
        KeyframeTrack(\.x) {
            LinearKeyframe(-7 * p.shake, duration: 0.065)
            LinearKeyframe(6 * p.shake, duration: 0.065)
            LinearKeyframe(-4 * p.shake, duration: 0.065)
            LinearKeyframe(3 * p.shake, duration: 0.065)
            LinearKeyframe(0, duration: 0.1)
        }
        KeyframeTrack(\.flash) {
            LinearKeyframe(0, duration: p.flashDelay)
            CubicKeyframe(p.flashPeak, duration: p.flashIn)
            CubicKeyframe(0, duration: p.flashOut)
        }
        KeyframeTrack(\.y) {
            LinearKeyframe(0, duration: p.flashDelay)
            SpringKeyframe(-4 * p.lift, duration: 0.22)
            SpringKeyframe(0, duration: 0.34)
        }
        KeyframeTrack(\.scale) {
            LinearKeyframe(1, duration: p.scaleDelay)
            SpringKeyframe(p.scale1, duration: p.scaleIn)
            SpringKeyframe(1, duration: p.scaleOut)
            SpringKeyframe(p.scale2, duration: p.scaleIn2)
            SpringKeyframe(1, duration: p.scaleOut2)
        }
        KeyframeTrack(\.ring) {
            CubicKeyframe(p.ring, duration: 0.1)
            CubicKeyframe(0, duration: 0.55)
            CubicKeyframe(p.ring, duration: 0.1)
            CubicKeyframe(0, duration: 0.55)
        }
    }

    /// Keyframe tracks can't branch, so each effect is expressed as numbers.
    private struct KeyframeParams {
        var cover = 0.0, coverHold = 0.001
        var shake = 0.0
        var flashDelay = 0.001, flashPeak = 0.0, flashIn = 0.001, flashOut = 0.001
        var lift = 0.0
        var scaleDelay = 0.001, scale1 = 1.0, scaleIn = 0.001, scaleOut = 0.001
        var scale2 = 1.0, scaleIn2 = 0.001, scaleOut2 = 0.001
        var ring = 0.0

        init(_ effect: CellEffect?) {
            guard let effect else { return }
            let delay = max(0.001, effect.delay)
            switch effect.kind {
            case .ripple:
                cover = 1; coverHold = delay
            case .shake:
                shake = 1
            case .sweep:
                flashDelay = delay; flashPeak = 1; flashIn = 0.22; flashOut = 0.34; lift = 1
            case .celebrate:
                flashDelay = delay; flashPeak = 1; flashIn = 0.22; flashOut = 0.34
                scaleDelay = delay; scale1 = 1.15; scaleIn = 0.22; scaleOut = 0.34
            case .flash:
                flashPeak = 0.8; flashIn = 0.12; flashOut = 0.3
            case .hint:
                scale1 = 1.08; scaleIn = 0.25; scaleOut = 0.3
                scale2 = 1.08; scaleIn2 = 0.25; scaleOut2 = 0.3
                ring = 0.9
            }
        }
    }

    private var background: some View {
        let fill: Color
        if cell.isSelected { fill = palette.selected }
        else if cell.isWrongVisible { fill = palette.errorBackground }
        else {
            switch cell.highlight {
            case .sameDigit: fill = palette.same
            case .peer: fill = palette.peer
            case .none: fill = palette.surface
            }
        }
        let shape = BoardShape.cellShape(cell.index)
        return shape
            .fill(fill)
            .overlay {
                if cell.isSelected { shape.strokeBorder(palette.ring, lineWidth: 2.5) }
            }
            .animation(.easeOut(duration: 0.18), value: fill)
    }

    private var notes: some View {
        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(0..<3, id: \.self) { r in
                GridRow {
                    ForEach(1...3, id: \.self) { c in
                        let d = r * 3 + c
                        let on = cell.notes.contains(d)
                        Text(on ? "\(d)" : " ")
                            .font(.digit(12, weight: .semibold))
                            .minimumScaleFactor(0.5)
                            .lineLimit(1)
                            .foregroundStyle(on && d == selectedValue ? Color.black.opacity(0.85) : palette.ink2)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(on && d == selectedValue ? palette.noteHighlight : .clear, in: .rect(cornerRadius: 3))
                    }
                }
            }
        }
        .padding(2)
    }

    private var accessibilityText: String {
        let r = cell.index / 9 + 1, c = cell.index % 9 + 1
        var parts = ["Row \(r), column \(c)"]
        if cell.value != 0 { parts.append("\(cell.value)") }
        else if !cell.notes.isEmpty { parts.append("notes " + cell.notes.map(String.init).joined(separator: ", ")) }
        else { parts.append("empty") }
        if cell.isGiven { parts.append("given") }
        if cell.isWrongVisible { parts.append("incorrect") }
        return parts.joined(separator: ", ")
    }
}
