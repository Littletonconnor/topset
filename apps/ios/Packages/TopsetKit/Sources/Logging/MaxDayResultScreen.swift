import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The end of a max day: the lift that did best against its number, its
/// attempts as stacks, every new max, and what the next week looks like.
struct MaxDayResultScreen: View {
    let run: MaxDayRun
    let workout: Workout
    let result: WorkoutResult
    var links: WorkoutLinks = .none
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var sharing = false
    /// The program that goes on after, read as the page opens.
    @State private var program: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                Text(verbatim: MaxDayText.headline(run)).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Space.s2)
                if let lead = MaxDayText.lead(run) { picture(lead) }
                TitledSection("Your maxes") { maxes }
                Text(verbatim: MaxDayText.nextWeek(program, after: run)).font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Space.s1)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(MaxDayText.headline(run))
        .background(Palette.bg)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Share", systemImage: "square.and.arrow.up") { sharing = true }
            }
        }
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Done", action: onDone).padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
        }
        .sheet(isPresented: $sharing) {
            let shared = WorkoutShare.moment(of: workout, bests: Set(result.bests.map(\.exerciseID)))
            links.content(.share(WorkoutSummaryText.shareMoments(result, workout: shared))) { _ in }
        }
        .cueOnAppear(.workoutDone)
        .onAppear { program = run.programAfter(ProgramBook(context: context).activeProgram()) }
    }

    /// The lift's attempts that went up, each a taller stack.
    private func picture(_ lift: MaxDayRun.Lift) -> some View {
        let sets = workout.exercises.first { $0.exerciseID == lift.exerciseID }?.orderedSets ?? []
        let made = AttemptSets.done(sets, missed: lift.missed).enumerated().filter(\.element.isMade)
        return PercentWeeks(
            Catalog.name(lift.exerciseID),
            weeks: made.map { index, attempt in
                .init(
                    name: String(localized: "Attempt \(index + 1)"), weight: loadText(attempt.loadLb),
                    load: attempt.loadLb)
            }
        )
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var maxes: some View {
        VStack(spacing: 0) {
            ForEach(run.lifts) { lift in
                if lift.id != run.lifts.first?.id { Divider().padding(.leading, Space.s4 + 40 + Space.s3) }
                HStack(spacing: Space.s3) {
                    ExerciseIcon(lift.exerciseID, size: 40)
                    SideBySide {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline)
                                .foregroundStyle(Palette.ink)
                            if let verdict = MaxDayText.verdict(lift) {
                                Text(verbatim: verdict).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        }
                    } trailing: {
                        if let best = lift.bestLb {
                            Text(verbatim: loadLabel(best)).font(.topsetHeadline).monospacedDigit()
                                .foregroundStyle(Palette.ink)
                        }
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }
}
