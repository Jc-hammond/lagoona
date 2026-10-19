import Charts
import LagoonaKit
import SwiftUI

struct StatsView: View {
    let app: AppModel

    @Environment(\.palette) private var palette
    @State private var level: Difficulty? = .medium

    private var levels: [Difficulty?] {
        [nil, .easy, .medium, .hard, .expert] + (app.hasPlayedMaster ? [.master] : [])
    }

    var body: some View {
        let stats = app.stats(for: level)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Stats").font(.display(36)).accessibilityAddTraits(.isHeader)
                Picker("Difficulty", selection: $level) {
                    ForEach(levels, id: \.self) { l in Text(l?.name ?? "All").tag(l) }
                }
                .pickerStyle(.segmented)
                .padding(.bottom, 4)

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("BEST TIME").font(.label).foregroundStyle(palette.ink2)
                        Text(stats.best.map(formatElapsed) ?? "—").font(.digit(52, weight: .bold)).contentTransition(.numericText())
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("AVERAGE").font(.label).foregroundStyle(palette.ink2)
                        Text(stats.average.map(formatElapsed) ?? "—").font(.digit(22, weight: .semibold)).contentTransition(.numericText())
                    }
                    .padding(.bottom, 4)
                }
                .padding(.horizontal, 20).padding(.vertical, 18)
                .background(palette.surface, in: .rect(cornerRadius: 26))
                .accessibilityElement(children: .combine)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    tile("SOLVED", "\(stats.solved)")
                    tile("WIN RATE", stats.winRate.map { "\(Int(($0 * 100).rounded()))%" } ?? "—")
                    tile("FLAWLESS", "\(stats.flawless)")
                    tile("DAILIES SOLVED", "\(stats.dailiesSolved)")
                }
                chart(stats)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .animation(.snappy, value: level)
        }
        .background(palette.ground.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .toolbarVisibility(.hidden, for: .navigationBar)
    }

    private func tile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.label).foregroundStyle(palette.ink2)
            Text(value).font(.digit(26, weight: .semibold)).contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(palette.surface, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    private func chart(_ stats: Stats) -> some View {
        let times = stats.recentTimes
        let best = times.min()
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Last 10 solves").font(.headline)
                Spacer()
                Text("minutes").font(.caption.weight(.bold)).foregroundStyle(palette.ink2)
            }
            if times.isEmpty {
                Text("Solve a puzzle to start your history.")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                Chart {
                    ForEach(Array(times.enumerated()), id: \.offset) { i, t in
                        BarMark(x: .value("Solve", i + 1), y: .value("Minutes", t / 60))
                            .foregroundStyle(t == best ? palette.accent : palette.boxLine)
                            .clipShape(.rect(topLeadingRadius: 6, topTrailingRadius: 6))
                    }
                    if let avg = stats.average {
                        RuleMark(y: .value("Average", avg / 60))
                            .foregroundStyle(palette.ink2)
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                    }
                }
                .chartXAxis(.hidden)
                .chartYAxis { AxisMarks(position: .leading) }
                .frame(height: 130)
                .accessibilityLabel("Last \(times.count) solve times")
                HStack(spacing: 14) {
                    HStack(spacing: 6) { RoundedRectangle(cornerRadius: 3).fill(palette.accent).frame(width: 10, height: 10); Text("Best") }
                    HStack(spacing: 6) { Rectangle().fill(palette.ink2).frame(width: 14, height: 2); Text("Average") }
                }
                .font(.caption.weight(.bold)).foregroundStyle(palette.ink2)
            }
        }
        .padding(18)
        .background(palette.surface, in: .rect(cornerRadius: 26))
    }
}
