import Contracts
import DesignSystem
import SwiftUI

/// On a friend's page: the two of you in a table, a column each: the week, the last three months and the challenges
/// won against each other.
struct YouAndFriend: View {
    let me: Race.Side
    let friend: Race.Side
    /// Whether this friend shows their week.
    let sharesDays: Bool
    let record: HeadToHeadRecord?
    /// Workouts in the last three months, once they are counted.
    var months: Months?
    /// "2 runs together this month", which is the same for both.
    var together: String?

    @Environment(\.dynamicTypeSize) private var typeSize

    /// One thing compared: both figures and what they count.
    struct Row: Identifiable, Equatable {
        let id: String
        let mine: String
        let theirs: String
    }

    /// How many workouts each has done.
    struct Months: Equatable {
        let mine: Int
        let theirs: Int
    }

    var rows: [Row] {
        var rows: [Row] = []
        if sharesDays {
            rows.append(
                Row(
                    id: String(localized: "This week"), mine: "\(me.done) of \(me.planned)",
                    theirs: "\(friend.done) of \(friend.planned)"))
            if let months {
                rows.append(
                    Row(
                        id: String(localized: "Last 3 months"), mine: "\(months.mine)",
                        theirs: "\(months.theirs)"))
            }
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

    /// Wide enough for "12.4 mi" at the reader's text size.
    @ScaledMetric(relativeTo: .headline) private var column: CGFloat = 78

    var body: some View {
        let rows = self.rows
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: Space.s2) {
                VStack(spacing: 0) {
                    if !typeSize.isAccessibilitySize { names }
                    ForEach(rows) { row in
                        if row.id != rows.first?.id { Divider().padding(.leading, Space.s4) }
                        line(row)
                    }
                }
                .padding(.vertical, Space.s1)
                .cardSurface()
                if let together {
                    Text(verbatim: together)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s4)
                }
            }
        }
    }

    private var names: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            name(String(localized: "You"), me)
            name(friend.firstName, friend)
        }
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s2)
        .accessibilityHidden(true)
    }

    private func name(_ name: String, _ side: Race.Side) -> some View {
        Text(verbatim: name)
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(side.color == .black ? Palette.ink2 : side.color.line)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: column)
    }

    @ViewBuilder
    private func line(_ row: Row) -> some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: row.id).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Text("You: \(row.mine)")
                    Text(verbatim: "\(friend.firstName): \(row.theirs)")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 0) {
                    Text(verbatim: row.id).font(.topsetBody)
                    Spacer(minLength: Space.s2)
                    Text(verbatim: row.mine).frame(width: column)
                    Text(verbatim: row.theirs).frame(width: column)
                }
            }
        }
        .font(.topsetHeadline)
        .monospacedDigit()
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(row.id): you \(row.mine), \(friend.firstName) \(row.theirs)"))
    }
}
