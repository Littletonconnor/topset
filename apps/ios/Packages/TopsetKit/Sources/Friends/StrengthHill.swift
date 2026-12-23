import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// One lift's levels as a hill, with each person's face on theirs and the
/// lift's name over the sky. Someone with no level yet isn't on it. At the
/// largest text sizes only the name is left, and the rows under it say the rest.
struct StrengthHill: View {
    struct Person: Equatable, Identifiable {
        let id: String
        let name: String
        var me = false
        let level: String?
        var color: PlateColor?
    }

    let exerciseID: String
    /// The lifter first, so they stand in front.
    let people: [Person]

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let light = TrailLight(at: .now)
        if typeSize.isAccessibilitySize {
            Text(verbatim: Catalog.name(exerciseID))
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
                .padding([.horizontal, .top], Space.s4)
                .accessibilityAddTraits(.isHeader)
        } else {
            LevelHill(
                levels: Self.levels, standers: Self.standers(people), me: people.first(where: \.me)?.id, light: light
            ) {
                stander in
                if let person = people.first(where: { $0.id == stander.id }) {
                    FriendFace(id: person.id, name: person.name, me: person.me, size: 32, color: person.color)
                }
            }
            .frame(height: 184)
            .overlay(alignment: .topLeading) {
                Text(verbatim: Catalog.name(exerciseID))
                    .font(.topsetTitle3)
                    .trailInk(light)
                    .frame(maxWidth: 220, alignment: .leading)
                    .padding(Space.s4)
                    .accessibilityAddTraits(.isHeader)
            }
        }
    }

    static let levels = LiftLevel.Level.allCases.map { FriendsText.level($0.rawValue) }

    /// Whoever has a level, on it.
    static func standers(_ people: [Person]) -> [LevelStander] {
        people.compactMap { person in
            guard let level = person.level.flatMap(LiftLevel.Level.init(rawValue:)),
                let step = LiftLevel.Level.allCases.firstIndex(of: level)
            else { return nil }
            return LevelStander(id: person.id, level: step)
        }
    }
}
