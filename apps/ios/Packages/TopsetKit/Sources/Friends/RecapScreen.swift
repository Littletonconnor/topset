import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One finished month or year: the days trained against the one before, over a pin for each week or month with a plate
/// for each of those days, then the lifts whose est. max moved most, all built on the phone. With friends, Friends in
/// the month follows a month, with three awards.
public struct RecapScreen: View {
    private let period: RecapPeriod
    /// A lift's page, drawn by `AppFeature`.
    private let lift: (String) -> AnyView

    @Environment(\.skyTime) private var skyTime
    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    /// Built once when the screen opens, never in `body`.
    @State private var recap: TrainingRecap?
    /// The lift whose page is open.
    @State private var opened: String?

    public init(period: RecapPeriod, lift: @escaping (String) -> AnyView = { _ in AnyView(EmptyView()) }) {
        self.period = period
        self.lift = lift
    }

    /// Friends in this month, when the server's month is this one and holds a friend.
    private var friends: FriendsMonthRecord? {
        guard case .month = period, let record = states.first?.month, record.month == period.key(),
            record.people.contains(where: { !$0.me })
        else { return nil }
        return record
    }

    public var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        SkyPage(title: RecapText.name(period), light: light, spacing: Space.s5) { place in
            header(place, light: light)
        } rest: {
            if let recap {
                if recap.isEmpty {
                    Text("Workouts you finish count toward the next recap.")
                        .font(.topsetBody).foregroundStyle(Palette.ink2)
                } else if !recap.lifts.isEmpty {
                    lifts(recap.lifts).padding(.top, SkyPlace.overTitle)
                }
            }
            if let friends {
                MonthFriendsSection(
                    record: friends, month: period.start,
                    colors: FriendsWeek.colors(states.first?.tab.people ?? []))
            }
        }
        .navigationDestination(item: $opened) { lift($0) }
        .task(id: period) {
            recap = await TrainingRecapReader(modelContainer: context.container).build(period)
        }
    }

    @ViewBuilder
    private func header(_ place: SkyPlace, light: TrailLight) -> some View {
        if let recap, recap.isEmpty {
            SkyHeader(.lifter("back-squat"), place: place, light: light) {
                SkyWords(eyebrow: RecapText.name(period), title: String(localized: "No workouts"))
            } ground: {
            }
        } else {
            let pins = recap.map(RecapPins.pins) ?? []
            SkyHeader(.plates(pins, room: PlatePins.tall), place: place, light: light) {
                SkyWords(
                    eyebrow: RecapText.name(period), title: recap.map(RecapText.title) ?? " ",
                    detail: recap.map(RecapText.detail) ?? " ")
            } ground: {
                // Its place is kept from the first frame, so the page under it doesn't move.
                PlatePins.Names(
                    recap == nil ? PlatePins.waiting : pins, light: light, note: recap.map(RecapPins.note) ?? " "
                )
                .accessibilityHidden(recap == nil)
            }
        }
    }

    private func lifts(_ lifts: [TrainingRecap.Lift]) -> some View {
        TitledSection("Lifts that moved") {
            VStack(spacing: 0) {
                ForEach(lifts) { lift in
                    if lift.id != lifts.first?.id { Divider().padding(.leading, 68) }
                    let moved = RecapText.moved(lift)
                    Button {
                        opened = lift.id
                    } label: {
                        LiftGainRow(
                            lift.id, name: lift.name, gained: moved.gained, detail: moved.from, now: moved.now,
                            caption: String(localized: "Est. max"))
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }
}
