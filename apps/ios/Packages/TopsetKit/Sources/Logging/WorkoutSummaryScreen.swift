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
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var writingNote = false
    /// The early deload this workout found, until the lifter answers it.
    @State private var deload: EarlyDeload?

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

/// One lift of the finished workout: its name and tags, today's sets, a new
/// best in words, and next time's target with the reason.
private struct LiftResultRow: View {
    let next: WorkoutResult.NextTime
    let best: WorkoutResult.Best?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: next.name)
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    Spacer(minLength: Space.s2)
                    if best != nil { SummaryTag(text: "Record", systemImage: "star", record: true) }
                    if let calibrating = WorkoutSummaryText.calibration(next.calibration) {
                        SummaryTag(text: calibrating)
                    }
                }
                if let sets = WorkoutSummaryText.sets(next) {
                    Text(verbatim: sets).font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                if let best {
                    Text(verbatim: WorkoutSummaryText.best(best))
                        .font(.topsetFootnote.weight(.medium))
                        .foregroundStyle(Palette.statusUp)
                }
            }
            Divider()
            NextTimeBox(next: next)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Next time's reason on the left, the weight and rep range on the right;
/// green when the weight goes up, as every gain is.
private struct NextTimeBox: View {
    let next: WorkoutResult.NextTime

    var body: some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Next time").font(.topsetMicro).foregroundStyle(Palette.ink2)
                Text(verbatim: next.because).font(.topsetFootnote).foregroundStyle(Palette.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let target = WorkoutSummaryText.target(next) {
                VStack(alignment: .trailing, spacing: 1) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(verbatim: target.value).numberStyle(.sm)
                        Text(verbatim: target.unit).font(.topsetFootnote.weight(.semibold))
                            .foregroundStyle(rising ? Palette.statusUp : Palette.ink2)
                    }
                    if let detail = target.detail {
                        Text(verbatim: detail).font(.topsetFootnote)
                            .foregroundStyle(rising ? Palette.statusUp : Palette.ink2)
                    }
                }
                .foregroundStyle(rising ? Palette.statusUp : Palette.ink)
                .fixedSize()
            }
        }
    }

    private var rising: Bool { next.decision == .addLoad }
}

/// A small rounded tag beside a lift's name: "★ Record" in gold, a lift
/// still finding its weight in grey. Markers, so never blue: blue taps.
struct SummaryTag: View {
    let text: String
    var systemImage: String?
    var record = false

    var body: some View {
        HStack(spacing: Space.s1) {
            if let systemImage { Image(systemName: systemImage).font(.topsetMicro) }
            Text(verbatim: text).font(.topsetLabel)
        }
        .foregroundStyle(record ? Palette.record : Palette.ink2)
        .padding(.horizontal, Space.s2)
        .frame(minHeight: 22)
        .background(record ? Palette.record.opacity(0.16) : Palette.fillControl, in: .capsule)
        .fixedSize()
    }
}
