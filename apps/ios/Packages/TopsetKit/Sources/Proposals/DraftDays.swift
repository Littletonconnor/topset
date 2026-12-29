import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A draft's week: each day a tap from its lifts, so the whole program can be read before accepting.
struct DraftDays: View {
    let days: [ProgramDay]
    /// The AI that drafted it: "Claude".
    let author: String

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .headline) private var nameWidth: CGFloat = 44

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                if index > 0 { Divider().padding(.leading, Space.s4) }
                NavigationLink {
                    DraftDayPage(day: day, author: author)
                } label: {
                    row(day, place: index + 1)
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface()
    }

    private func row(_ day: ProgramDay, place: Int) -> some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout =
            isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: Space.s3))
        return HStack(spacing: Space.s3) {
            layout {
                Text(verbatim: day.weekday?.short ?? "\(place)").font(.topsetHeadline).foregroundStyle(Palette.ink2)
                    .frame(minWidth: isLarge ? nil : nameWidth, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: PlanText.contents(day)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// One day of a draft: every lift with its sets and reps, and where its first workout starts.
private struct DraftDayPage: View {
    let day: ProgramDay
    let author: String

    @Environment(\.modelContext) private var context
    /// The next load your own sets give each exercise, read once in one
    /// fetch rather than on every render.
    @State private var lastLb: [String: Double] = [:]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s3) {
                DraftDayCard(day: day, lastLb: lastLb)
                Text(verbatim: note)
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Space.s1)
            }
            .padding(Space.s4)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: day.name))
        .onAppear {
            lastLb = ExerciseStatsQuery.nextLoads(for: Set(day.prescriptions.map(\.exerciseID)), in: context)
        }
    }

    /// Where the weights come from, in one line under the lifts.
    private var note: String {
        "Starting weights come from your recent sets, "
            + "or \(author)’s pick for new lifts. A lift with no weight starts where you choose."
    }
}

/// Each exercise of a day with its
/// sets and reps and, under them, its starting weight.
private struct DraftDayCard: View {
    let day: ProgramDay
    let lastLb: [String: Double]

    /// The weeks a program writes out, under the sets themselves when each has its own weight.
    private static func lines(_ prescription: Prescription) -> [String] {
        (prescription.isSetBySet ? [PlanText.setsAndReps(prescription)] : []) + PlanText.weekLines(prescription)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(day.prescriptions) { prescription in
                HStack(spacing: Space.s3) {
                    ExerciseIcon(prescription.exerciseID, size: 36)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: Catalog.name(prescription.exerciseID))
                            .font(.topsetCallout).foregroundStyle(Palette.ink)
                            .maxLines(2)
                        ForEach(Self.lines(prescription), id: \.self) { line in
                            DottedText(verbatim: line).font(.topsetFootnote).monospacedDigit().foregroundStyle(
                                Palette.ink2)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.s2)
                    VStack(alignment: .trailing, spacing: 1) {
                        if !prescription.isSetBySet {
                            Text(verbatim: PlanText.setsAndReps(prescription))
                                .font(.system(.callout, design: .rounded, weight: .semibold))
                                .foregroundStyle(Palette.ink)
                        }
                        if let start = PlanText.start(prescription, lastLb: lastLb[prescription.exerciseID]) {
                            Text(verbatim: start)
                                .font(.system(.footnote, design: .rounded, weight: .medium))
                                .foregroundStyle(Palette.ink2)
                        }
                    }
                    .monospacedDigit()
                    .fixedSize()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
    }
}
