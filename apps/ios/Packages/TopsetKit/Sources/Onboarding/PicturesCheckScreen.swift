import DesignSystem
import Foundation
import HistoryFiles
import Store
import SwiftData
import SwiftUI

/// What the pictures said, a section per workout: a picture can be misread, so
/// this one import is looked over before it goes in. Tap a lift to fix it.
struct PicturesCheckScreen: View {
    let onAdded: (HistoryImporter.Added) -> Void

    @Environment(\.modelContext) private var context
    @State private var log: PictureLog
    @State private var fixing: Fixing?
    @State private var adding = false
    @State private var stopped: HistoryImporter.Arrival?

    private struct Fixing: Identifiable {
        let workout: UUID
        let lift: PictureLog.Lift
        var id: UUID { lift.id }
    }

    init(_ log: PictureLog, onAdded: @escaping (HistoryImporter.Added) -> Void) {
        _log = State(initialValue: log)
        self.onAdded = onAdded
    }

    var body: some View {
        Form {
            SetupTitle(
                title: Text("^[\(log.workouts.count) workout](inflect: true)"),
                subtitle: Text(PicturesText.hint(log)))
            ForEach($log.workouts) { $workout in
                Section {
                    PictureDayRow(name: workout.name, day: $workout.day)
                    ForEach(workout.lifts) { lift in
                        Button {
                            fixing = Fixing(workout: workout.id, lift: lift)
                        } label: {
                            PictureLiftRow(lift: lift)
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                fix(lift, in: workout.id, to: nil)
                            }
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Add ^[\(log.workouts.count) workout](inflect: true)", action: add)
                .working(adding)
                .disabled(log.workouts.isEmpty || log.workouts.contains { $0.day == nil })
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
        .sheet(item: $fixing) { fixing in
            PictureLiftSheet(fixing.lift) { fix(fixing.lift, in: fixing.workout, to: $0) }
        }
        .navigationDestination(item: $stopped) { arrival in
            ImportStoppedScreen(arrival) { stopped = nil }
        }
    }

    /// Puts a fixed lift back; one with no sets left goes, and its workout with the last lift.
    private func fix(_ lift: PictureLog.Lift, in workout: UUID, to fixed: PictureLog.Lift?) {
        guard let day = log.workouts.firstIndex(where: { $0.id == workout }),
            let index = log.workouts[day].lifts.firstIndex(where: { $0.id == lift.id })
        else { return }
        if let fixed, !fixed.sets.isEmpty {
            log.workouts[day].lifts[index] = fixed
        } else {
            log.workouts[day].lifts.remove(at: index)
            if log.workouts[day].lifts.isEmpty { log.workouts.remove(at: day) }
        }
    }

    private func add() {
        adding = true
        Task {
            let arrival = await HistoryImporter(context: context).bringIn(log)
            adding = false
            if case .added(let added) = arrival { onAdded(added) } else { stopped = arrival }
        }
    }
}

/// A workout's title and its day, changed with the native date picker. With no
/// day in the picture, the lifter picks one before the workout goes in.
private struct PictureDayRow: View {
    let name: String?
    @Binding var day: Date?

    var body: some View {
        if let shown = day {
            DatePicker(
                selection: Binding(get: { shown }, set: { day = $0 }), in: ...Date.now, displayedComponents: .date
            ) {
                title
            }
        } else {
            LabeledContent {
                Button("Choose a day") { day = PictureLog.fallbackDay() }
            } label: {
                title
            }
        }
    }

    private var title: some View {
        Group {
            if let name { Text(verbatim: name) } else { Text("Workout") }
        }
        .font(.topsetHeadline)
        .foregroundStyle(Palette.ink)
    }
}

/// "Bench Press   185 lb × 8, 8, 7", with a question mark where a set was hard to read.
private struct PictureLiftRow: View {
    let lift: PictureLog.Lift

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                name
                Spacer(minLength: 0)
                sets.lineLimit(1)
            }
            VStack(alignment: .leading, spacing: 2) {
                name
                sets
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Fixes this lift"))
    }

    private var name: some View {
        Text(verbatim: lift.name).font(.topsetBody).foregroundStyle(Palette.ink)
    }

    private var sets: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
            if lift.isUnsure {
                Image(systemName: "questionmark.circle.fill")
                    .foregroundStyle(Palette.attention)
                    .accessibilityLabel(Text("Hard to read"))
            }
            Text(verbatim: PicturesText.sets(lift.sets))
                .font(.topsetCallout).monospacedDigit()
                .foregroundStyle(Palette.ink2)
        }
    }
}

#Preview {
    NavigationStack {
        PicturesCheckScreen(PictureLog()) { _ in }
    }
}
