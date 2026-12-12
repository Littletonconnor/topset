import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The day to train: when, how long, its name, and its first three
/// exercises with what each asks for, so the plan is readable before Start.
struct UpNextCard: View {
    /// "Week 1 of 8 · Wednesday" or "Starts Monday 14 December".
    let eyebrow: String
    let day: ProgramDay
    /// The last row: "1 more exercise", or the program's name.
    let footer: String?
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    HStack {
                        Text(verbatim: eyebrow)
                        Spacer(minLength: Space.s2)
                        Text(verbatim: "≈ \(PlanText.minutes(day, defaultRest: { Catalog.defaultRest($0) })) min")
                            .monospacedDigit()
                    }
                    .font(.topsetFootnote.weight(.medium))
                    .foregroundStyle(Palette.ink2)
                    Text(verbatim: day.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                }
                .padding([.horizontal, .top], Space.s4)
                .padding(.bottom, Space.s1)
                ForEach(day.prescriptions.prefix(3)) { prescription in
                    exerciseRow(prescription)
                    Divider().padding(.leading, Space.s4 + 40 + Space.s3)
                }
                HStack {
                    Text(verbatim: footer ?? "The whole day").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Spacer()
                    Chevron()
                }
                .padding(.horizontal, Space.s4)
                .frame(minHeight: HitTarget.min + Space.s1)
            }
            .homeCard()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the program")
    }

    private func exerciseRow(_ prescription: Prescription) -> some View {
        HomeRow(
            leading: { ExerciseIcon(prescription.exerciseID, size: 40) },
            title: Catalog.exercise(prescription.exerciseID)?.name ?? prescription.exerciseID,
            detail: PlanText.setsAndReps(prescription),
            trailing: {
                if let load = PlanText.load(prescription) {
                    Text(verbatim: load).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink)
                }
            }
        )
    }

    /// "1 more exercise", or nil when the card already shows them all.
    static func more(_ day: ProgramDay) -> String? {
        let more = day.prescriptions.count - 3
        guard more > 0 else { return nil }
        return more == 1 ? "1 more exercise" : "\(more) more exercises"
    }
}

/// Today's workout is logged: what was done, and the next session.
struct DoneTodayCard: View {
    let name: String
    let sets: Int
    let next: HomeToday.Next?
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                Spacer()
                Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Palette.accentText)
                    .accessibilityLabel("Done")
            }
            .padding(Space.s4)
            Text("^[\(sets) set](inflect: true) logged")
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
                .padding([.horizontal, .bottom], Space.s4)
            if let next { NextRow(next: next, prefix: "Next: ", onOpen: onOpen) }
        }
        .homeCard()
    }
}

/// Nothing planned today: says so, and when the next session is.
struct RestDayCard: View {
    let next: HomeToday.Next?
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(
                next == nil
                    ? "Nothing planned for the rest of this program." : "Nothing planned today. Rest is training too."
            )
            .font(.topsetBody).foregroundStyle(Palette.ink)
            .padding(Space.s4)
            if let next { NextRow(next: next, prefix: "", onOpen: onOpen) }
        }
        .homeCard()
    }
}

/// The next session as a row with its date tile.
struct NextRow: View {
    let next: HomeToday.Next
    let prefix: String
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HomeRow(
                leading: { DateTile(date: next.date) },
                title: prefix + next.day.name,
                detail: PlanText.summary(next.day, defaultRest: { Catalog.defaultRest($0) }),
                trailing: { Chevron() }
            )
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Divider() }
    }
}
