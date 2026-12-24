import Contracts
import DesignSystem
import SwiftUI

/// The trail everyone is on this week, with how far the lifter has been and their place.
struct WeekTrail: View {
    let week: FriendsWeek
    let people: [FriendRecord]
    let faceSize: CGFloat
    var named = false

    var body: some View {
        // Read as the screen draws: the light changes over hours, not while you look.
        let light = TrailLight(at: .now)
        let me = people.first(where: \.me)?.athleteID
        TrailStrip(
            walkers: week.walkers, me: me, light: light, faceSize: faceSize
        ) { walker in
            let person = people.first { $0.athleteID == walker.id }
            FriendFace(
                id: walker.id, name: person?.displayName ?? "", me: person?.me ?? false, size: faceSize,
                color: week.colors[walker.id])
        }
        .overlay(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                if let own = TrailStanding.own(week, me: me) { Text(verbatim: own).font(.topsetHeadline) }
                if named { Text("this week").font(.topsetFootnote) }
            }
            .trailInk(light)
            .inFixedShape()
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
        }
    }
}
