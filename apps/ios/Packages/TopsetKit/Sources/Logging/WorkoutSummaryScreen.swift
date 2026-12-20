import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What the workout showed, right after Finish: the best moment first (the
/// biggest gain on last time), then time, sets and lifts, one line that
/// closes the session, then every lift once: what was done, any
/// new best, and next time's weight with the reason. Facts, never praise.
struct WorkoutSummaryScreen: View {
    let result: WorkoutResult
    let workout: Workout
    var permissions: SystemPermissions = .none
    var links: WorkoutLinks = .none
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var writingNote = false
    /// The early deload this workout found, until the lifter answers it.
    @State private var deload: EarlyDeload?
    @State private var sharing: ShareMoment?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                if let lead = result.lead {
                    Text(verbatim: lead.text)
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, Space.s1)
                        .padding(.top, -Space.s2)
                }
                tiles
                if let deload {
                    DeloadOfferCard(
                        headline: deload.headline, detail: deload.detail,
                        take: deload.week == nil ? nil : { answer(deload, take: true) },
                        dismiss: { answer(deload, take: false) })
                }
                lifts
                WeeklySummaryOffer(permissions: permissions)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarBackButtonHidden()
        .safeAreaBar(edge: .bottom) { dock }
        .sheet(isPresented: $writingNote) {
            NoteSheet(initial: workout.note ?? "") { text, _ in WorkoutLog(context: context).saveNote(text, on: workout)
            }
        }
        .sheet(item: $sharing) { moment in links.content(.share(moment)) { _ in } }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Share", systemImage: "square.and.arrow.up") {
                    sharing = WorkoutSummaryText.shareMoment(result)
                }
            }
        }
        .cueOnAppear(.workoutDone)
        .onAppear { deload = result.earlyDeload }
    }

    /// Makes next week lighter, or puts the offer away; the card leaves either way.
    private func answer(_ offer: EarlyDeload, take: Bool) {
        if take {
            ProgramBook(context: context).takeDeload(offer)
        } else {
            WorkoutLog(context: context).answer(offer)
        }
        Motion.animate(.layout) { deload = nil }
    }

    /// The Stack bars fill from the bottom as the workout-done swell plays.
    private var header: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                SectionLabel("Workout complete")
                Text(verbatim: result.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                Text(workout.startedAt, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            StackBars(size: 40, order: .fromBottom)
        }
        .padding(.top, Space.s4)
    }

    private var tiles: some View {
        Card {
            HStack(alignment: .top, spacing: Space.s4) {
                StatFigure("Time", value: FigureText.duration(result.figures.durationSeconds))
                StatFigure("Sets", value: result.figures.workingSets.formatted())
                StatFigure("Lifts", value: result.nextTimes.count.formatted())
            }
        }
    }

    private var lifts: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: WorkoutSummaryText.verdict(bests: result.bests.count, nextTimes: result.nextTimes))
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, Space.s1)
            InfoHeader("Next time", topic: .progression)
                .padding(.horizontal, Space.s1)
            Card {
                VStack(spacing: Space.s4) {
                    ForEach(result.nextTimes) { next in
                        if next.id != result.nextTimes.first?.id { Divider() }
                        LiftResultRow(next: next, best: result.best(for: next.exerciseID))
                    }
                }
            }
        }
    }

    private var dock: some View {
        HStack(spacing: Space.s2) {
            SecondaryButton(workout.note == nil ? "Add a note" : "Edit note", systemImage: "square.and.pencil") {
                writingNote = true
            }
            PrimaryButton("Done", action: onDone)
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }
}
