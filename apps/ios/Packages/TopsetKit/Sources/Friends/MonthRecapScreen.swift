import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One finished month: the lifter's days against the month before, workouts,
/// sets and new bests, and the lifts whose est. max moved most, all built on
/// the phone. With friends, Friends in the month follows, with three awards.
/// Share turns the month into a card.
public struct MonthRecapScreen: View {
    private let month: Date

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    /// Built once when the screen opens, never in `body`.
    @State private var recap: MonthRecap?
    @State private var sharing: ShareMoment?

    /// - Parameter month: any day in the month to recap.
    public init(month: Date) {
        self.month = Calendar.iso.dateInterval(of: .month, for: month)?.start ?? month
    }

    /// Friends in this month, when the server's month is this one and holds a friend.
    private var friends: FriendsMonthRecord? {
        guard let record = states.first?.month, record.month == MonthRecapText.key(month),
            record.people.contains(where: { !$0.me })
        else { return nil }
        return record
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if let recap {
                    if recap.isEmpty {
                        EmptyCard(
                            systemImage: "calendar", title: "No workouts this month",
                            message: "Workouts you finish count toward next month’s recap."
                        ) { EmptyView() }
                    } else {
                        summary(recap)
                        if !recap.lifts.isEmpty { lifts(recap.lifts) }
                    }
                }
                if let friends { MonthFriendsSection(record: friends, month: month) }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(MonthRecapText.monthName(month))
        .toolbar {
            if let recap, !recap.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button("Share", systemImage: "square.and.arrow.up") { sharing = MonthRecapText.moment(recap) }
                }
            }
        }
        .sheet(item: $sharing) { moment in ShareSheet(moment: moment) }
        .task(id: month) { recap = await MonthRecapReader(modelContainer: context.container).build(month: month) }
    }

    private func summary(_ recap: MonthRecap) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: MonthRecapText.days(recap.days))
                .font(.topsetLargeTitle)
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
            if let versus = MonthRecapText.versus(recap) {
                Text(verbatim: versus).font(.topsetBody).foregroundStyle(Palette.ink)
            }
            Text(verbatim: MonthRecapText.figures(recap)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    private func lifts(_ lifts: [MonthRecap.Lift]) -> some View {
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
                                Text(verbatim: MonthRecapText.moved(lift))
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
