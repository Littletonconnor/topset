import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What the workout showed, right after Finish: time, tonnage and sets, any
/// new bests, and what each exercise asks for next time. Facts, never praise.
struct WorkoutSummaryScreen: View {
    let result: WorkoutResult
    let workout: Workout
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var writingNote = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                tiles
                if !result.bests.isEmpty { bests }
                nextTime
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarBackButtonHidden()
        .safeAreaBar(edge: .bottom) { dock }
        .sheet(isPresented: $writingNote) {
            NoteSheet(initial: workout.note ?? "") { WorkoutLog(context: context).saveNote($0, on: workout) }
        }
        .sensoryFeedback(.success, trigger: result.workoutID)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            SectionLabel("Workout complete", accent: true)
            Text(verbatim: result.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
            Text(workout.startedAt, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.topsetBody)
                .foregroundStyle(Palette.ink2)
        }
        .padding(.top, Space.s4)
    }

    private var tiles: some View {
        HStack(spacing: Space.s2) {
            StatTile("Time", value: FigureText.duration(result.figures.durationSeconds))
            StatTile(
                "Tonnage",
                value: FigureText.tonnage(result.figures.tonnageLb),
                unit: "lb",
                delta: result.tonnageChange
            )
            StatTile("Sets", value: result.figures.workingSets.formatted())
        }
    }

    private var bests: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("New bests")
            ForEach(result.bests) { best in
                Card {
                    HStack(spacing: Space.s3) {
                        Image(systemName: "arrow.up.right")
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.onAccent)
                            .frame(width: 40, height: 40)
                            .background(Palette.accent, in: .rect(cornerRadius: Radius.sm))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: best.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            Text("Est. 1RM, from \(best.best.fromSet)")
                                .font(.topsetFootnote)
                                .foregroundStyle(Palette.ink2)
                        }
                        Spacer(minLength: Space.s2)
                        Text(verbatim: "\(poundsText(best.best.e1rmLb)) lb")
                            .numberStyle(.sm)
                            .foregroundStyle(Palette.ink)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var nextTime: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Next time")
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ForEach(changing) { next in
                        NextTimeRow(next: next)
                        if next.id != changing.last?.id { Divider() }
                    }
                    if changing.isEmpty {
                        Text("Same weights next time.").font(.topsetCallout).foregroundStyle(Palette.ink)
                    }
                }
            }
            if unchangedCount > 0 {
                Text(
                    "^[\(unchangedCount) other exercise](inflect: true) unchanged. Weights go up by your program's rule."
                )
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            }
        }
    }

    /// Exercises whose weight moves come first; the rest are summed up below.
    private var changing: [WorkoutResult.NextTime] {
        let moving = result.nextTimes.filter(\.changesLoad)
        return moving.isEmpty ? Array(result.nextTimes.prefix(3)) : moving
    }

    private var unchangedCount: Int { result.nextTimes.count - changing.count }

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

/// One exercise's next target: the name, why, and the weight.
private struct NextTimeRow: View {
    let next: WorkoutResult.NextTime

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: next.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: next.because).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if let load = next.loadLb {
                Text(verbatim: "\(poundsText(load)) lb")
                    .numberStyle(.sm)
                    .foregroundStyle(next.changesLoad ? Palette.accentText : Palette.ink)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
