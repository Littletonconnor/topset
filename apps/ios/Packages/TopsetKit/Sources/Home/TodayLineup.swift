import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// A day's lifts on Today's card: each one's drawing, name, sets and reps,
/// and the weight it starts at. Five at most; the rest are counted. Under the
/// first lift with a last time, the set to beat: what today is about.
struct TodayLineup: View {
    struct Beat: Equatable {
        let exerciseID: String
        let text: String
    }

    /// The day as its workout would open.
    let day: ProgramDay
    var beat: Beat?
    /// Lifts that joined from a missed day, by slot key.
    var joined: [String: ProgramDay.Source] = [:]
    /// How many lifts it names before counting the rest.
    var shown = Self.shown
    @ScaledMetric(relativeTo: .body) private var drawing: CGFloat = 40
    @Environment(\.dynamicTypeSize) private var typeSize

    static let shown = 5

    /// One fewer when a line over the lifts, or a set to beat with lifts left to count, takes its room:
    /// Start stays above the tab bar.
    static func shown(of day: ProgramDay, beat: Beat?, under detail: String?) -> Int {
        detail != nil || (beat != nil && day.prescriptions.count > shown) ? shown - 1 : shown
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(day.prescriptions.prefix(shown)) { prescription in
                HStack(spacing: Space.s3) {
                    ExerciseIcon(prescription.exerciseID, size: min(drawing, 56))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: Catalog.name(prescription.exerciseID)).font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        Text(verbatim: work(prescription)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        if let beat, beat.exerciseID == prescription.exerciseID {
                            Text(verbatim: beat.text).font(.topsetFootnote.weight(.semibold)).monospacedDigit()
                                .foregroundStyle(Palette.ink)
                        }
                        // Beside the name there is room for neither at the largest sizes.
                        if typeSize.isAccessibilitySize { start(prescription) }
                    }
                    Spacer(minLength: Space.s2)
                    if !typeSize.isAccessibilitySize { start(prescription) }
                }
                .accessibilityElement(children: .combine)
            }
            if day.prescriptions.count > shown {
                let more = day.prescriptions.count - shown
                Text(verbatim: more == 1 ? "1 more lift" : "\(more) more lifts").font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
        }
    }

    /// "2 × 6–8", and "From Tuesday, 2 × 6–8" for a lift that joined from a missed day.
    private func work(_ prescription: Prescription) -> String {
        let work = PlanText.work(prescription)
        guard let weekday = joined[prescription.slotKey]?.weekday else { return work }
        return String(localized: "From \(weekday.name), \(work)")
    }

    @ViewBuilder
    private func start(_ prescription: Prescription) -> some View {
        if let start = PlanText.startWeight(prescription, lastLb: nil) {
            Text(verbatim: start).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink)
        }
    }

    /// The first shown lift that opens heavier because of a harder one, and
    /// where its weight comes from. It takes the set to beat's place: last
    /// time's set was too light to aim for.
    static func fromHarder(_ opening: OpeningDay) -> Beat? {
        opening.day.prescriptions.prefix(shown).lazy.compactMap { prescription in
            opening.fromHarder[prescription.slotKey].map { Beat(exerciseID: prescription.exerciseID, text: $0) }
        }.first
    }

    /// The set to beat, under the first shown lift whose last time has one.
    /// Timed, distance and assisted lifts have none: more there isn't a beat.
    static func beat(_ day: ProgramDay, lastSets: [String: [SetInput]]) -> Beat? {
        for prescription in day.prescriptions.prefix(shown) {
            let id = prescription.exerciseID
            guard let tracking = Catalog.exercise(id)?.tracking, tracking == .weightReps || tracking == .reps,
                let text = VersusLastTime.toBeat(lastSets[id] ?? [])
            else { continue }
            return Beat(exerciseID: id, text: text)
        }
        return nil
    }

}
