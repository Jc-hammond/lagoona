import LagoonaKit
import SwiftUI

struct SettingsView: View {
    let app: AppModel

    @Environment(\.palette) private var palette
    @State private var showHowTo = false

    var body: some View {
        Form {
            Section("Theme") {
                HStack(spacing: 8) {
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
                .disabled(app.settings.theme.isAlwaysDark)
            }
            Section("Gameplay") { GameplayToggles(app: app) }
            Section("Feel") {
                Toggle("Haptics", isOn: Binding(
                    get: { app.settings.haptics },
                    set: { value in app.updateSettings { $0.haptics = value } }
                ))
                Button("How to play") { showHowTo = true }
            }
            Section("About") {
                LabeledContent("Version", value: version)
            }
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
            withAnimation(.snappy) { app.updateSettings { $0.theme = theme } }
        } label: {
            VStack(spacing: 8) {
                HStack(spacing: 1) {
                    Text("5").font(.digit(22, weight: .bold)).foregroundStyle(p.ink)
                    Text("7").font(.digit(22)).foregroundStyle(p.user)
                }
                Capsule().fill(p.accent).frame(width: 28, height: 6)
                Text(theme.name).font(.system(size: 11, weight: .heavy)).foregroundStyle(p.ink)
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
