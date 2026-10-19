import SwiftUI

/// Three cards: rules, notes, mistakes & hints. Shown once on first launch and from How to play.
struct IntroView: View {
    var isReplay = false
    let onDone: () -> Void

    @Environment(\.palette) private var palette
    @State private var page = 0

    private struct Card {
        let kicker: String, title: String, body: String
    }

    private let cards = [
        Card(kicker: "WELCOME TO LAGOONA", title: "One to nine, once each.",
             body: "Fill the grid so every row, every column and every 3×3 box holds the numbers 1 to 9 exactly once."),
        Card(kicker: "NOTES", title: "Pencil it in.",
             body: "Turn on Notes to jot down candidates, or long-press a number to note it without switching. Notes tidy themselves as you solve."),
        Card(kicker: "MISTAKES & HINTS", title: "Slip-ups happen.",
             body: "A wrong number turns orange. Three mistakes ends the round, but you get one second chance. Stuck? Every game has three hints."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Button(isReplay ? "Done" : "Skip") { onDone() }
                    .buttonStyle(.glass)
                    .font(.body.weight(.heavy))
            }
            .padding(.horizontal, 24)
            TabView(selection: $page) {
                ForEach(cards.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 12) {
                        illustration(i)
                            .frame(maxWidth: .infinity, minHeight: 340)
                        Text(cards[i].kicker).labelFont().foregroundStyle(palette.accentText)
                        Text(cards[i].title).displayFont(34).accessibilityAddTraits(.isHeader)
                        Text(cards[i].body).font(.body.weight(.semibold)).foregroundStyle(palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 24)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            HStack {
                HStack(spacing: 6) {
                    ForEach(cards.indices, id: \.self) { i in
                        Capsule().fill(i == page ? palette.ink : palette.boxLine)
                            .frame(width: i == page ? 26 : 8, height: 8)
                    }
                }
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: page)
                .accessibilityElement().accessibilityLabel("Page \(page + 1) of \(cards.count)")
                Spacer()
                Button {
                    if page < cards.count - 1 { withAnimation(.snappy) { page += 1 } } else { onDone() }
                } label: {
                    Text(page < cards.count - 1 ? "Next" : isReplay ? "Got it" : "Let's play")
                        .font(.headline).padding(.horizontal, 12)
                }
                .buttonStyle(.glassProminent).controlSize(.extraLarge).tint(palette.accent).foregroundStyle(palette.onAccent)
            }
            .padding(.horizontal, 24)
        }
        .padding(.vertical, 16)
        .foregroundStyle(palette.ink)
        .background(palette.ground.ignoresSafeArea())
    }

    @ViewBuilder
    private func illustration(_ i: Int) -> some View {
        switch i {
        case 0:
            VStack(spacing: 28) {
                Image("IntroIcon")
                    .resizable().scaledToFit().frame(width: 176, height: 176)
                    .clipShape(.rect(cornerRadius: 40))
                    .shadow(color: palette.ink.opacity(0.28), radius: 25, y: 24)
                    .phaseAnimator([false, true]) { v, up in v.offset(y: up ? -8 : 0).rotationEffect(.degrees(up ? 2 : -2)) } animation: { _ in .easeInOut(duration: 2) }
                HStack(spacing: 1) {
                    ForEach(1...9, id: \.self) { d in
                        Text("\(d)").font(.digit(16, weight: .semibold))
                            .frame(width: 30, height: 30)
                            .background(d == 2 ? palette.accent : palette.surface)
                    }
                }
                .clipShape(.rect(cornerRadius: 8, style: .continuous))
                .padding(2)
                .background(palette.boxLine, in: .rect(cornerRadius: 10, style: .continuous))
            }
            .accessibilityHidden(true)
        case 1:
            VStack(spacing: 14) {
                Grid(horizontalSpacing: 2, verticalSpacing: 2) {
                    ForEach(0..<3, id: \.self) { r in
                        GridRow {
                            ForEach(0..<3, id: \.self) { c in
                                let digit = ["8", "", "3", "", "", "6", "1", "", "9"][r * 3 + c]
                                let center = r == 1 && c == 1
                                ZStack {
                                    center ? palette.selected : palette.surface
                                    if center {
                                        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                                            ForEach(0..<3, id: \.self) { nr in
                                                GridRow {
                                                    ForEach(1...3, id: \.self) { nc in
                                                        let n = nr * 3 + nc
                                                        Text([2, 4, 5, 7].contains(n) ? "\(n)" : " ")
                                                            .font(.digit(15, weight: .semibold))
                                                            .foregroundStyle(palette.ink2)
                                                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                                                    }
                                                }
                                            }
                                        }
                                        .padding(6)
                                        Rectangle().strokeBorder(palette.ring, lineWidth: 3)
                                    } else {
                                        Text(digit).font(.digit(34, weight: .semibold))
                                    }
                                }
                                .frame(width: 72, height: 72)
                            }
                        }
                    }
                }
                .clipShape(.rect(cornerRadius: 19, style: .continuous))
                .padding(3)
                .background(palette.boxLine, in: .rect(cornerRadius: 22, style: .continuous))
                Label("NOTES ON", systemImage: "pencil").font(.caption.weight(.heavy))
                    .padding(.horizontal, 14).frame(height: 30)
                    .foregroundStyle(palette.onAccent).background(palette.accent, in: .capsule)
            }
            .accessibilityHidden(true)
        default:
            VStack(spacing: 22) {
                HStack(spacing: 22) {
                    VStack(spacing: 8) {
                        Text("4").font(.digit(54)).underline(color: palette.error).foregroundStyle(palette.error)
                            .frame(width: 96, height: 96).background(palette.errorBackground, in: .rect(cornerRadius: 20))
                        Text("Wrong number").font(.footnote.weight(.bold)).foregroundStyle(palette.ink2)
                    }
                    VStack(spacing: 8) {
                        Text("3").font(.digit(54)).foregroundStyle(palette.user)
                            .frame(width: 96, height: 96).background(palette.selected, in: .rect(cornerRadius: 20))
                            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(palette.ring, lineWidth: 3) }
                        Label("Hint", systemImage: "lightbulb").font(.footnote.weight(.bold)).foregroundStyle(palette.ink2)
                    }
                }
                HStack(spacing: 6) {
                    Capsule().fill(palette.error).frame(width: 26, height: 8)
                    Capsule().fill(palette.boxLine).frame(width: 26, height: 8)
                    Capsule().fill(palette.boxLine).frame(width: 26, height: 8)
                }
            }
            .accessibilityHidden(true)
        }
    }
}
