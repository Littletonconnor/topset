import Contracts
import DesignSystem
import SwiftUI

/// The top of a friend's page: your two faces, and under each what they have
/// done this week and how many challenges they have won against the other.
struct YouAndFriend: View {
    let me: Race.Side
    let friend: Race.Side
    /// Whether this friend shows their week.
    let sharesDays: Bool
    let record: HeadToHeadRecord?
    /// "Friends since September".
    let lines: [String]

    @Environment(\.dynamicTypeSize) private var typeSize

    /// One thing compared: both figures and what they count.
    struct Row: Identifiable, Equatable {
        let id: String
        let mine: String
        let theirs: String
    }

    static func rows(me: Race.Side, friend: Race.Side, sharesDays: Bool, record: HeadToHeadRecord?) -> [Row] {
        var rows: [Row] = []
        if sharesDays {
            rows.append(
                Row(
                    id: String(localized: "Workouts this week"), mine: "\(me.done) of \(me.planned)",
                    theirs: "\(friend.done) of \(friend.planned)"))
            if me.metres + friend.metres > 0 {
                rows.append(
                    Row(
                        id: String(localized: "Walked and run"), mine: FriendsText.distance(me.metres),
                        theirs: FriendsText.distance(friend.metres)))
            }
        }
        if let record, record.won + record.lost + record.tied > 0 {
            rows.append(
                Row(id: String(localized: "Challenges won"), mine: "\(record.won)", theirs: "\(record.lost)"))
        }
        return rows
    }

    var body: some View {
        let rows = Self.rows(me: me, friend: friend, sharesDays: sharesDays, record: record)
        VStack(spacing: Space.s4) {
            HStack(alignment: .top) {
                face(me, name: String(localized: "You"))
                face(friend, name: friend.firstName)
            }
            if !rows.isEmpty {
                VStack(spacing: 0) {
                    ForEach(rows) { row in
                        if row.id != rows.first?.id { Divider().padding(.leading, Space.s4) }
                        line(row)
                    }
                }
                .cardSurface()
            }
            if !lines.isEmpty {
                Text(verbatim: lines.joined(separator: " · "))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Space.s2)
    }

    private func face(_ side: Race.Side, name: String) -> some View {
        VStack(spacing: Space.s2) {
            RaceFace(side: side, size: 72)
            Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func line(_ row: Row) -> some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(spacing: Space.s1) {
                    label(row)
                    HStack { figures(row.mine, row.theirs) }
                }
            } else {
                HStack(spacing: Space.s2) {
                    figure(row.mine)
                    label(row).fixedSize()
                    figure(row.theirs)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(row.id): you \(row.mine), \(friend.firstName) \(row.theirs)"))
    }

    @ViewBuilder
    private func figures(_ mine: String, _ theirs: String) -> some View {
        figure(mine)
        figure(theirs)
    }

    private func figure(_ text: String) -> some View {
        Text(verbatim: text).numberStyle(.md).foregroundStyle(Palette.ink).frame(maxWidth: .infinity)
    }

    private func label(_ row: Row) -> some View {
        Text(verbatim: row.id).font(.topsetFootnote).foregroundStyle(Palette.ink2)
    }
}
