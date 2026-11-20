import LagoonaKit
import SwiftUI

struct ResultsView: View {
    let result: GameResult
    let app: AppModel
    let onClose: () -> Void

    @Environment(\.palette) private var palette
    @Environment(Router.self) private var router
    @State private var shownTime: TimeInterval = 0
    @State private var wave = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button("Close", systemImage: "xmark") { onClose(); router.goHome() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                Spacer()
                if result.isNewBest {
                    Label("\(result.previousBest == nil ? "FIRST SOLVE" : "NEW BEST") · \(result.puzzle.difficulty.name.uppercased())", systemImage: "star.fill")
                        .font(.system(size: 12, weight: .heavy))
                        .labelStyle(BadgeLabelStyle(iconColor: palette.accent))
                        .padding(.horizontal, 14).frame(height: 32)
                        .foregroundStyle(.white)
                        .background(palette.ink, in: .capsule)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(kicker).labelFont().foregroundStyle(palette.accentText)
                Text("Solved\(Text(".").foregroundStyle(palette.accent))")
                    .displayFont(56)
                    .accessibilityAddTraits(.isHeader)
            }
            MiniBoard(values: result.puzzle.solution.cells, givens: result.puzzle.givens, waveTrigger: wave)
                .frame(maxWidth: .infinity)
            HStack(spacing: 10) {
                tile("TIME", formatElapsed(shownTime), detail: deltaText, detailColor: palette.user)
                tile("MISTAKES", "\(result.mistakes)", detail: result.mistakes == 0 ? "Flawless" : nil)
                tile("HINTS", "\(result.hintsUsed)", detail: result.hintsUsed == 0 ? "None used" : nil)
            }
            Spacer(minLength: 0)
            VStack(spacing: 10) {
                Button { onClose(); router.nextPuzzle() } label: {
                    Text("Next puzzle").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent).controlSize(.extraLarge).tint(palette.accent).foregroundStyle(palette.onAccent)
                HStack(spacing: 10) {
                    ShareLink(item: shareText) {
                        Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass).controlSize(.large)
                    Button { onClose(); router.goHome() } label: { Text("Home").frame(maxWidth: .infinity) }
                        .buttonStyle(.glass).controlSize(.large)
                }
            }
        }
        .foregroundStyle(palette.ink)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(palette.ground.ignoresSafeArea())
        .task {
            wave += 1
            // Count the time up from zero.
            let steps = 30
            for s in 1...steps {
                try? await Task.sleep(for: .milliseconds(28))
                withAnimation(.snappy) { shownTime = result.elapsed * Double(s) / Double(steps) }
            }
        }
    }

    private var kicker: String {
        if let day = result.daily { return "DAILY · \(day.shortLabel.uppercased()) · \(result.puzzle.difficulty.name.uppercased())" }
        return result.puzzle.difficulty.name.uppercased()
    }

    private var deltaText: String? {
        guard let delta = result.deltaVsBest, result.hintsUsed == 0 else { return result.previousBest == nil ? "First solve" : nil }
        let sign = delta < 0 ? "−" : "+"
        return "\(sign)\(formatElapsed(abs(delta))) vs best"
    }

    private var shareText: String {
        var line = "Lagoona · \(result.puzzle.difficulty.name)"
        if let day = result.daily { line = "Lagoona daily · \(day.shortLabel) · \(result.puzzle.difficulty.name)" }
        return "\(line)\nSolved in \(formatElapsed(result.elapsed)) · \(counted(result.mistakes, "mistake")) · \(counted(result.hintsUsed, "hint"))"
    }

    private func tile(_ label: String, _ value: String, detail: String?, detailColor: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).labelFont().foregroundStyle(palette.ink2)
            Text(value).font(.digit(24, weight: .semibold)).contentTransition(.numericText())
            Text(detail ?? " ").font(.caption.weight(.bold)).foregroundStyle(detailColor ?? palette.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(palette.surface, in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

struct BadgeLabelStyle: LabelStyle {
    var iconColor: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.foregroundStyle(iconColor).font(.system(size: 12))
            configuration.title
        }
    }
}
