import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One finished month or year: the lift that moved most in the landscape with the lifter's days
/// over it, against the one before, a bar
/// for each week or month, workouts, sets and new bests, and the lifts whose
/// est. max moved most, all built on the phone. With friends, Friends in the
/// month follows a month, with three awards. Share turns the recap into a card.
public struct RecapScreen: View {
    private let period: RecapPeriod

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    /// Built once when the screen opens, never in `body`.
    @State private var recap: TrainingRecap?
    @State private var sharing: ShareMoment?

    public init(period: RecapPeriod) {
        self.period = period
    }

    /// Friends in this month, when the server's month is this one and holds a friend.
    private var friends: FriendsMonthRecord? {
        guard case .month = period, let record = states.first?.month, record.month == period.key(),
            record.people.contains(where: { !$0.me })
        else { return nil }
        return record
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if let recap {
                    if recap.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            LiftSceneHeader(
                                "back-squat", eyebrow: RecapText.name(period), title: String(localized: "No workouts"),
                                light: TrailLight(at: .now))
                            Text("Workouts you finish count toward the next recap.")
                                .font(.topsetCallout)
                                .foregroundStyle(Palette.ink2)
                                .padding(Space.s4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardSurface()
                        .clipShape(.rect(cornerRadius: Radius.xl))
                    } else {
                        summary(recap)
                        if !recap.lifts.isEmpty { lifts(recap.lifts) }
                    }
                }
                if let friends {
                    MonthFriendsSection(
                        record: friends, month: period.start,
                        colors: FriendsWeek.colors(states.first?.tab.people ?? []))
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(RecapText.name(period))
        .toolbar {
            if let recap, !recap.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button("Share", systemImage: "square.and.arrow.up") { sharing = RecapText.moment(recap) }
                }
            }
        }
        .sheet(item: $sharing) { moment in ShareSheet(moments: [moment]) }
        .task(id: period) {
            RecapOffer.markOpened(period)
            recap = await TrainingRecapReader(modelContainer: context.container).build(period)
        }
    }

    private func summary(_ recap: TrainingRecap) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            LiftSceneHeader(
                recap.lifts.first?.exerciseID ?? "back-squat", eyebrow: String(localized: "You trained"),
                title: RecapText.days(recap.days), light: TrailLight(at: .now))
            figures(recap).padding(Space.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    private func figures(_ recap: TrainingRecap) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if let versus = RecapText.versus(recap) {
                Text(verbatim: versus).font(.topsetBody).foregroundStyle(Palette.ink)
            }
            Text(verbatim: RecapText.figures(recap)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            RecapBars(bars: RecapText.bars(recap), height: 64)
                .padding(.top, Space.s4)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: RecapText.barsSpoken(recap)))
        }
    }

    private func lifts(_ lifts: [TrainingRecap.Lift]) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Lifts that moved")
            VStack(spacing: 0) {
                ForEach(Array(lifts.enumerated()), id: \.element.id) { index, lift in
                    if index > 0 { Divider().padding(.leading, 68) }
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(lift.exerciseID, size: 36)
                        SideBySide {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: lift.name).font(.topsetBody).foregroundStyle(Palette.ink).maxLines(1)
                                Text(verbatim: RecapText.moved(lift))
                                    .font(.topsetFootnote)
                                    .monospacedDigit()
                                    .foregroundStyle(Palette.ink2)
                            }
                        } trailing: {
                            Text(verbatim: "+\(lift.percent)%")
                                .font(.topsetHeadline)
                                .monospacedDigit()
                                .foregroundStyle(Palette.statusUp)
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s2)
                    .frame(minHeight: 60)
                    .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
        }
    }
}
