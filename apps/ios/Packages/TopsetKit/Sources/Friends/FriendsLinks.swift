import Contracts
import DesignSystem
import Store
import SwiftUI

/// The foot of Friends: a row for each place a tap away. Past challenges,
/// strength beside friends, and last month.
struct FriendsLinks: View {
    let tab: FriendsTabRecord
    let challenges: ChallengesRecord
    /// Friends in last month, for the recap.
    var month: FriendsMonthRecord?

    struct Link: Identifiable, Equatable {
        let id: String
        let symbol: String
        let title: String
        let route: FriendsMoreRoute
    }

    /// The rows that have something behind them.
    static func links(tab: FriendsTabRecord, challenges: ChallengesRecord, month: String?) -> [Link] {
        var links: [Link] = []
        if !challenges.past.isEmpty || !challenges.trophies.isEmpty {
            links.append(
                Link(id: "past", symbol: "trophy", title: String(localized: "Past challenges"), route: .past))
        }
        if tab.people.contains(where: { !$0.me }) {
            links.append(
                Link(id: "strength", symbol: "dumbbell", title: String(localized: "Strength"), route: .strength))
        }
        if let month, let start = LocalDate.date(from: "\(month)-01", calendar: .iso) {
            links.append(
                Link(
                    id: "recap", symbol: "calendar", title: String(localized: "\(RecapText.monthName(start)) recap"),
                    route: .recap(start)))
        }
        return links
    }

    var body: some View {
        let links = Self.links(tab: tab, challenges: challenges, month: month?.month)
        if !links.isEmpty {
            VStack(spacing: 0) {
                ForEach(links) { link in
                    if link.id != links.first?.id { Divider().padding(.leading, 56) }
                    NavigationLink(value: link.route) {
                        HStack(spacing: Space.s3) {
                            Image(systemName: link.symbol)
                                .font(.topsetBody)
                                .foregroundStyle(Palette.ink2)
                                .frame(width: 28)
                                .accessibilityHidden(true)
                            Text(verbatim: link.title).font(.topsetBody).foregroundStyle(Palette.ink)
                            Spacer(minLength: Space.s2)
                            Chevron()
                        }
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: 52)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }
}

/// Where each row goes.
enum FriendsMoreRoute: Hashable {
    case strength, past
    /// The month recap for the month that starts on this day.
    case recap(Date)
}
