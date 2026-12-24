import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A lift's page switched to a friend: their dots in their colour with the
/// lifter's own in grey behind, then their last time and level. In percent
/// while the friend keeps weights private.
struct FriendLiftPage: View {
    let friendID: String
    /// The lifter's own workouts with the lift.
    let history: ExerciseHistory

    @Query private var stored: [FriendLiftsState]
    @Query private var states: [FriendsState]
    @State private var period: ExerciseScreen.Period = .sixMonths
    @State private var lift: FriendLift?
    @State private var friend: FriendRecord?
    @State private var color = PlateColor.red
    @State private var sharesWeights = true
    @State private var selected: LiftDots.Dot?

    init(exerciseID: String, friendID: String, history: ExerciseHistory) {
        self.friendID = friendID
        self.history = history
        _stored = Query(filter: #Predicate<FriendLiftsState> { $0.id == exerciseID })
    }

    /// What the charts are worked out from.
    private struct Asked: Equatable {
        let friendID: String
        let period: ExerciseScreen.Period
        let readAt: Date?
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            if let lift {
                LiftDotsCard(
                    // A friend's workouts go back 6 months.
                    period: $period, periods: [.threeMonths, .sixMonths], lift: lift.theirs, behind: lift.own,
                    color: color.line, selected: $selected)
                facts(lift)
                if let note = Self.note(friend?.firstName ?? "", weights: sharesWeights, own: lift.own != nil) {
                    Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s1)
                }
            } else if stored.isEmpty, let friend {
                Text("\(friend.firstName)’s workouts show here once you’re online.")
                    .font(.topsetBody).foregroundStyle(Palette.ink2)
            }
        }
        .task(id: Asked(friendID: friendID, period: period, readAt: stored.first?.updatedAt)) { await load() }
    }

    private func load() async {
        let people = states.first?.tab.people ?? []
        friend = people.first { $0.athleteID == friendID }
        color = PlateColor(place: FriendRecord.places(people)[friendID] ?? 1)
        guard let record = stored.first?.lifts?.friends.first(where: { $0.athleteID == friendID }) else {
            lift = nil
            return
        }
        let fresh = await FriendLift.make(record, own: history, since: period.start())
        // Cancelled when another face is tapped, so a slow one never lands late.
        guard !Task.isCancelled else { return }
        sharesWeights = record.weights
        selected = nil
        lift = fresh
    }

    @ViewBuilder
    private func facts(_ lift: FriendLift) -> some View {
        let rows = [
            (title: String(localized: "Last time"), value: lift.lastTime),
            (title: String(localized: "Level"), value: lift.level),
        ].filter { $0.value != nil }
        if !rows.isEmpty {
            VStack(spacing: 0) {
                ForEach(rows, id: \.title) { row in
                    if row.title != rows.first?.title { Divider().padding(.leading, Space.s4) }
                    LabeledContent {
                        Text(verbatim: row.value ?? "").font(.topsetHeadline).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    } label: {
                        Text(verbatim: row.title).font(.topsetBody).foregroundStyle(Palette.ink)
                    }
                    .padding(.horizontal, Space.s4)
                    .frame(minHeight: 52)
                }
            }
            .cardSurface()
        }
    }

    /// "Your own dots are grey. Riley keeps weights private, so this is in percent."
    static func note(_ name: String, weights: Bool, own: Bool) -> String? {
        let lines = [
            own ? String(localized: "Your own dots are grey.") : nil,
            weights ? nil : String(localized: "\(name) keeps weights private, so this is in percent."),
        ].compactMap { $0 }
        return lines.isEmpty ? nil : lines.joined(separator: " ")
    }
}
