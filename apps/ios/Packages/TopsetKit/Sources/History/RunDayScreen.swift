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
    private let total: CardioEntry
    private let pieces: [CardioEntry]
    @State private var opened: RunDay?

    init(day: RunDay, all: [RunSummary]) {
        self.day = day
        self.all = all
        let unit = RunUnit(.current)
        // One kind adds up in miles; a ride and a walk share only their time.
        let isMixed = Set(day.outings.map { CardioGroup.of($0.exerciseID) }).count > 1
        total = CardioEntry(day, inTime: isMixed, unit: unit, now: .now)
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
                        Text(verbatim: [total.detail, total.under].compactMap { $0 }.joined(separator: " · "))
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

    private var title: String { day.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()) }
}
