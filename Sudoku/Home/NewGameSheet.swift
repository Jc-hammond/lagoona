import LagoonaKit
import SwiftUI

struct NewGameSheet: View {
    let app: AppModel

    @Environment(Router.self) private var router
    @Environment(\.palette) private var palette
    @State private var level: Difficulty = .medium
    /// Measured content height, so the sheet hugs its content instead of going full screen.
    @State private var contentHeight: CGFloat = 640

    private let descriptions: [Difficulty: String] = [
        .easy: "Warm-up · singles only",
        .medium: "Daily habit · a few hidden singles",
        .hard: "Pairs, triples, pointing",
        .expert: "X-Wings, Swordfish, XY-Wings",
        .master: "Past Expert · chains and beyond",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("New game").displayFont(26)
                Spacer()
                Button("Close", systemImage: "xmark") { router.showNewGame = false }
                    .labelStyle(.iconOnly).buttonStyle(.glass).buttonBorderShape(.circle)
            }
            VStack(spacing: 6) {
                ForEach(Difficulty.allCases, id: \.self) { d in
                    Button { withAnimation(.snappy) { level = d } } label: { row(d) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(d == level ? [.isSelected] : [])
                }
            }
            VStack(spacing: 0) {
                Toggle("Mistake limit", isOn: Binding(
                    get: { app.settings.options.isMistakeLimitActive },
                    set: { value in app.updateSettings { $0.options.mistakeLimit = value } }
                ))
                    .padding(.vertical, 12)
                    .disabled(!app.settings.options.instantMistakes)
                Divider()
                Toggle("Show timer", isOn: binding(\.showTimer)).padding(.vertical, 12)
            }
            .font(.body.weight(.semibold))
            .tint(palette.accent)
            .padding(.horizontal, 16)
            .background(palette.surface, in: .rect(cornerRadius: 20))
            Button { router.requestStart(level) } label: {
                Text("Start \(level.name)").font(.headline).frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent).controlSize(.extraLarge).tint(palette.accent).foregroundStyle(palette.onAccent)
            .accessibilityIdentifier("newGameStart")
        }
        .padding(20)
        .padding(.top, 8)
        .foregroundStyle(palette.ink)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { contentHeight = $0 }
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents([.height(contentHeight)])
        .startConfirmation(router: router, app: app, active: true)
        .presentationDragIndicator(.visible)
    }

    private func row(_ d: Difficulty) -> some View {
        let on = d == level
        return HStack(spacing: 12) {
            HStack(spacing: 3) {
                ForEach(0..<5, id: \.self) { i in
                    Capsule().fill(i <= d.rawValue ? palette.accent : palette.ink.opacity(0.12)).frame(width: 4, height: 14)
                }
            }
            .frame(width: 34, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(d.name).font(.headline)
                Text(descriptions[d] ?? "").font(.footnote.weight(.semibold)).foregroundStyle(palette.ink2)
            }
            Spacer()
            ZStack {
                Circle().strokeBorder(palette.boxLine, lineWidth: 2).opacity(on ? 0 : 1)
                Circle().fill(palette.accent).opacity(on ? 1 : 0)
                Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(palette.onAccent).opacity(on ? 1 : 0)
            }
            .frame(width: 24, height: 24)
        }
        .padding(.horizontal, 14)
        .frame(height: 58)
        .background(on ? palette.surface : palette.surface.opacity(0.5), in: .rect(cornerRadius: 18))
        .overlay { if on { RoundedRectangle(cornerRadius: 18).strokeBorder(palette.accent, lineWidth: 2) } }
        .contentShape(.rect)
    }

    private func binding(_ key: WritableKeyPath<GameOptions, Bool>) -> Binding<Bool> {
        Binding(
            get: { app.settings.options[keyPath: key] },
            set: { value in app.updateSettings { $0.options[keyPath: key] = value } }
        )
    }
}
