import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// One exercise of a program day as this week runs it: art, name, then sets ×
/// reps, the weight or RPE and the rest as chips, your AI's note, and what
/// this week changed in blue. A skipped exercise, or every one on a rest day,
/// is struck through. The Day screen adds tap (history) and press and hold.
struct DayExerciseRow: View {
    let row: DayWeek.Row
    /// The whole day is a rest day this week.
    let rest: Bool

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ExerciseIcon(row.shown.exerciseID, size: 48)
                .opacity(struck ? 0.45 : 1)
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: Catalog.name(row.shown.exerciseID))
                    .font(.topsetHeadline)
                    .foregroundStyle(struck ? Palette.ink2 : Palette.ink)
                    .strikethrough(struck, color: Palette.ink3)
                if !struck {
                    HStack(spacing: Space.s1) {
                        chip(setsText)
                        if let load = PlanText.load(row.shown) { chip(load) }
                        chip(
                            PlanText.rest(row.shown.restSeconds ?? Catalog.defaultRest(row.shown.exerciseID)),
                            symbol: "timer")
                    }
                }
                if let change {
                    Label(change, systemImage: "calendar.badge.clock")
                        .font(.topsetFootnote.weight(.medium))
                        .foregroundStyle(Palette.accentText)
                        .labelStyle(.titleAndIcon)
                }
                if !struck, let note = row.shown.note, !note.isEmpty {
                    Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(Space.s4)
    }

    private var struck: Bool { row.skipped || rest }

    /// "Instead of Back Squat · 1 set fewer", or "Skipped this week".
    private var change: String? {
        if row.skipped { return String(localized: "Skipped this week") }
        return row.change
    }

    /// "3 × 6–8 @ 8" beside a weight; the effort stands alone when it is the target.
    private var setsText: String {
        guard case .load = row.shown.target else { return PlanText.setsAndReps(row.shown) }
        return [PlanText.setsAndReps(row.shown), PlanText.rpe(row.shown.rpe)].compactMap { $0 }.joined(separator: " ")
    }

    private func chip(_ text: String, symbol: String? = nil) -> some View {
        HStack(spacing: 3) {
            if let symbol { Image(systemName: symbol).imageScale(.small) }
            Text(verbatim: text).monospacedDigit()
        }
        .font(.topsetFootnote.weight(.medium))
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, Space.s2)
        .padding(.vertical, 3)
        .background(Palette.surface3, in: .capsule)
    }
}
