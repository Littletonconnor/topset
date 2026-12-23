import Contracts
import DesignSystem
import Store
import SwiftUI

/// A group goal: days done together of everyone's plans, one bar in two
/// parts (the reader blue, everyone else grey) with a mark for today, and
/// no ranking.
struct WorkoutsTogetherBoard: View {
    let challenge: ChallengeRecord
    /// Worked out once when the challenge arrives, never in `body`.
    private let sums: (all: Int, mine: Int, target: Int)
    private let pace: Double
    private let trained: [ChallengeMemberRecord]
    /// You first, then by name.
    private let joined: [ChallengeMemberRecord]
    @State private var all = false

    init(challenge: ChallengeRecord, today: String) {
        self.challenge = challenge
        sums = ChallengeBoardText.together(challenge)
        pace = ChallengeBoardText.elapsed(challenge, today: today)
        trained = ChallengeBoardText.trainedToday(challenge, today: today)
        joined =
            challenge.members.filter { $0.me && $0.state != .invited }
            + challenge.members.filter { !$0.me && $0.state != .invited }.sorted { $0.displayName < $1.displayName }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: Space.s3) {
                BoardHero(
                    number: "\(sums.all)", unit: "of \(sums.target) planned days",
                    line: ChallengeBoardText.toGo(challenge))
                TogetherBar(
                    mine: sums.target > 0 ? Double(sums.mine) / Double(sums.target) : 0,
                    all: sums.target > 0 ? Double(sums.all) / Double(sums.target) : 0,
                    pace: pace)
                Text("You \(sums.mine) · everyone else \(sums.all - sums.mine)")
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            .padding(Space.s4)
            .cardSurface()
            if !trained.isEmpty { TrainedTodayRow(people: trained) }
            VStack(spacing: 0) {
                let people = members
                ForEach(Array(people.enumerated()), id: \.offset) { index, member in
                    if index > 0 { Divider().padding(.leading, 68) }
                    BoardRow(member: member, line: ChallengeBoardText.days(member)) { EmptyView() }
                }
                if !all && people.count < joined.count {
                    Divider().padding(.leading, Space.s4)
                    Button {
                        all = true
                    } label: {
                        HStack {
                            Text("All \(joined.count) people").font(.topsetBody).foregroundStyle(.tint)
                            Spacer()
                        }
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }

    /// You first, then by name; the reader alone until All N people.
    private var members: [ChallengeMemberRecord] { all ? joined : Array(joined.prefix(1)) }
}

/// The goal's bar: the reader's days, then everyone else's, and a thin mark
/// where the group should be today.
struct TogetherBar: View {
    let mine: Double
    let all: Double
    let pace: Double

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.fillControl)
                Capsule().fill(Palette.ink3).frame(width: width * min(1, all))
                Capsule().fill(Palette.accent).frame(width: width * min(1, mine))
                Rectangle().fill(Palette.ink).frame(width: 2, height: 16).offset(x: width * pace - 1)
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
    }
}

/// Who in the group trained today, opening their workouts to cheer.
struct TrainedTodayRow: View {
    let people: [ChallengeMemberRecord]

    var body: some View {
        NavigationLink(value: FriendsMoreRoute.latest) {
            HStack(spacing: Space.s3) {
                FaceStack(people: people.map { CheererRecord(athleteID: $0.athleteID, displayName: $0.displayName) })
                SideBySide {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Trained today").font(.topsetBody).foregroundStyle(Palette.ink)
                        Text(verbatim: ChallengeBoardText.names(people))
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                            .maxLines(1)
                    }
                } trailing: {
                    Text("Cheer").font(.topsetBody).foregroundStyle(.tint)
                }
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: HitTarget.min + Space.s2)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}
