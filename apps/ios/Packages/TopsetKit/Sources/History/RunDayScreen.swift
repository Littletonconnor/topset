import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A day with more than one run, ride or class: the day's total, then each one
/// by the time it started, leading to its own page.
struct RunDayScreen: View {
    let day: RunDay
    /// Every piece of cardio, for the records each one still holds.
    let all: [RunSummary]
    /// "Monday, Dec 21".
    private let title: String
    private let total: CardioEntry
    /// "2 walks · 1:00:00 · 24:00 /mi".
    private let detail: String
    private let pieces: [CardioEntry]
    @State private var opened: RunDay?

    init(day: RunDay, all: [RunSummary]) {
        self.day = day
        self.all = all
        title = day.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
        let unit = RunUnit(.current)
        // One kind adds up in miles; a ride and a walk share only their time.
        let isMixed = Set(day.outings.map { CardioGroup.of($0.exerciseID) }).count > 1
        total = CardioEntry(day, inTime: isMixed, unit: unit, now: .now)
        detail = [total.title, day.seconds.map(timeText), total.under].compactMap { $0 }.joined(separator: " · ")
        pieces = day.outings.map { CardioEntry(piece: $0, inTime: isMixed, unit: unit) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                SceneCard(
                    day.outings.first?.exerciseID ?? RunExercises.walk, title: Text(verbatim: title),
                    light: TrailLight(at: day.outings.first?.startedAt ?? day.date))
                Card {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        if let value = total.value {
                            Text(verbatim: value)
                                .numberStyle(.hero).foregroundStyle(Palette.ink)
                                .lineLimit(1).minimumScaleFactor(0.6)
                        }
                        Text(verbatim: detail)
                            .font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
                CardioRows(days: pieces) { opened = $0 }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(title, after: 48)
        .background(Palette.bg)
        .opensCardio($opened, among: all)
    }
}
