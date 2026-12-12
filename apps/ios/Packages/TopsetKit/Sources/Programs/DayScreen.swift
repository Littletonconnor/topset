import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// One day of a program in a given week: every exercise with what it asks
/// for (sets × reps, weight or RPE, rest) and your AI's note. A deload week
/// shows the lighter numbers the workout will start with.
struct DayScreen: View {
    let day: ProgramDay
    /// "Wednesday · Week 4 · deload".
    let eyebrow: String
    let deload: PlanDeload?
    /// Nil when the day can't be started from here, such as a program not in use.
    let onStart: (() -> Void)?
    let onExercise: (String) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: eyebrow).font(.topsetCallout).foregroundStyle(Palette.ink2)
                    Text(verbatim: day.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                VStack(spacing: 0) {
                    ForEach(Array(day.prescriptions.enumerated()), id: \.element.id) { index, slot in
                        if index > 0 { Divider().padding(.leading, Space.s4 + 48 + Space.s3) }
                        row(PlanWeek.prescription(slot, deload: deload))
                    }
                }
                .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            if let onStart {
                PrimaryButton("Start \(day.name)", systemImage: "play.fill", detail: nil, action: onStart)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
    }

    private func row(_ slot: Prescription) -> some View {
        Button {
            onExercise(slot.exerciseID)
        } label: {
            HStack(alignment: .top, spacing: Space.s3) {
                ExerciseIcon(slot.exerciseID, size: 48)
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: Catalog.name(slot.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    HStack(spacing: Space.s1) {
                        chip(PlanText.setsAndReps(slot))
                        if let load = PlanText.load(slot) { chip(load) }
                        chip(PlanText.rest(slot.restSeconds ?? Catalog.defaultRest(slot.exerciseID)), symbol: "timer")
                    }
                    if let note = slot.note, !note.isEmpty {
                        Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(Space.s4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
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
