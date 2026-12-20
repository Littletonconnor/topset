import Contracts
import DesignSystem
import Store
import SwiftUI

/// Below This week, one card of links instead of long lists: lifts compared
/// with friends, their latest workouts, running clubs and past challenges.
/// Each opens its own screen, so the tab stays one screen tall with any
/// number of friends.
struct FriendsMoreCard: View {
    let tab: FriendsTabRecord
    let challenges: ChallengesRecord
    let clubs: ClubsRecord
    /// Friends in last month, for the recap row.
    var month: FriendsMonthRecord?

    private struct Row {
        let title: LocalizedStringKey
        let detail: String?
        let symbol: String
        let route: FriendsMoreRoute
    }

    private var rows: [Row] {
        var rows: [Row] = []
        if !tab.strength.isEmpty {
            let detail = FriendsText.liftCount(tab.strength.count)
            rows.append(Row(title: "Strength", detail: detail, symbol: "chart.bar", route: .strength))
        }
        if !tab.latest.isEmpty {
            let detail = FriendsText.latestDetail(tab.latest.first)
            let symbol = "figure.strengthtraining.traditional"
            rows.append(Row(title: "Latest workouts", detail: detail, symbol: symbol, route: .latest))
        }
        let symbol = "figure.run"
        rows.append(
            Row(
                title: "Running clubs",
                detail: ClubText.row(clubs) ?? String(localized: "Run a monthly miles goal together"), symbol: symbol,
                route: .clubs))
        if let month, let start = LocalDate.date(from: "\(month.month)-01", calendar: .iso) {
            let name = MonthRecapText.monthName(start)
            let detail = String(localized: "Your month and friends’ awards")
            rows.append(Row(title: "\(name) recap", detail: detail, symbol: "calendar", route: .recap(start)))
        }
        if !challenges.past.isEmpty || !challenges.trophies.isEmpty {
            rows.append(Row(title: "Past challenges", detail: nil, symbol: "trophy", route: .past))
        }
        return rows
    }

    var body: some View {
        let rows = rows
        if !rows.isEmpty {
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Divider().padding(.leading, 52) }
                    NavigationLink(value: row.route) {
                        HStack(spacing: Space.s3) {
                            Image(systemName: row.symbol)
                                .foregroundStyle(Palette.accent)
                                .frame(width: 24)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.title).font(.topsetBody).foregroundStyle(Palette.ink)
                                if let detail = row.detail {
                                    Text(verbatim: detail)
                                        .font(.topsetFootnote)
                                        .foregroundStyle(Palette.ink2)
                                        .lineLimit(1)
                                }
                            }
                            Spacer(minLength: Space.s2)
                            Chevron()
                        }
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: 52)
                        .contentShape(.rect)
                        .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }
}

/// Where a row of the card goes.
enum FriendsMoreRoute: Hashable {
    case strength, latest, clubs, past
    /// The month recap for the month that starts on this day.
    case recap(Date)
}
