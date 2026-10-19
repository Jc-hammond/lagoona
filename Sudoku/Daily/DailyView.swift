import LagoonaKit
import SwiftUI

struct DailyView: View {
    let app: AppModel

    @Environment(Router.self) private var router
    @Environment(\.palette) private var palette
    @State private var month: DayKey?

    private var shownMonth: DayKey { month ?? app.today.firstOfMonth }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Daily").font(.display(36)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    HStack(spacing: 0) {
                        Button("Previous month", systemImage: "chevron.left") { step(-1) }
                            .disabled(shownMonth <= DailyChallenges.firstDay.firstOfMonth)
                        Button("Next month", systemImage: "chevron.right") { step(1) }
                            .disabled(shownMonth >= app.today.firstOfMonth)
                    }
                    .labelStyle(.iconOnly)
                    .font(.system(size: 16, weight: .semibold))
                    .buttonStyle(.plain)
                    .frame(width: 96, height: 44)
                    .glassEffect(.regular.interactive(), in: .capsule)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(monthTitle).font(.system(size: 20, weight: .semibold, design: .rounded))
                    Spacer()
                    Text("\(solvedCount) of \(availableCount) solved").font(.subheadline.weight(.bold)).foregroundStyle(palette.ink2)
                }
                calendar
                legend
                todayCard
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

    private func step(_ months: Int) {
        withAnimation(.snappy) { month = shownMonth.addingMonths(months) }
    }

    private var monthTitle: String {
        shownMonth.date.formatted(Date.FormatStyle(timeZone: TimeZone(identifier: "UTC")!).month(.wide).year())
    }

    private var days: [DayKey] { (0..<shownMonth.daysInMonth).map { shownMonth.adding(days: $0) } }
    private var availableCount: Int { days.filter { app.isDailyAvailable($0) }.count }
    private var solvedCount: Int { days.filter { app.dailyStatus($0) == .solved }.count }

    private var calendar: some View {
        let leading = shownMonth.weekday - 1
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
        return VStack(spacing: 6) {
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(["S", "M", "T", "W", "T", "F", "S"].enumerated()), id: \.offset) { _, d in
                    Text(d).font(.caption.weight(.heavy)).foregroundStyle(palette.ink2)
                }
            }
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(0..<leading, id: \.self) { _ in Color.clear.frame(height: 42) }
                ForEach(days, id: \.self) { day in dayCell(day) }
            }
        }
        .padding(12)
        .background(palette.surface, in: .rect(cornerRadius: 26))
    }

    private func dayCell(_ day: DayKey) -> some View {
        let status = app.dailyStatus(day)
        let (fill, text): (Color, Color) = switch status {
        case .today: (palette.isDark ? palette.accent : palette.ink, palette.isDark ? palette.onAccent : .white)
        case .solved: (palette.accent, palette.onAccent)
        case .started: (palette.surface, palette.ink)
        case .notPlayed: (palette.peer, palette.ink2)
        case .future, .unavailable: (.clear, palette.ink.opacity(0.32))
        }
        return Button { router.openDaily(day, fromTab: .daily) } label: {
            Text("\(day.day)")
                .font(.digit(15, weight: status == .solved || status == .today ? .bold : .semibold))
                .foregroundStyle(text)
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(fill, in: .rect(cornerRadius: 13))
                .overlay {
                    if status == .started {
                        RoundedRectangle(cornerRadius: 13).strokeBorder(palette.boxLine, lineWidth: 1.5)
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
        HStack(spacing: 16) {
            legendItem(palette.accent, "Solved")
            legendItem(palette.surface, "Started", stroke: true)
            legendItem(palette.peer, "Not played")
        }
        .padding(.horizontal, 4)
        .accessibilityHidden(true)
    }

    private func legendItem(_ color: Color, _ title: String, stroke: Bool = false) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4).fill(color).frame(width: 12, height: 12)
                .overlay { if stroke { RoundedRectangle(cornerRadius: 4).strokeBorder(palette.boxLine, lineWidth: 1.5) } }
            Text(title).font(.caption.weight(.bold)).foregroundStyle(palette.ink2)
        }
    }

    private var todayCard: some View {
        let today = app.today
        let status = app.dailyStatus(today)
        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TODAY · \(today.date.formatted(Date.FormatStyle(timeZone: TimeZone(identifier: "UTC")!).weekday(.wide)).uppercased())")
                    .font(.label).foregroundStyle(palette.accent)
                Text(DailyChallenges.difficulty(for: today).name).font(.display(28)).foregroundStyle(.white)
                Text(status == .solved ? "Solved. See you tomorrow." : "Same puzzle for everyone").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            Button { router.openDaily(today, fromTab: .daily) } label: {
                Image(systemName: status == .solved ? "checkmark" : "play.fill").font(.system(size: 22, weight: .bold))
                    .frame(width: 64, height: 64)
            }
            .buttonStyle(.glassProminent).buttonBorderShape(.circle).tint(palette.accent).foregroundStyle(palette.onAccent)
            .accessibilityLabel(status == .solved ? "Today's daily solved" : "Play today's challenge")
        }
        .padding(20)
        .background(palette.isDark ? palette.surface : palette.ink, in: .rect(cornerRadius: 28))
        .overlay(alignment: .bottomTrailing) {
            Text("\(today.day)").font(.display(140)).foregroundStyle(palette.accent.opacity(0.14))
                .fixedSize()
                .offset(x: -96, y: 44).allowsHitTesting(false).accessibilityHidden(true)
        }
        .clipShape(.rect(cornerRadius: 28))
    }
}
