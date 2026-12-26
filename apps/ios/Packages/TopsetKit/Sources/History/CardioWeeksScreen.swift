import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Every run, ride or class of a page under its week, from "All 14 runs".
struct CardioWeeksScreen: View {
    let page: CardioPage
    @State private var opened: RunDay?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Space.s5) {
                SceneCard(
                    page.runs.first?.exerciseID ?? RunExercises.outdoor,
                    title: Text(verbatim: (page.kind?.noun ?? .workout).count(page.runs.count)), size: .strip)
                ForEach(CardioWeekList.weeks(page.days, today: LocalDate.string(for: .now))) { week in
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(verbatim: week.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            .padding(.horizontal, Space.s1)
                            .accessibilityAddTraits(.isHeader)
                        CardioRows(days: week.days) { opened = $0 }
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: page.kind?.title ?? String(localized: "Cardio")))
        .navigationBarTitleDisplayMode(.inline)
        .opensCardio($opened, among: page.runs)
    }
}
