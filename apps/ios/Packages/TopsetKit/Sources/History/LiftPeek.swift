import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A lift's history mid-workout, in the half sheet the live workout opens:
/// last time's sets one line per weight with their RPE, and one line when
/// today's planned set would be a record. The same cards as the lift's page,
/// so the two never read differently. A first time says the sets logged
/// today start the history.
public struct LiftPeek: View {
    let exerciseID: String
    /// When the workout started: sessions before it count as history.
    let before: Date
    /// Today's planned top set, to say when it would be a record.
    let plannedLoadLb: Double?
    let plannedReps: Int?

    @Environment(\.modelContext) private var context
    @State private var lift: LiftPageFigures?

    public init(exerciseID: String, before: Date, plannedLoadLb: Double?, plannedReps: Int?) {
        self.exerciseID = exerciseID
        self.before = before
        self.plannedLoadLb = plannedLoadLb
        self.plannedReps = plannedReps
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if let lift {
                if let last = lift.lastTime {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Last time").font(.topsetTitle3).foregroundStyle(Palette.ink)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: Space.s2)
                        Text(last.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    LastTimeCard(lastTime: last)
                    if let line = recordLine(lift) {
                        Card {
                            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                                Circle().fill(Palette.record).frame(width: 8, height: 8)
                                Text(verbatim: line).font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                } else {
                    ContentUnavailableView(
                        "First time", systemImage: "clock.arrow.circlepath",
                        description: Text("The sets you log today start its history."))
                }
            }
        }
        .task(id: exerciseID) {
            let history = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
            let page = await LiftPageFigures.make(history, exerciseID: exerciseID, calibration: nil, before: before)
            guard !Task.isCancelled else { return }
            lift = page
        }
    }

    private func recordLine(_ lift: LiftPageFigures) -> String? {
        guard let load = plannedLoadLb, let reps = plannedReps else { return nil }
        return LiftPageFigures.recordLine(loadLb: load, reps: reps, records: lift.records)
    }
}
