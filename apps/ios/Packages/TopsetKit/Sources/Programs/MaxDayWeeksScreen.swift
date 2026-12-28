import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The weeks to a max day: each lift's heaviest weight every week, what the
/// weeks do, and Start. While they run: which week it is, and the attempts so far.
struct MaxDayWeeksScreen: View {
    let run: MaxDayRun
    let isRunning: Bool
    var onStart: () -> Void = {}
    var onMove: () -> Void = {}
    var onStop: () -> Void = {}

    @Environment(\.modelContext) private var context
    @State private var shown: MaxDay.Lift?
    /// The first workout with one of the lifts, and the gym its weights are rounded to, read as the page opens.
    @State private var first: Date?
    @State private var gym = WeightUnit.current.standardGym
    @State private var asksToStop = false

    var body: some View {
        let title = isRunning ? MaxDayText.progress(run) : MaxDayText.title(from: run.firstWeek)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: title).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    if isRunning {
                        Text(verbatim: MaxDayText.whenIs(run)).font(.topsetBody).foregroundStyle(Palette.ink2)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s2)
                if run.lifts.count > 1 { switcher }
                if let lift { picture(lift) }
                stretches
                if run.firstWeek < MaxDay.weeks - 1 {
                    Text(verbatim: MaxDayText.others(from: run.firstWeek))
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s1)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(title)
        .background(Palette.bg)
        .toolbar { if isRunning { ToolbarItem(placement: .primaryAction) { more } } }
        .safeAreaBar(edge: .bottom) {
            if !isRunning {
                PrimaryButton(MaxDayText.start(on: first ?? .now), detail: nil, action: onStart)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
        .cue(.selection, trigger: shown)
        .onAppear {
            first = ProgramBook(context: context).firstWorkout(of: run)
            if let own = Profile(context: context).current()?.defaultGym?.input { gym = own }
        }
    }

    private var lift: MaxDayRun.Lift? { run.lifts.first { $0.kind == shown } ?? run.lifts.first }

    private var switcher: some View {
        Picker("Lift", selection: Binding(get: { lift?.kind }, set: { shown = $0 })) {
            ForEach(run.lifts) { Text(verbatim: MaxDayText.name($0.kind)).tag(MaxDay.Lift?.some($0.kind)) }
        }
        .pickerStyle(.segmented)
    }

    private func picture(_ lift: MaxDayRun.Lift) -> some View {
        let first = run.firstWeek
        let weeks = MaxDayWeek.all(lift, from: first, gym: gym)
        let now = isRunning ? run.week() ?? 0 : MaxDay.weeks
        return PercentWeeks(
            Catalog.name(lift.exerciseID),
            weeks: weeks.map { week in
                .init(
                    name: week.isDay
                        ? run.date.formatted(.dateTime.month(.abbreviated).day())
                        : String(localized: "Week \(week.week - first + 1)"),
                    weight: loadText(week.loadLb), load: week.loadLb, isGoal: week.isDay)
            }, ahead: Set(weeks.filter { $0.week > now }.map { $0.week - first + 1 })
        )
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var stretches: some View {
        let all = MaxDayText.stretches(from: run.firstWeek, to: run.date)
        return VStack(spacing: 0) {
            ForEach(all) { stretch in
                if stretch.id != all.first?.id { Divider().padding(.leading, Space.s4) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: stretch.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: stretch.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    private var more: some View {
        MoreMenu {
            Button("Move it a week later", systemImage: "calendar", action: onMove)
            Button("Stop the build-up", systemImage: "stop.circle", role: .destructive) { asksToStop = true }
        }
        .confirmationDialog("Stop the build-up?", isPresented: $asksToStop, titleVisibility: .visible) {
            Button("Stop the build-up", role: .destructive, action: onStop)
        } message: {
            Text("Your program goes back to its own weights.")
        }
    }
}
