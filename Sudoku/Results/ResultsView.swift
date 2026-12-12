import LagoonaKit
import SwiftUI

struct ResultsView: View {
    let result: GameResult
    let app: AppModel
    let onHome: () -> Void
    let onNextPuzzle: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.displayScale) private var displayScale
    @State private var showShareOptions = false
    @State private var wave = 0
    @State private var shareImage: Image?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView {
                summary
            }
            .scrollBounceBehavior(.basedOnSize)
            actions
        }
        .foregroundStyle(palette.ink)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(palette.ground.ignoresSafeArea())
        .task {
            shareImage = renderShareCard()
            wave += 1
        }
        .sheet(isPresented: $showShareOptions) {
            dailyShareOptions
                .presentationDetents(typeSize >= .xxLarge ? [.large] : [.medium, .large])
        }
    }

    private var dailyShareOptions: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(verbatim: result.shareText)
                        .font(.body)
                        .lineSpacing(5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(palette.surface, in: .rect(cornerRadius: 18))
                    ShareLink(item: result.shareText) {
                        Label("Share challenge link", systemImage: "link").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent).controlSize(.large)
                    .tint(palette.accent).foregroundStyle(palette.onAccent)
                    if let shareImage {
                        ShareLink(item: shareImage, message: Text(result.shareText),
                                  preview: SharePreview(shareHeadline, image: shareImage)) {
                            Label("Share result card", systemImage: "photo").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass).controlSize(.large)
                    }
                }
                .padding(20)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(palette.ground.ignoresSafeArea())
            .navigationTitle("Share daily")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close sharing", systemImage: "xmark") { showShareOptions = false }
                        .labelStyle(.iconOnly)
                }
            }
        }
        .foregroundStyle(palette.ink)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button("Close", systemImage: "xmark") { onHome() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                Spacer()
                if result.isNewBest {
                    Label("\(result.previousBest == nil ? "PERSONAL BEST" : "NEW BEST") · \(result.puzzle.difficulty.name.uppercased())", systemImage: "star.fill")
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
                    .displayFont(56).lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
            }
            MiniBoard(values: result.puzzle.solution.cells, givens: result.puzzle.givens, waveTrigger: wave)
                .frame(maxWidth: .infinity)
            let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                tile("TIME", formatElapsed(result.elapsed), detail: deltaText, detailColor: palette.user)
                tile("MISTAKES", "\(result.mistakes)", detail: result.isFlawless ? "Flawless" : nil)
                tile("HINTS", "\(result.hintsUsed)", detail: result.hintsUsed == 0 ? "None used" : nil)
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button { onNextPuzzle() } label: {
                Text("Next puzzle").font(.headline).frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent).controlSize(.extraLarge).tint(palette.accent).foregroundStyle(palette.onAccent)
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                if result.daily != nil {
                    Button { showShareOptions = true } label: {
                        Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass).controlSize(.large)
                } else if let shareImage {
                    ShareLink(
                        item: shareImage,
                        message: Text(result.shareText),
                        preview: SharePreview(shareHeadline, image: shareImage)
                    ) {
                        Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass).controlSize(.large)
                } else {
                    ShareLink(item: result.shareText) {
                        Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass).controlSize(.large)
                }
                Button { onHome() } label: { Text("Home").frame(maxWidth: .infinity) }
                    .buttonStyle(.glass).controlSize(.large)
            }
        }
    }

    private var kicker: String {
        if let day = result.daily { return (result.isReplay ? "REPLAY · " : "DAILY · ") + "\(day.shortLabel.uppercased()) · \(result.puzzle.difficulty.name.uppercased())" }
        return result.puzzle.difficulty.name.uppercased()
    }

    private var deltaText: String? {
        if result.isReplay { return "Replay" }
        guard let delta = result.deltaVsBest else { return nil }
        let sign = delta < 0 ? "−" : "+"
        return "\(sign)\(formatElapsed(abs(delta))) vs best"
    }

    private var shareHeadline: String {
        if let day = result.daily { return "Lagoona daily · \(day.shortLabel) · \(result.puzzle.difficulty.name)" }
        return "Lagoona · \(result.puzzle.difficulty.name)"
    }

    private func renderShareCard() -> Image? {
        let card = ShareResultCard(result: result, kicker: kicker, palette: palette)
        let renderer = ImageRenderer(content: card)
        renderer.scale = max(2, displayScale)
        guard let uiImage = renderer.uiImage else { return nil }
        return Image(uiImage: uiImage)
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

/// Spoiler-free share card rendered to an image: shows the solved pattern without revealing any digits.
private struct ShareResultCard: View {
    let result: GameResult
    let kicker: String
    let palette: Palette

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Lagoona\(Text(".").foregroundStyle(palette.accent))")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Spacer()
                if result.isNewBest {
                    Label(result.previousBest == nil ? "PERSONAL BEST" : "NEW BEST", systemImage: "star.fill")
                        .font(.system(size: 11, weight: .heavy))
                        .labelStyle(BadgeLabelStyle(iconColor: palette.accent))
                        .padding(.horizontal, 12).frame(height: 28)
                        .foregroundStyle(.white)
                        .background(palette.ink, in: .capsule)
                }
            }
            Text(kicker)
                .font(.system(size: 11, weight: .heavy).width(.expanded))
                .foregroundStyle(palette.accentText)

            // Spoiler-free 9×9 pattern: givens vs. player-solved cells, with no digits.
            VStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { br in
                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { bc in
                            VStack(spacing: 2) {
                                ForEach(0..<3, id: \.self) { r in
                                    HStack(spacing: 2) {
                                        ForEach(0..<3, id: \.self) { c in
                                            let index = (br * 3 + r) * 9 + bc * 3 + c
                                            let isGiven = result.puzzle.givens[index] != 0
                                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                                .fill(isGiven ? palette.peer : palette.accent.opacity(0.85))
                                                .frame(width: 26, height: 26)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(10)
            .background(palette.surface, in: .rect(cornerRadius: 18, style: .continuous))
            .frame(maxWidth: .infinity)

            HStack(spacing: 10) {
                stat("TIME", formatElapsed(result.elapsed))
                stat("MISTAKES", "\(result.mistakes)")
                stat("HINTS", "\(result.hintsUsed)")
            }
        }
        .padding(24)
        .frame(width: 360)
        .foregroundStyle(palette.ink)
        .background(palette.ground)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10, weight: .heavy).width(.expanded))
                .foregroundStyle(palette.ink2)
            Text(value)
                .font(.digit(22, weight: .bold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(palette.surface, in: .rect(cornerRadius: 14))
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
