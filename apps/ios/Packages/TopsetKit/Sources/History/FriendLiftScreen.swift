import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's lift, opened from their page or a challenge on Friends. It
/// draws from the phone's copy and asks the server for a fresh one each time
/// it opens. History never links here: a lift's page there is the lifter's alone.
public struct FriendLiftScreen: View {
    let exerciseID: String
    let friendID: String

    @Environment(\.modelContext) private var context
    @Environment(SyncService.self) private var sync: SyncService?
    @Query private var states: [FriendsState]
    /// The friend, while they show this lift.
    @State private var friend: FriendRecord?
    @State private var color = PlateColor.red
    /// Whether the phone's friends have been read, so nobody is called gone before that.
    @State private var hasRead = false
    /// The lifter's own workouts with the lift, drawn behind.
    @State private var history: ExerciseHistory?
    @State private var outcome = FriendLiftsRead.reading
    /// Goes up to ask the server again.
    @State private var attempt = 0

    /// Told how each ask went, for a test.
    private let onAnswer: (FriendLiftsRead) -> Void

    public init(exerciseID: String, friendID: String) {
        self.init(exerciseID: exerciseID, friendID: friendID) { _ in }
    }

    init(exerciseID: String, friendID: String, onAnswer: @escaping (FriendLiftsRead) -> Void) {
        self.exerciseID = exerciseID
        self.friendID = friendID
        self.onAnswer = onAnswer
    }

    public var body: some View {
        // The reads sit on this stack, which is always there: SwiftUI never runs
        // the tasks of a view that draws nothing.
        ZStack {
            if hasRead, friend == nil {
                EmptyPage(
                    exerciseID, title: Text("This lift isn’t shared any more"),
                    detail: Text("What they share now is on their page."))
            } else {
                page
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.bg)
        .onChange(of: states.first?.version, initial: true) { read() }
        .task(id: exerciseID) { history = await ExerciseHistoryQuery.load(exerciseID, from: context.container) }
        .task(id: attempt) {
            outcome = .reading
            let answer = await sync?.refreshFriendLifts(exerciseID) ?? .needsAccount
            guard !Task.isCancelled else { return }
            outcome = answer
            onAnswer(answer)
        }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                SceneCard(
                    exerciseID, title: Text(verbatim: title),
                    detail: Catalog.exercise(exerciseID).map { Text(verbatim: $0.detail) }, size: .strip
                )
                .padding(.top, Space.s2)
                if let friend, let history {
                    FriendLiftPage(
                        exerciseID: exerciseID, friend: friend, color: color, history: history, outcome: outcome
                    ) {
                        attempt += 1
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(title, after: 64)
        .scrollEdgeEffectStyle(.hard, for: .top)
    }

    /// "Justin’s Back Squat".
    private var title: String { Self.title(friend?.firstName, lift: Catalog.name(exerciseID)) }

    static func title(_ name: String?, lift: String) -> String {
        name.map { String(localized: "\($0)’s \(lift)") } ?? lift
    }

    private func read() {
        let tab = states.first?.tab ?? .empty
        friend = Self.friend(friendID, showing: exerciseID, in: tab)
        color = FriendRecord.places(tab.people)[friendID].map(PlateColor.init(place:)) ?? .red
        hasRead = true
    }

    /// The friend, only while they show the lift.
    static func friend(_ id: String, showing exerciseID: String, in tab: FriendsTabRecord) -> FriendRecord? {
        tab.friends(training: exerciseID).first { $0.athleteID == id }
    }
}
