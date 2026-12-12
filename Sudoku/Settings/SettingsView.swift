import LagoonaKit
import SwiftUI

struct SettingsView: View {
    let app: AppModel

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showHowTo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                CoastHeader(scene: .settings, theme: app.settings.theme)
                heading("Theme")
                themePicker
                heading("Gameplay").padding(.top, 22)
                GameplayToggles(app: app)
                heading("Feel").padding(.top, 22)
                Toggle("Haptics", isOn: Binding(
                    get: { app.settings.haptics },
                    set: { value in app.updateSettings { $0.haptics = value } }
                ))
                .frame(minHeight: 48)
                heading("About Lagoona").padding(.top, 22)
                about
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .font(.system(.body, design: .rounded, weight: .medium))
        .foregroundStyle(palette.ink)
        .tint(palette.accent)
        .background(palette.ground.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .sheet(isPresented: $showHowTo) { IntroView(isReplay: true) { showHowTo = false } }
    }

    private func heading(_ text: String) -> some View {
        Text(text).displayFont(25).accessibilityAddTraits(.isHeader).padding(.bottom, 8)
    }

    @ViewBuilder
    private var themePicker: some View {
        let columns = typeSize >= .xxLarge
            ? [GridItem(.adaptive(minimum: 120), spacing: 12)]
            : Array(repeating: GridItem(.flexible(), spacing: 10), count: ThemeID.allCases.count)
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(ThemeID.allCases, id: \.self) { theme in themeCard(theme) }
        }
        .padding(.vertical, 10)
        Picker("Appearance", selection: Binding(
            get: { app.settings.effectiveAppearance },
            set: { value in app.updateSettings { $0.appearance = value } }
        )) {
            ForEach(Appearance.allCases, id: \.self) { Text($0.name).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Appearance")
        .disabled(app.settings.theme.isAlwaysDark)
        .padding(.top, 6)
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { showHowTo = true } label: {
                aboutLabel("How to play", symbol: "book")
            }
            Divider()
            Link(destination: URL(string: "https://hmndstudios.com/lagoona/support/")!) {
                aboutLabel("Support", symbol: "questionmark.circle")
            }
            Divider()
            Link(destination: URL(string: "https://hmndstudios.com/feedback/?app=sudoku")!) {
                aboutLabel("Send feedback", symbol: "bubble.left")
            }
            Divider()
            Link(destination: URL(string: "https://hmndstudios.com/lagoona/privacy/")!) {
                aboutLabel("Privacy policy", symbol: "hand.raised")
            }
            Divider()
            LabeledContent("Version", value: version).frame(minHeight: 48)
            Text("Puzzles and progress stay on this device. Links open in your browser.")
                .font(.footnote).foregroundStyle(palette.ink2)
        }
        .buttonStyle(.plain)
    }

    private func aboutLabel(_ label: String, symbol: String) -> some View {
        HStack {
            Label(label, systemImage: symbol)
            Spacer()
            Image(systemName: "chevron.right").font(.subheadline).accessibilityHidden(true)
        }
        .frame(minHeight: 48)
        .contentShape(.rect)
        .accessibilityLabel(label)
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    private func themeCard(_ theme: ThemeID) -> some View {
        let on = app.settings.theme == theme
        return Button {
            withAnimation(reduceMotion ? nil : .snappy) { app.updateSettings { $0.theme = theme } }
        } label: {
            VStack(spacing: 8) {
                Image(decorative: theme.coast)
                    .resizable().scaledToFit()
                    .clipShape(.rect(cornerRadius: 13))
                    .overlay {
                        if on {
                            RoundedRectangle(cornerRadius: 15)
                                .stroke(palette.accent, lineWidth: 3)
                                .padding(-2)
                        }
                    }
                Text(theme.name)
                    .font(.footnote.weight(on ? .heavy : .semibold))
                    .minimumScaleFactor(0.8)
            }
            .contentShape(.rect)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("\(theme.name) theme")
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}
