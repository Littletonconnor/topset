import DesignSystem
import Store
import SwiftUI

/// Am I training enough? This week's sessions against the plan, as discs:
/// filled for a day lifted, a ring for a day planned, today marked.
struct WeekWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(label: "This week", systemImage: "calendar", tint: Palette.accentText, size: size, verdict: verdict)
        {
            VStack(alignment: .leading, spacing: Space.s3) {
                if let planned = data.plannedThisWeek {
                    WidgetNumber(value: "\(data.sessionsThisWeek) of \(planned)")
                } else {
                    WidgetNumber(
                        value: "\(data.sessionsThisWeek)", unit: data.sessionsThisWeek == 1 ? "session" : "sessions")
                }
                WeekDiscs(data: data, offset: 0, letters: size != .small)
            }
        }
    }

    private var verdict: Verdict {
        guard let planned = data.plannedThisWeek, planned > 0 else { return .neutral("This week") }
        let left = planned - data.sessionsThisWeek
        return left <= 0 ? .up("Week done") : .neutral("\(left) to go")
    }
}

/// One simple week. Filled is a day lifted; ‹ and › page back; a tap opens
/// History. Never lift or program names, so long names can't crowd it.
struct CalendarWidget: View {
    let data: HomeData
    let size: WidgetSizeClass
    let onOpen: () -> Void
    @State private var offset = 0

    var body: some View {
        WidgetTile(label: title, systemImage: "calendar", tint: Palette.accentText, size: size) {
            VStack(alignment: .leading, spacing: Space.s3) {
                if size != .small { pager }
                if size == .large {
                    ForEach((0..<4).reversed(), id: \.self) { back in
                        WeekDiscs(data: data, offset: offset - back, letters: back == 3)
                    }
                } else {
                    WeekDiscs(data: data, offset: offset, letters: size != .small)
                }
            }
            .contentShape(.rect)
            .onTapGesture(perform: onOpen)
        }
    }

    private var title: String { offset == 0 ? "This week" : "\(-offset) wk ago" }

    private var pager: some View {
        HStack {
            Button("Earlier week", systemImage: "chevron.left") { offset -= 1 }.disabled(offset <= -11)
            Spacer()
            Button("Later week", systemImage: "chevron.right") { offset += 1 }.disabled(offset >= 0)
        }
        .labelStyle(.iconOnly)
        .font(.callout.weight(.semibold))
        .foregroundStyle(Palette.ink2)
        .frame(minHeight: 28)
    }
}

/// Seven discs, Monday first, for the week `offset` weeks from this one.
struct WeekDiscs: View {
    let data: HomeData
    let offset: Int
    var letters = true

    var body: some View {
        let now = Calendar.iso.date(byAdding: .weekOfYear, value: offset, to: data.now) ?? data.now
        let week = WeekDays(containing: now, trainedOn: data.liftedOn)
        HStack(spacing: 0) {
            ForEach(Array(week.days.enumerated()), id: \.element.id) { index, day in
                VStack(spacing: 4) {
                    if letters { Text(day.letter).font(.topsetMicro).foregroundStyle(Palette.ink3) }
                    disc(day, planned: offset == 0 && data.plannedWeekdays.contains(index + 1))
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide)))
                .accessibilityValue(day.trained ? "Lifted" : "No workout")
            }
        }
    }

    private func disc(_ day: WeekDays.Day, planned: Bool) -> some View {
        Circle()
            .fill(day.trained ? Palette.accent : Palette.track)
            .overlay {
                if planned, !day.trained { Circle().strokeBorder(Palette.accentText, lineWidth: 2) }
                if day.isToday { Circle().strokeBorder(Palette.ink, lineWidth: 2).padding(-3) }
            }
            .frame(width: 18, height: 18)
    }
}
