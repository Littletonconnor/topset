import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// One exercise of a program day as this week runs it: art, name, then one
/// quiet line of sets, reps, effort and rest, with the weight on the right as
/// Today's card has it, or "First time" when the lifter picks it; your AI's note, and what this week changed in blue. A
/// swapped exercise reads like any other. A skipped one, or every one on a
/// rest day, is struck through. The Day screen adds tap (history) and press
/// and hold.
struct DayExerciseRow: View {
    static let drawing: CGFloat = 48
    static let inset = Space.s4 + drawing + Space.s3

    let row: DayWeek.Row
    /// The whole day is a rest day this week.
    let rest: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(row.shown.exerciseID, size: Self.drawing)
                .opacity(struck ? 0.45 : 1)
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: Catalog.name(row.shown.exerciseID))
                    .font(.topsetHeadline)
                    .foregroundStyle(struck ? Palette.ink2 : Palette.ink)
                    .strikethrough(struck, color: Palette.ink3)
                if !struck {
                    DottedText(verbatim: Self.line(row.shown)).font(.topsetFootnote).monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                    // Beside the name there is no room for it at the largest sizes.
                    if typeSize.isAccessibilitySize { weight }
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
            Spacer(minLength: Space.s2)
            if !struck, !typeSize.isAccessibilitySize { weight.fixedSize() }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }

    private var struck: Bool { row.skipped || rest }

    /// "Was 3 sets at 185 lb", or "Skipped this week".
    private var change: String? {
        if row.skipped { return String(localized: "Skipped this week") }
        return row.change
    }

    @ViewBuilder private var weight: some View {
        if let weight = Self.weight(row.shown) {
            Text(verbatim: weight).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
        } else if row.firstTime {
            Text("First time").font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    /// "185 lb", "BW + 25 lb"; nil when the lifter picks the weight, by effort
    /// or from their est. max, because the line under the name says how.
    static func weight(_ prescription: Prescription) -> String? {
        switch prescription.target {
        case .rpe, .percentOfE1RM: nil
        case .load, .bodyweight, .time, .distance, .assisted: PlanText.load(prescription)
        }
    }

    /// "200 × 5, 235 × 5, 265 × 5+"; or "3 × 6–8 @ 8 · 2:30 rest", with "75% of your max" between when that sets the weight.
    static func line(_ prescription: Prescription) -> String {
        let rest = PlanText.rest(prescription.restSeconds ?? Catalog.defaultRest(prescription.exerciseID))
        // Three weights fill the line, and the rest is on the lift's own page.
        if prescription.isSetBySet { return PlanText.work(prescription) }
        var parts = [PlanText.work(prescription)]
        if case .percentOfE1RM = prescription.target, let load = PlanText.load(prescription) { parts.append(load) }
        parts.append(String(localized: "\(rest) rest"))
        return parts.joined(separator: " · ")
    }
}
