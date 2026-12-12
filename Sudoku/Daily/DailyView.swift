import LagoonaKit
import SwiftUI

struct DailyView: View {
    let app: AppModel

    @Environment(Router.self) private var router
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var month: DayKey?

    private var shownMonth: DayKey { month ?? app.today.firstOfMonth }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CoastHeader(scene: .daily, theme: app.settings.theme)
                // Month switcher: the arrows sit next to the month they change.
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(monthTitle).displayFont(25)
                            .contentTransition(.numericText())
                        Text(counted(availableCount, "puzzle") + " available")
                            .font(.subheadline.weight(.bold)).foregroundStyle(palette.ink2)
                    }
                    Spacer()
                    // Only worth showing once there's another month to visit.
                    if canGoBack || canGoForward {
                        GlassEffectContainer(spacing: 8) {
                            HStack(spacing: 8) {
                                monthButton("Previous month", "chevron.left", enabled: canGoBack) { step(-1) }
                                monthButton("Next month", "chevron.right", enabled: canGoForward) { step(1) }
                            }
                        }
                    }
                }
                calendar
                legend
                Divider()
                DailyPuzzleRow(app: app) { router.openDaily($0, fromTab: .daily) }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(palette.ground.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .foregroundStyle(palette.ink)
    }

    private var canGoBack: Bool { shownMonth > DailyChallenges.firstDay.firstOfMonth }
    private var canGoForward: Bool { shownMonth < app.today.firstOfMonth }

    private func monthButton(_ label: String, _ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 44, height: 44)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .foregroundStyle(palette.ink.opacity(enabled ? 1 : 0.3))
        .glassEffect(enabled ? .regular.interactive() : .regular, in: .circle)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private func step(_ months: Int) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .snappy) { month = shownMonth.addingMonths(months) }
    }

    private var monthTitle: String {
        shownMonth.date.formatted(Date.FormatStyle(timeZone: TimeZone(identifier: "UTC")!).month(.wide).year())
    }

    private var days: [DayKey] { (0..<shownMonth.daysInMonth).map { shownMonth.adding(days: $0) } }
    private var availableCount: Int { days.filter { app.isDailyAvailable($0) }.count }

    private var calendar: some View {
        let leading = shownMonth.weekday - 1
        let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)
        return VStack(spacing: 6) {
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(["S", "M", "T", "W", "T", "F", "S"].enumerated()), id: \.offset) { _, d in
                    Text(d).font(.caption.weight(.heavy)).foregroundStyle(palette.ink2)
                }
            }
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(0..<leading, id: \.self) { _ in Color.clear.frame(height: 44) }
                ForEach(days, id: \.self) { day in dayCell(day) }
            }
        }
        .padding(.vertical, 6)
    }

    private func dayCell(_ day: DayKey) -> some View {
        let status = app.dailyStatus(day)
        let (fill, text): (Color, Color) = switch status {
        case .today: (palette.ink, palette.ground)
        case .solved: (palette.accent, palette.onAccent)
        case .started, .notPlayed: (.clear, palette.ink)
        case .future, .unavailable: (.clear, palette.ink.opacity(0.32))
        }
        return Button { router.openDaily(day, fromTab: .daily) } label: {
            Text("\(day.day)")
                .font(.digit(17, weight: status == .solved || status == .today ? .bold : .semibold))
                .foregroundStyle(text)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
                .background(fill, in: .circle)
                .overlay {
                    if status == .solved {
                        Image(systemName: "checkmark").font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(text).frame(maxHeight: .infinity, alignment: .bottom)
                            .padding(.bottom, 3).accessibilityHidden(true)
                    }
                    if status == .started {
                        Circle().strokeBorder(palette.accentText, lineWidth: 1.5)
                        Circle().fill(palette.user).frame(width: 6, height: 6).frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 5)
                    }
                }
        }
        .buttonStyle(PressScaleStyle())
        .disabled(!app.isDailyAvailable(day))
        .accessibilityLabel("\(day.longLabel), \(DailyChallenges.difficulty(for: day).name), \(statusName(status))")
    }

    private func statusName(_ s: DailyStatus) -> String {
        switch s {
        case .solved: "solved"
        case .started: "started"
        case .notPlayed: "not played"
        case .today: "today"
        case .future: "not yet available"
        case .unavailable: "unavailable"
        }
    }

    private var legend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) { legendItems }
            VStack(alignment: .leading, spacing: 6) { legendItems }
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var legendItems: some View {
        if shownMonth == app.today.firstOfMonth && app.dailyStatus(app.today) == .today {
            legendItem(palette.ink, "Today")
        }
        legendItem(.clear, "In progress", stroke: true)
        legendItem(palette.accent, "Solved")
    }

    private func legendItem(_ color: Color, _ title: String, stroke: Bool = false) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 11, height: 11)
                .overlay { if stroke { Circle().strokeBorder(palette.accentText, lineWidth: 1.5) } }
            Text(title).font(.caption.weight(.bold)).foregroundStyle(palette.ink2)
        }
    }
}
