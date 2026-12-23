import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A day with more than one run or walk: the day's total, then each one by
/// the time it started, leading to its own page.
struct RunDayScreen: View {
    let day: RunDay
    /// The records a run or walk still holds, for its page.
    let records: (RunSummary) -> [RunsAndWalksPage.Record]
    @State private var opened: RunSummary?
    private let words = RunningWords()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                SceneCard(
                    day.outings.first?.exerciseID ?? "walk", title: Text(verbatim: title),
                    light: TrailLight(at: day.outings.first?.startedAt ?? day.date))
                Card {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: DistanceUnit.long.text(day.metres))
                            .numberStyle(.hero).foregroundStyle(Palette.ink)
                            .lineLimit(1).minimumScaleFactor(0.6)
                        Text(verbatim: words.day(day)).font(.topsetCallout).monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
                VStack(spacing: 0) {
                    ForEach(day.outings) { run in
                        if run.id != day.outings.first?.id {
                            Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                        }
                        Button {
                            opened = run
                        } label: {
                            RunListRow(run: run, longest: day.outings.map(\.metres).max() ?? 0, words: words)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .cardSurface()
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(title, after: 48)
        .background(Palette.bg)
        .navigationDestination(item: $opened) { run in
            RunScreen(run: run, records: records(run))
        }
    }

    private var title: String { day.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()) }
}
