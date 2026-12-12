import LagoonaKit
import SwiftUI

/// Shared gameplay switches. Used in the game's sheet and in Settings.
struct GameplayToggles: View {
    let app: AppModel

    var body: some View {
        let options = app.settings.options
        toggle("Quiet mode", \.quietMode,
               footer: "Hide the timer and check answers only when the grid is full. No mistake limit.")
        toggle("Highlight matching numbers", \.highlightMatching)
        toggle("Highlight row, column & box", \.highlightPeers)
        toggle("Auto-remove notes", \.autoRemoveNotes)
        toggle("Show mistakes instantly", \.instantMistakes,
               footer: options.checksImmediately ? nil : "Wrong numbers show once the board is full.",
               forcedOff: options.quietMode)
        toggle("Three-mistake limit", \.mistakeLimit,
               footer: options.checksImmediately ? nil : "Needs “Show mistakes instantly”.",
               forcedOff: !options.checksImmediately)
    }

    private func toggle(_ title: String, _ key: WritableKeyPath<GameOptions, Bool>, footer: String? = nil, forcedOff: Bool = false) -> some View {
        Toggle(isOn: Binding(
            get: { !forcedOff && app.settings.options[keyPath: key] },
            set: { value in app.updateSettings { $0.options[keyPath: key] = value } }
        )) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let footer { Text(footer).font(.caption).foregroundStyle(.secondary) }
            }
        }
        .disabled(forcedOff)
    }
}

struct GameSettingsSheet: View {
    let app: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var palette

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    GameplayToggles(app: app)
                } footer: {
                    Text("These apply to every game. More options live in Settings.")
                }
            }
            .tint(palette.accent)
            .navigationTitle("Game settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
    }
}
