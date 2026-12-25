import Contracts
import DesignSystem
import Store
import SwiftUI

/// The foot of Friends: the way to past challenges, once there is one.
struct FriendsLinks: View {
    let challenges: ChallengesRecord

    struct Link: Identifiable, Equatable {
        let id: String
        let symbol: String
        let title: String
        let route: FriendsMoreRoute
    }

    /// The rows that have something behind them.
    static func links(challenges: ChallengesRecord) -> [Link] {
        var links: [Link] = []
        if !challenges.past.isEmpty || !challenges.trophies.isEmpty {
            links.append(
                Link(id: "past", symbol: "trophy", title: String(localized: "Past challenges"), route: .past))
        }
        return links
    }

    var body: some View {
        let links = Self.links(challenges: challenges)
        if !links.isEmpty {
            VStack(spacing: 0) {
                ForEach(links) { link in
                    if link.id != links.first?.id { Divider().padding(.leading, 56) }
                    NavigationLink(value: link.route) {
                        HStack(spacing: Space.s3) {
                            Image(systemName: link.symbol)
                                .font(.topsetBody)
                                .foregroundStyle(Palette.ink2)
                                .inFixedShape()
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
    case past
}
