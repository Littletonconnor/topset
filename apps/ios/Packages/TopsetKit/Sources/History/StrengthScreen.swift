import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// How strong the lifter is on one lift, opened from the card at the top of
/// its page: a rack with a bar for each level, theirs in blue and friends on
/// their own. It is all worked out on this phone, so it is complete without friends.
struct StrengthScreen: View {
    let exerciseID: String
    /// Read again after a change made here; the card shows it too.
    @Binding var own: OwnStrength

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.addFriendsLink) private var addFriends
    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    @State private var sheet: StrengthSheet?
    @State private var rated = 0

    /// What the page shows, kept and worked out again only when something in it changes. The first frame makes its own.
    @State private var page: Page?

    private struct Page {
        let lift: LiftStanding
        let details: LifterDetails
        let colors: [String: PlateColor]
        let hasFriends: Bool
    }

    var body: some View {
        let light = TrailLight(at: .now)
        let inputs = StandingInputs(own: own, athlete: athletes.first, friends: states.first?.version)
        let page = page ?? makePage(inputs)
        GeometryReader { proxy in
            StrengthPage(
                lift: page.lift, colors: page.colors, offersFriends: addFriends != nil && !page.hasFriends,
                light: light, top: proxy.safeAreaInsets.top, onOpen: { sheet = $0 }, onRate: rate
            )
            .ignoresSafeArea(edges: .top)
        }
        .background(typeSize.isAccessibilitySize ? Palette.bg : light.ground)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .cue(.selection, trigger: rated)
        .onChange(of: inputs, initial: true) { self.page = makePage(inputs) }
        .sheet(item: $sheet) {
            StrengthSheetView(
                sheet: $0, details: page.details,
                actions: .init(colors: page.colors, addFriends: addFriends, onSaved: { Task { await read() } }))
        }
    }

    private func makePage(_ inputs: StandingInputs) -> Page {
        let tab = states.first?.tab ?? .empty
        let details = inputs.details
        return Page(
            lift: LiftStanding(exerciseID, own: own.lift, details: details, tab: tab), details: details,
            colors: FriendRecord.places(tab.people).mapValues(PlateColor.init(place:))
                .merging([LiftStanding.alone: .blue]) { $1 },
            hasFriends: tab.people.contains { !$0.me })
    }

    private func read() async { own = await OwnStrength.load(exerciseID, from: context.container) }

    /// One tap on how hard a set was, saved on the set itself.
    private func rate(_ set: OwnStrength.Unrated, rpe: Double) {
        rated += 1
        let log = WorkoutLog(context: context)
        guard let lift = log.rate(setID: set.setID, rpe: rpe) else { return }
        Task {
            await read()
            await log.refigure([lift])
        }
    }
}
