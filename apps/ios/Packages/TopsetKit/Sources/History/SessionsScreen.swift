import DesignSystem
import Store
import SwiftUI

/// Every workout with a lift, the lifter's own or a friend's, from "All 56 workouts": a rack with a plate for each, the
/// same switch the lift's page has, then the workouts by month.
struct SessionsScreen: View {
    let name: String
    /// Newest first.
    let rows: [SessionRows.Row]
    /// What the lift's number is; nil until it is read.
    let measure: LiftMeasure?
    var periods = ExerciseScreen.Period.allCases
    /// The lift's page's own, so the two always look back as far.
    @Binding var period: ExerciseScreen.Period
    /// Why a friend's rows have no weights.
    var note: String?

    /// All worked out when the range or the workouts change, never as the page scrolls.
    @State private var rack: LiftRack?
    @State private var shelves: [KettlebellShelf] = []
    @State private var months: [SessionMonth] = []

    /// What they are worked out from.
    private struct Asked: Equatable {
        let period: ExerciseScreen.Period
        let rows: [SessionRows.Row]
    }

    var body: some View {
        let light = TrailLight(at: .now)
        SkyPage(title: name, light: light) { place in
            SkyHeader(.plateRack(shelves), place: place, light: light) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: name).font(.topsetTitle3)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                        Text(verbatim: rack?.number ?? " ").numberStyle(.hero)
                        Text(verbatim: rack?.unit ?? " ").font(.topsetTitle2)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            } ground: {
                RackCaption("\(rack?.caption ?? " ")").foregroundStyle(light.groundInk)
            }
        } rest: {
            PeriodSwitch(periods: periods, period: $period)
            LazyVStack(alignment: .leading, spacing: Space.s5) {
                ForEach(months) { month in
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(verbatim: month.title).font(.topsetTitle3).foregroundStyle(Palette.ink)
                            .accessibilityAddTraits(.isHeader)
                        SessionRows(rows: month.rows)
                    }
                }
            }
            if let note {
                Text(verbatim: note)
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s4)
            }
        }
        .onChange(of: Asked(period: period, rows: rows), initial: true) {
            let fresh = LiftRack(rows, over: period, measure: measure)
            rack = fresh
            shelves = fresh.drawn
            months = SessionMonth.months(rows, since: period.start())
        }
    }
}
