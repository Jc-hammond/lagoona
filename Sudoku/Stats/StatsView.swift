import Charts
import LagoonaKit
import SwiftUI

struct StatsView: View {
    let app: AppModel

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var level: Difficulty?

    private var levels: [Difficulty?] {
        [nil, .easy, .medium, .hard, .expert] + (app.hasPlayedMaster ? [.master] : [])
    }

    var body: some View {
        let stats = app.stats(for: level)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                CoastHeader(scene: .stats, theme: app.settings.theme)
                difficultyPicker
                    .padding(.bottom, 6)
                let layout = typeSize >= .xxLarge
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                    : AnyLayout(HStackLayout(alignment: .bottom, spacing: 12))
                layout {
                    metric("Best without hints", stats.best.map(formatElapsed) ?? "—", size: 42)
                    metric("Average", stats.average.map(formatElapsed) ?? "—", size: 42)
                }
                Divider()
                layout {
                    metric("Solved", "\(stats.solved)")
                    metric("Win rate", stats.winRate.map { "\(Int(($0 * 100).rounded()))%" } ?? "—")
                }
                Divider()
                layout {
                    metric("Flawless", "\(stats.flawless)")
                    metric("Dailies solved", "\(stats.dailiesSolved)")
                }
                Divider()
                if stats.solved > 0 && stats.best == nil {
                    Text("Solves with hints count toward your average. Finish without hints to set a best time.")
                        .font(.subheadline).foregroundStyle(palette.ink2)
                }
                chart(stats)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .animation(reduceMotion ? .easeOut(duration: 0.15) : .snappy, value: level)
        }
        .background(palette.ground.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .toolbarVisibility(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private var difficultyPicker: some View {
        if levels.count <= 5 && typeSize < .xxLarge {
            Picker("Difficulty", selection: $level) {
                ForEach(levels, id: \.self) { l in Text(l?.name ?? "All").tag(l) }
            }
            .pickerStyle(.segmented)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(levels, id: \.self) { l in
                        let selected = l == level
                        Button {
                            withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .snappy) { level = l }
                        } label: {
                            Text(l?.name ?? "All")
                                .font(.subheadline.weight(.bold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .foregroundStyle(selected ? palette.onAccent : palette.ink)
                                .background(selected ? palette.accent : palette.surface, in: .capsule)
                                .overlay {
                                    if reduceTransparency && !selected {
                                        Capsule().strokeBorder(palette.cellLine, lineWidth: 1)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? [.isSelected] : [])
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func metric(_ label: String, _ value: String, size: CGFloat = 30) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.subheadline.weight(.semibold)).foregroundStyle(palette.ink2)
            Text(value).displayFont(size)
                .monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.6)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func chart(_ stats: Stats) -> some View {
        let solves = stats.recentSolves
        let bestHintFree = solves.filter(\.eligibleForBest).map(\.elapsed).min()
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(solves.isEmpty ? "Recent solves" : solves.count == 10 ? "Last 10 solves" : counted(solves.count, "solve")).displayFont(21)
                Spacer()
            }
            if solves.isEmpty {
                Text("Solve a puzzle to start your history.")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else if let only = solves.first, solves.count == 1 {
                Label(formatElapsed(only.elapsed) + (only.usedHint ? " · With hints" : " · Without hints"),
                      systemImage: "checkmark.circle").foregroundStyle(palette.ink2)
            } else {
                Chart {
                    ForEach(Array(solves.enumerated()), id: \.offset) { i, solve in
                        let isBest = solve.eligibleForBest && solve.elapsed == bestHintFree
                        let x = PlottableValue.value("Solve", i + 1)
                        let y = PlottableValue.value("Time", solve.elapsed)
                        AreaMark(x: x, y: y)
                            .foregroundStyle(LinearGradient(colors: [palette.user.opacity(0.18), .clear],
                                                            startPoint: .top, endPoint: .bottom))
                            .accessibilityHidden(true)
                        LineMark(x: x, y: y)
                            .foregroundStyle(palette.ink)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                        if isBest {
                            PointMark(x: x, y: y)
                                .symbolSize(72)
                                .foregroundStyle(palette.accent)
                        }
                    }
                    if let avg = stats.average {
                        RuleMark(y: .value("Average", avg))
                            .foregroundStyle(palette.ink2)
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                    }
                }
                .chartXAxis(.hidden)
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let seconds = value.as(Double.self) {
                                Text(formatElapsed(seconds)).font(.caption2.monospacedDigit())
                            }
                        }
                    }
                }
                .frame(height: 130)
                .accessibilityLabel("Last \(counted(solves.count, "solve time"))")
                HStack(spacing: 14) {
                    if bestHintFree != nil {
                        HStack(spacing: 6) { Circle().fill(palette.accent).frame(width: 10, height: 10); Text("Best") }
                    }
                    HStack(spacing: 6) { Rectangle().fill(palette.ink2).frame(width: 14, height: 2); Text("Average") }
                }
                .font(.caption.weight(.bold)).foregroundStyle(palette.ink2)
            }
        }
        .padding(.top, 8)
    }
}
