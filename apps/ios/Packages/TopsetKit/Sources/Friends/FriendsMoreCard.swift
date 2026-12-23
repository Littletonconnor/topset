import Contracts
import DesignSystem
import Store
import SwiftUI

/// At the foot of Friends, a picture for each place that is a tap away:
/// lifts compared with friends, their latest workouts, the month recap and
/// past races. Two to a row, so the screen stays short with any number of friends.
struct FriendsMoreCard: View {
    let tab: FriendsTabRecord
    let challenges: ChallengesRecord
    /// Friends in last month, for the recap.
    var month: FriendsMonthRecord?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: Space.s3, alignment: .top),
            count: typeSize.isAccessibilitySize ? 1 : 2)
        LazyVGrid(columns: columns, spacing: Space.s3) {
            if let board = tab.strength.first {
                PictureLink(
                    title: "Strength", detail: FriendsText.liftCount(tab.strength.count),
                    route: FriendsMoreRoute.strength
                ) { light in LiftScene(board.exerciseID, light: light, across: 0.6, share: 0.6) }
            }
            if let latest = tab.latest.first {
                PictureLink(
                    title: "Latest workouts", detail: FriendsText.latestDetail(latest), route: FriendsMoreRoute.latest
                ) { light in LiftScene(FriendScene.exerciseID(latest), light: light, across: 0.6, share: 0.6) }
            }
            if let month, let start = LocalDate.date(from: "\(month.month)-01", calendar: .iso) {
                PictureLink(
                    title: "\(RecapText.monthName(start)) recap", detail: String(localized: "Your month and awards"),
                    route: FriendsMoreRoute.recap(start)
                ) { light in people(month.people.map { ($0.athleteID, $0.displayName, $0.me) }, light: light) }
            }
            if !challenges.past.isEmpty || !challenges.trophies.isEmpty {
                PictureLink(title: "Past races", detail: nil, route: FriendsMoreRoute.past) { light in
                    TrailStrip(walkers: [], light: light, faceSize: 0, underWords: true) { _ in EmptyView() }
                        .overlay(alignment: .bottom) { trophies.padding(.bottom, Space.s4) }
                }
            }
        }
    }

    /// Up to three of the month's faces, standing together.
    private func people(_ people: [(id: String, name: String, me: Bool)], light: TrailLight) -> some View {
        let colors = FriendsWeek.colors(tab.people)
        let shown = people.prefix(3)
        return TrailStrip(
            walkers: shown.enumerated().map { TrailWalker(id: $1.id, metres: 1000 + Double($0) * 1500) },
            me: shown.first(where: \.me)?.id, light: light,
            faceSize: 30, underWords: true
        ) { walker in
            if let person = shown.first(where: { $0.id == walker.id }) {
                FriendFace(id: person.id, name: person.name, me: person.me, size: 30, color: colors[person.id])
            }
        }
    }

    /// Up to three of the lifter's trophies; a flag before the first.
    private var trophies: some View {
        HStack(spacing: -Space.s2) {
            if challenges.trophies.isEmpty { TrophyPlate("flag.checkered", color: .blue, size: 60) }
            ForEach(challenges.trophies.prefix(3)) { trophy in
                TrophyPlate(
                    ChallengeText.trophySymbol(trophy.kind), color: ChallengeText.trophyColor(trophy.kind), size: 60)
            }
        }
    }
}

/// Where each picture goes.
enum FriendsMoreRoute: Hashable {
    case strength, latest, past
    /// The month recap for the month that starts on this day.
    case recap(Date)
}
