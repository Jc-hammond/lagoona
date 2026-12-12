import LagoonaKit
import SwiftUI

/// Each destination gets a different crop of the selected coast. The artwork
/// fades before it reaches the controls and never determines the title height.
struct CoastHeader: View {
    enum Scene: String {
        case daily = "Daily"
        case stats = "Stats"
        case settings = "Settings"
        case newGame = "New game"
        case solved = "Solved"

        var crop: CGFloat {
            switch self {
            case .daily: 0.88
            case .stats: 0.58
            case .settings: 0.22
            case .newGame: 0.76
            case .solved: 0.82
            }
        }
    }

    let scene: Scene
    let theme: ThemeID
    var subtitle: String? = nil
    var close: (() -> Void)? = nil

    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.verticalSizeClass) private var verticalSize

    var body: some View {
        let compact = typeSize.isAccessibilitySize || verticalSize == .compact
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(scene.rawValue)\(Text(".").foregroundStyle(palette.accent))")
                    .displayFont(scene == .solved ? 48 : scene == .newGame ? 32 : 38, weight: .heavy)
                    .accessibilityLabel(scene.rawValue)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(.subheadline.weight(.bold))
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let close {
                Button("Close", systemImage: "xmark", action: close)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                    .tint(palette.ink)
            }
        }
        .foregroundStyle(palette.ink)
        .padding(.vertical, 10)
        .frame(minHeight: compact ? nil : scene == .newGame ? 84 : 106)
        .background {
            if !compact && contrast != .increased {
                GeometryReader { proxy in
                    let size = proxy.size
                    let side = max(size.width, size.height)
                    Image(decorative: theme.coast)
                        .resizable()
                        .frame(width: side, height: side)
                        .offset(y: -(side - size.height) * scene.crop)
                        .frame(width: size.width, height: size.height, alignment: .top)
                        .clipped()
                        .opacity(palette.isDark && !theme.isAlwaysDark ? 0.35 : 1)
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0.2),
                                                      .init(color: .black, location: 0.92)],
                                             startPoint: .leading, endPoint: .trailing))
                        .mask(LinearGradient(colors: [.clear, .black, .black, .clear],
                                             startPoint: .top, endPoint: .bottom))
                }
                .padding(.horizontal, -20)
                .allowsHitTesting(false)
            }
        }
    }
}
