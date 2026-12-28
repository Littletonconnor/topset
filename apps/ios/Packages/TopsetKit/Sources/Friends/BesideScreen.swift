import Contracts
import DesignSystem
import Store
import SwiftUI

/// The lifter beside one friend: trophies on two blocks, then weeks, new bests
/// and every record they both have, the better one in bold.
struct BesideScreen: View {
    let friendID: String
    let sync: SyncService

    @State private var starting: RaceStart?

    var body: some View {
        let light = TrailLight(at: .now)
        LeadersReader { leaders in
            let pair = leaders.trophies.filter { $0.person.me || $0.id == friendID }.paired()
            if let me = leaders.me, let friend = leaders.person(friendID) {
                LeaderPage(
                    title: String(localized: "You and \(friend.name)"), light: light,
                    backdrop: .land(
                        LeaderGap(pair) == .open
                            ? .firstTrophy(.page, foot: 60, under: Space.s5)
                            : .podium(.page, foot: 60, under: Space.s5))
                ) {
                    LeaderPodium(ranked: pair, size: .page, light: light)
                        .padding(.top, Space.s8)
                        .padding(.bottom, Space.s5)
                        .accessibilityElement()
                        .accessibilityLabel("Trophies")
                        .accessibilityValue(Text("You \(me.won), \(friend.name) \(friend.won)"))
                } rest: {
                    lines(leaders, me: me, friend: friend)
                }
                .safeAreaBar(edge: .bottom) {
                    LeaderButton(
                        title: String(localized: "Challenge \(friend.name)"), systemImage: "flag.checkered"
                    ) { starting = RaceStart(friendID: friend.id) }
                }
            }
        }
        .background(Palette.bg)
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $starting) { RaceStartSheet(start: $0, sync: sync) }
    }

    @ViewBuilder
    private func lines(_ leaders: Leaders, me: Leaders.Person, friend: Leaders.Person) -> some View {
        let all = BesideLine.all(leaders, me: me, friend: friend)
        section("Last 3 months", all.filter { $0.part == .training }, me, friend)
        section("Lifts you both do", all.filter { $0.part == .lifts }, me, friend)
        section("Cardio", all.filter { $0.part == .cardio }, me, friend)
    }

    @ViewBuilder
    private func section(
        _ title: LocalizedStringKey, _ lines: [BesideLine], _ me: Leaders.Person, _ friend: Leaders.Person
    ) -> some View {
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel(title)
                VStack(spacing: 0) {
                    names(me, friend)
                    ForEach(lines) { line in
                        Divider().padding(.leading, Space.s4)
                        row(line, friend)
                    }
                }
                .cardSurface()
            }
        }
    }

    /// Whose figures each side holds. VoiceOver reads both names on every row instead.
    private func names(_ me: Leaders.Person, _ friend: Leaders.Person) -> some View {
        HStack(spacing: Space.s2) {
            LeaderFace(person: me, size: 28)
            Text("You")
            Spacer(minLength: Space.s4)
            Text(verbatim: friend.name)
            LeaderFace(person: friend, size: 28)
        }
        .font(.topsetHeadline)
        .foregroundStyle(Palette.ink)
        .maxLines(1)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .accessibilityHidden(true)
    }

    private func row(_ line: BesideLine, _ friend: Leaders.Person) -> some View {
        HStack(spacing: Space.s2) {
            figure(line.mine, leads: line.lead == .me).frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 2) {
                if let exerciseID = line.exerciseID { ExerciseIcon(exerciseID, size: 40) }
                Text(verbatim: line.name).font(.topsetFootnote).foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            figure(line.theirs, leads: line.lead == .friend).frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 64)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: line.name))
        .accessibilityValue(Text("You \(line.mine), \(friend.name) \(line.theirs)"))
    }

    private func figure(_ words: String, leads: Bool) -> some View {
        Text(verbatim: words).font(leads ? .topsetTitle2 : .topsetTitle3.weight(.regular)).monospacedDigit()
            .foregroundStyle(leads ? Palette.ink : Palette.ink2)
            .minimumScaleFactor(0.7)
    }
}

/// One thing two lifters are compared on.
struct BesideLine: Identifiable, Equatable {
    enum Part { case training, lifts, cardio }
    enum Lead { case me, friend, level }

    let id: String
    let part: Part
    let name: String
    /// The lift drawn beside it.
    var exerciseID: String?
    let mine: String
    let theirs: String
    let lead: Lead

    /// Only what both share.
    static func all(_ leaders: Leaders, me: Leaders.Person, friend: Leaders.Person) -> [BesideLine] {
        var lines: [BesideLine] = []
        if let mine = me.finished, let theirs = friend.finished {
            lines.append(count("weeks", String(localized: "Weeks with the plan finished"), mine, theirs))
        }
        if let mine = me.bests, let theirs = friend.bests {
            lines.append(count("bests", String(localized: "New bests"), mine, theirs))
        }
        for board in leaders.records {
            guard let mine = board.mine, let theirs = board.rows.first(where: { $0.id == friend.id }) else { continue }
            let figure = { (row: RecordBoard.Row) in RecordText.figure(row.entry.value, board.kind) }
            let isLevel = figure(mine) == figure(theirs)
            lines.append(
                BesideLine(
                    id: board.id, part: board.isCardio ? .cardio : .lifts, name: RecordText.title(board),
                    exerciseID: board.kind == .lift || board.kind == .pullUps ? board.picture : nil,
                    mine: figure(mine), theirs: figure(theirs),
                    lead: isLevel ? .level : mine.place < theirs.place ? .me : .friend))
        }
        return lines
    }

    private static func count(_ id: String, _ name: String, _ mine: Int, _ theirs: Int) -> BesideLine {
        BesideLine(
            id: id, part: .training, name: name, mine: "\(mine)", theirs: "\(theirs)",
            lead: mine == theirs ? .level : mine > theirs ? .me : .friend)
    }
}

extension [Leaders.Ranked] {
    /// Two on blocks of their own: the lifter on the left, whoever has more on the taller one.
    func paired() -> [Leaders.Ranked] {
        sorted { $0.person.me && !$1.person.me }.map { entry in
            Leaders.Ranked(
                place: contains { $0.count > entry.count } ? 2 : 1, person: entry.person, count: entry.count)
        }
    }
}
