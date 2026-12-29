import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A new program from an AI, to read before accepting: a lifter for each of its days, what it is for, whether it fits,
/// each day a tap from its lifts, and the day it starts.
struct NewProgramPage<Status: View>: View {
    let spec: ProgramSpec
    /// The spec with every slot keyed: as an AI sent it, rows can share an id and draw the first one over and over.
    let plan: ProgramSpec
    let draft: DraftReview
    /// The AI that drafted it: "Claude".
    let author: String
    let reason: String
    let fitRows: [FitCheckCard.Row]
    /// What was decided, once it was.
    @ViewBuilder let status: Status

    @Environment(\.skyTime) private var skyTime

    private var light: TrailLight { TrailLight(at: skyTime ?? .now) }

    var body: some View {
        SkyPage(title: draft.title, light: light, spacing: Space.s5) { place in
            header(place)
        } rest: {
            if !reason.isEmpty {
                Text(verbatim: reason).font(.topsetBody).foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Space.s1)
            }
            if !fitRows.isEmpty { FitCheckCard(rows: fitRows) }
            if spec.phases.isEmpty {
                DraftDays(days: plan.days, author: author)
            } else {
                DraftPhases(spec: spec, author: author)
            }
            if let start = draft.start { starts(start) }
            if spec.phases.isEmpty, let review = draft.review { review.sections(newProgram: true) }
            status
        }
    }

    private func header(_ place: SkyPlace) -> some View {
        let days = plan.weekLifts
        return SkyHeader(.days(days.map(\.exerciseID)), place: place, light: light) {
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(spacing: Space.s2) {
                    AIMark(client: author.lowercased(), size: 26)
                    Text("\(author)’s new program").font(.topsetHeadline)
                }
                .accessibilityElement(children: .combine)
                SkyWords(title: draft.title, detail: detail)
            }
        } ground: {
            WorkoutFloor.Names(days.map(\.name))
        }
    }

    /// "8 weeks, about 50 minutes a workout", or "3 phases, 11 weeks".
    private var detail: String {
        let phases = spec.phases
        guard phases.isEmpty else {
            return String(localized: "\(phases.count) phases, \(phases.reduce(0) { $0 + $1.weeks }) weeks")
        }
        return plan.minutesAWorkout.map { String(localized: "\(plan.length), about \($0) minutes a workout") }
            ?? plan.length
    }

    private func starts(_ day: Date) -> some View {
        SideBySide {
            Text("Starts").font(.topsetBody).foregroundStyle(Palette.ink)
        } trailing: {
            Text(verbatim: day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                .font(.topsetBody).foregroundStyle(Palette.ink2)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}
