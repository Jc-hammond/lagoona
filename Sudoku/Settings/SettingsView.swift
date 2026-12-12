import LagoonaKit
import SwiftUI

struct SettingsView: View {
    let app: AppModel

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showHowTo = false

    var body: some View {
        Form {
            Section("Theme") {
                let columns = typeSize.isAccessibilitySize
                    ? [GridItem(.adaptive(minimum: 124), spacing: 8)]
                    : Array(repeating: GridItem(.flexible(), spacing: 8), count: ThemeID.allCases.count)
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(ThemeID.allCases, id: \.self) { theme in themeCard(theme) }
                }
                .listRowInsets(EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10))
                Picker("Appearance", selection: Binding(
                    get: { app.settings.effectiveAppearance },
                    set: { value in app.updateSettings { $0.appearance = value } }
                )) {
                    ForEach(Appearance.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Appearance")
                .disabled(app.settings.theme.isAlwaysDark)
            }
            Section("Gameplay") { GameplayToggles(app: app) }
            Section("Feel") {
                Toggle("Haptics", isOn: Binding(
                    get: { app.settings.haptics },
                    set: { value in app.updateSettings { $0.haptics = value } }
                ))
            }
            Section {
                Button { showHowTo = true } label: {
                    Label("How to play", systemImage: "book")
                }
                Link(destination: URL(string: "https://hmndstudios.com/lagoona/support/")!) {
                    Label("Support", systemImage: "questionmark.circle")
                }
                Link(destination: URL(string: "https://hmndstudios.com/feedback/?app=sudoku")!) {
                    Label("Send feedback", systemImage: "bubble.left")
                }
                Link(destination: URL(string: "https://hmndstudios.com/lagoona/privacy/")!) {
                    Label("Privacy policy", systemImage: "hand.raised")
                }
                LabeledContent("Version", value: version)
            } header: {
                Text("About Lagoona")
            } footer: {
                Text("Puzzles and progress stay on this device. Links open in your browser.")
            }
            .tint(palette.accentText)
        }
        .tint(palette.accent)
        .scrollContentBackground(.hidden)
        .background(palette.ground.ignoresSafeArea())
        .navigationTitle("Settings")
        .sheet(isPresented: $showHowTo) { IntroView(isReplay: true) { showHowTo = false } }
    }

    /// "1.0 (4)", from the bundle.
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    private func themeCard(_ theme: ThemeID) -> some View {
        let p = Palette.of(theme, dark: theme.isAlwaysDark)
        let on = app.settings.theme == theme
        return Button {
            withAnimation(reduceMotion ? nil : .snappy) { app.updateSettings { $0.theme = theme } }
        } label: {
            VStack(spacing: 8) {
                Image(decorative: theme.coast)
                    .resizable().scaledToFit()
                    .clipShape(.rect(cornerRadius: 12))
                    .padding(.horizontal, 4)
                    .padding(.top, 5)
                Capsule().fill(p.accent).frame(width: 28, height: 6)
                Text(theme.name).font(.caption2.weight(.heavy)).foregroundStyle(p.ink)
                    .minimumScaleFactor(0.8)
                    .padding(.bottom, 7)
            }
            .frame(maxWidth: .infinity, minHeight: 92)
            .background(p.ground, in: .rect(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(on ? palette.accent : p.ink.opacity(0.12), lineWidth: on ? 3 : 1)
            }
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("\(theme.name) theme")
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}
