import Contracts
import DesignSystem
import Store
import SwiftUI

/// One kind of challenge before it is sent: its picture with who is in it, how
/// it goes in three steps, what it is to and when it ends, then the button that asks them.
struct RaceHowPage: View {
    let kind: Race.Kind
    /// Everyone in it, the lifter first.
    let people: [FriendRecord]
    let colors: [String: PlateColor]
    let sides: [Race.Side]
    /// The lifts Raise the bar can be on.
    let lifts: RaceLifts
    let sync: SyncService
    let onSent: () -> Void

    @Environment(\.practice) private var practice
    @State private var aim: RaceAim
    @State private var dates: ChallengeDates
    /// On walks and runs, whoever covers less in a usual week starts further along.
    @State private var headStart = false
    @State private var prize = ""
    @State private var sending = false
    @State private var refusal: String?

    /// - Parameter wanted: the lift it was opened for, on until another is picked.
    init(
        kind: Race.Kind, people: [FriendRecord], colors: [String: PlateColor], sides: [Race.Side],
        lifts: RaceLifts, wanted: String? = nil, sync: SyncService, onSent: @escaping () -> Void
    ) {
        self.kind = kind
        self.people = people
        self.colors = colors
        self.sides = sides
        self.lifts = lifts
        self.sync = sync
        self.onSent = onSent
        _aim = State(
            initialValue: kind == .lift ? RaceAim(exerciseID: lifts.first(wanted: wanted)) : .usual(kind))
        _dates = State(initialValue: ChallengeDates(days: kind.usualDays, fewest: kind.fewestDays))
    }

    private var friends: [FriendRecord] { people.filter { !$0.me } }
    private var names: [String] { friends.map(\.firstName) }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                VStack(spacing: Space.s4) {
                    Card { RaceSteps(kind: kind, aim: aim, isGroup: friends.count > 1) }
                    RaceAimCard(kind: kind, aim: $aim, lifts: lifts, isGroup: friends.count > 1)
                    if kind == .distance, !friends.isEmpty {
                        HeadStartCard(isOn: $headStart, people: people, days: dates.days)
                    }
                    VStack(alignment: .leading, spacing: Space.s2) {
                        ChallengeDatesCard(dates: $dates)
                        if friends.count > 1 {
                            Text("Starts once everyone has answered, or after 3 days with whoever’s in.")
                                .font(.topsetFootnote)
                                .foregroundStyle(Palette.ink2)
                                .padding(.horizontal, Space.s4)
                        }
                    }
                    PlayingForRow(prize: $prize)
                }
                .padding(Space.s4)
            }
        }
        // The sky runs up behind the bar.
        .scrollEdgeEffectHidden(true, for: .top)
        .ignoresSafeArea(edges: .top)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        .safeAreaBar(edge: .bottom) { sendBar }
        .aboveGuideCard()
        .practiceSpot(.racePicked)
        .cue(.selection, trigger: aim)
    }

    private var hero: some View {
        let light = TrailLight(at: .now)
        return VStack(spacing: Space.s1) {
            Text(verbatim: RaceText.name(kind, aim: aim)).font(.topsetTitle1).accessibilityAddTraits(.isHeader)
            Text(verbatim: RaceText.between(names)).font(.topsetBody)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .trailInk(light)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Space.s5)
        // Clear of the back button.
        .padding(.top, 68)
        .padding(.bottom, Self.picture)
        .background {
            RacePicture(
                kind: kind, sides: started, game: RaceGame(aim: aim),
                ready: kind == .workouts || kind == .distance || kind == .firstMiles,
                place: .underWords(height: Self.picture), light: light, faceSize: 40)
        }
    }

    private static let picture: CGFloat = 220

    /// With anyone's head start already on the trail.
    private var started: [Race.Side] {
        guard headStart, kind == .distance else { return sides }
        let starts = RaceText.headStarts(people, days: dates.days)
        return sides.map { side in
            var side = side
            side.headStart = starts[side.id] ?? 0
            return side
        }
    }

    private var sendBar: some View {
        VStack(spacing: Space.s2) {
            if let refusal {
                Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.attention)
            }
            PrimaryButton(names.isEmpty ? String(localized: "Pick a friend") : RaceText.challenge(names), detail: nil) {
                send()
            }
            .working(sending)
            .disabled(names.isEmpty)
            .practiceRing(.sendRace)
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    private func send() {
        guard practice == nil else { return onSent() }
        var spec = ChallengeSpecRecord(kind, aim: aim, friends: friends.map(\.athleteID), dates: dates)
        spec.headStart = kind == .distance && headStart
        spec.playingFor = PlayingForRow.sent(prize)
        sending = true
        Task { [spec] in
            refusal = RaceText.refusal(await sync.startChallenge(spec))
            sending = false
            if refusal == nil { onSent() }
        }
    }
}

extension ChallengeSpecRecord {
    /// A new challenge as it was set up, with only what its kind is played to.
    init(_ kind: Race.Kind, aim: RaceAim, friends: [String], dates: ChallengeDates) {
        self.init(
            id: "chl_\(ULID.make())", kind: kind.challenge, friendIDs: friends, exerciseID: aim.exerciseID,
            starts: .dates, startsOn: dates.startsOn, endsOn: dates.endsOn, goalM: aim.metres, target: aim.target,
            loadLb: aim.loadLb)
    }
}
