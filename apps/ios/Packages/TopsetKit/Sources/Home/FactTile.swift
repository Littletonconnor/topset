import DesignSystem
import Foundation
import SwiftUI

/// One fact on Home: what it is, a big rounded number with its unit, and
/// one plain line about it.
struct FactTile: View {
    let title: LocalizedStringKey
    let symbol: String
    let value: String
    let unit: String?
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Label(title, systemImage: symbol)
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink2)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(verbatim: value).numberStyle(.lg).fontDesign(.rounded).foregroundStyle(Palette.ink)
                if let unit {
                    Text(verbatim: unit).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .homeCard()
        .accessibilityElement(children: .combine)
    }
}

/// Last night from Apple Health, as two facts against the lifter's usual.
struct LastNightSection: View {
    let lastNight: LastNight

    var body: some View {
        HomeSection("Last night", note: Text("Apple Health")) {
            if lastNight.sleep == nil, lastNight.hrv == nil {
                Text("No sleep or HRV from last night yet. Health fills it in when your watch syncs.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Space.s4).homeCard()
            } else {
                HStack(alignment: .top, spacing: Space.s3) {
                    if let sleep = lastNight.sleep {
                        FactTile(
                            title: "Sleep", symbol: "bed.double", value: LastNight.sleepText(sleep.value),
                            unit: nil, note: sleep.note)
                    }
                    if let hrv = lastNight.hrv {
                        FactTile(
                            title: "HRV", symbol: "waveform.path.ecg", value: String(Int(hrv.value.rounded())),
                            unit: "ms", note: hrv.note)
                    }
                }
                if let nights = lastNight.learningNights {
                    Text("Comparisons start after \(LastNight.nightsNeeded) nights. \(nights) so far.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
    }
}

/// Workouts and working sets this week, from the log alone.
struct ThisWeekSection: View {
    let tally: WeekTally
    let range: String

    var body: some View {
        HomeSection("This week", note: Text(verbatim: range)) {
            HStack(alignment: .top, spacing: Space.s3) {
                FactTile(
                    title: "Workouts", symbol: "calendar", value: "\(tally.workouts)",
                    unit: tally.plannedWorkouts.map { "of \($0)" }, note: workoutsNote)
                FactTile(
                    title: "Sets", symbol: "list.bullet", value: "\(tally.sets)",
                    unit: tally.plannedSets.map { "of \($0)" }, note: "Working sets")
            }
        }
    }

    private var workoutsNote: String {
        guard let planned = tally.plannedWorkouts else { return "Logged this week" }
        return tally.workouts >= planned ? "Week done" : "\(planned - tally.workouts) to go"
    }
}

/// Apple Health, offered once as a quiet row under the plan. ✕ puts it away;
/// Settings › Apple Health still offers it.
struct HealthOfferRow: View {
    let onConnect: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            Image(systemName: "heart.fill").font(.title3).foregroundStyle(Palette.alert)
                .frame(width: 30).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Apple Health").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text("Sleep and HRV next to your plan").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            Button("Connect", action: onConnect).buttonStyle(.pill)
            Button("Not now", systemImage: "xmark", action: onDismiss)
                .labelStyle(.iconOnly)
                .font(.footnote.weight(.bold))
                .foregroundStyle(Palette.ink3)
                .frame(width: HitTarget.min, height: HitTarget.min)
        }
        .padding(.leading, Space.s4)
        .padding(.vertical, Space.s2)
        .homeCard()
    }
}
