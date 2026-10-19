import LagoonaKit
import SwiftUI

/// The glass control dock: tools plus number keys. On iPad landscape the keys form a 3×3 pad.
struct DockView: View {
    enum Layout { case row, pad }

    let game: GameModel
    var layout: Layout = .row

    @Environment(\.palette) private var palette

    var body: some View {
        let counts = game.remainingCounts()
        let selectedValue = game.cell(game.selected).value
        Group {
            switch layout {
            case .row:
                VStack(spacing: 8) {
                    tools(columns: 4)
                    HStack(spacing: 4) {
                        ForEach(1...9, id: \.self) { key($0, left: counts[$0], active: selectedValue == $0, height: 64) }
                    }
                }
            case .pad:
                VStack(spacing: 10) {
                    tools(columns: 4)
                    Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                        ForEach(0..<3, id: \.self) { r in
                            GridRow {
                                ForEach(1...3, id: \.self) { c in
                                    let d = r * 3 + c
                                    key(d, left: counts[d], active: selectedValue == d, height: 72)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 16)
    }

    private func tools(columns: Int) -> some View {
        HStack(spacing: 6) {
            tool("Undo", systemImage: "arrow.uturn.backward", badge: nil, isOn: false) { game.undo() }
            tool("Erase", systemImage: "eraser", badge: nil, isOn: false) { game.erase() }
            tool("Notes", systemImage: "pencil", badge: game.isNotesMode ? "ON" : "OFF", isOn: game.isNotesMode) { game.toggleNotesMode() }
                .accessibilityValue(game.isNotesMode ? "On" : "Off")
                .keyboardShortcut("n", modifiers: [])
            tool("Hint", systemImage: "lightbulb", badge: "\(game.hintsLeft)", isOn: false) { game.hint() }
                .accessibilityValue("\(game.hintsLeft) left")
        }
    }

    private func tool(_ title: String, systemImage: String, badge: String?, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .medium))
                    .overlay(alignment: .topTrailing) {
                        if let badge {
                            Text(badge)
                                .font(.system(size: 9, weight: .heavy))
                                .padding(.horizontal, 5)
                                .frame(minWidth: 18, minHeight: 16)
                                .fixedSize()
                                .foregroundStyle(isOn ? palette.accent : palette.onAccent)
                                .background(isOn ? palette.onAccent : palette.accent, in: .capsule)
                                .offset(x: 18, y: -8)
                        }
                    }
                Text(title).font(.system(size: 12, weight: .bold))
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(isOn ? palette.onAccent : palette.ink)
            .background(isOn ? palette.accent : .clear, in: .rect(cornerRadius: 16))
            .contentShape(.rect)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(title)
    }

    private func key(_ digit: Int, left: Int, active: Bool, height: CGFloat) -> some View {
        let done = left <= 0
        return VStack(spacing: 4) {
            Text("\(digit)")
                .font(.digit(28))
            ZStack {
                Text(done ? "✓" : "\(left)")
                    .font(.digit(11, weight: .semibold))
                    .contentTransition(.numericText(countsDown: true))
            }
            .foregroundStyle(active ? palette.onAccent : palette.ink2)
        }
        .foregroundStyle(active ? palette.onAccent : game.isNotesMode ? palette.ink2 : palette.ink)
        .frame(maxWidth: .infinity, minHeight: height)
        .background(active ? palette.accent : palette.isDark ? Color.white.opacity(0.07) : Color.white.opacity(0.62), in: .rect(cornerRadius: 16))
        .opacity(done ? 0.35 : 1)
        .animation(.easeOut(duration: 0.26).delay(done ? 0.3 : 0), value: done)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: left)
        .contentShape(.rect(cornerRadius: 16))
        .onTapGesture { game.place(digit) }
        .onLongPressGesture(minimumDuration: 0.35) { game.toggleNote(digit) }
        .accessibilityElement()
        .accessibilityLabel("\(digit)")
        .accessibilityValue(done ? "complete" : "\(left) left")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { game.place(digit) }
        .accessibilityAction(named: "Toggle note") { game.toggleNote(digit) }
    }
}

/// Bulges slightly on press, like interactive glass.
struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 1.08 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
