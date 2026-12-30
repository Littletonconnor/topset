import Foundation
import Training

/// What a program leaves out, in words: what the muscle needs, and why
/// what the program does for it now isn't enough.
extension CoachText {
    struct Gap {
        /// "triceps", for the page's small title.
        var muscle: String
        /// What it needs: "an overhead extension".
        var need: String
        var lead: String

        /// "Your triceps need an overhead extension".
        var title: String {
            muscle.hasSuffix("s")
                ? String(localized: "Your \(muscle) need \(need)") : String(localized: "Your \(muscle) needs \(need)")
        }
    }

    static func gap(_ job: MuscleJob?) -> Gap {
        job.flatMap { words[$0] } ?? Gap(muscle: "", need: "", lead: "")
    }

    private static let ownLift = String(localized: "their own lift")

    private static let words: [MuscleJob: Gap] = legs.merging(upper) { first, _ in first }

    private static let legs: [MuscleJob: Gap] = [
        .legCurl: Gap(
            muscle: String(localized: "hamstrings"), need: String(localized: "a leg curl"),
            lead: String(
                localized: "They bend the knee as well as extend the hip, and squats and hinges skip that half.")),
        .hinge: Gap(
            muscle: String(localized: "hamstrings"), need: String(localized: "a hinge"),
            lead: String(
                localized: "A hinge loads them in a deep stretch at the hip, which leg curls and squats don’t.")),
        .kneeExtension: Gap(
            muscle: String(localized: "quads"), need: String(localized: "a leg extension"),
            lead: String(
                localized: "Squats and presses barely work the quad muscle that crosses your hip. Leg extensions do.")),
        .calves: Gap(
            muscle: String(localized: "calves"), need: ownLift,
            lead: String(localized: "Squats and presses barely work them. Raises through a full stretch do.")),
    ]

    private static let upper: [MuscleJob: Gap] = [
        .verticalPull: Gap(
            muscle: String(localized: "back"), need: String(localized: "a pulldown"),
            lead: String(localized: "Pulling from overhead trains your lats from a full stretch, which rows don’t.")),
        .row: Gap(
            muscle: String(localized: "back"), need: String(localized: "a row"),
            lead: String(localized: "Pulldowns train your lats. Rows bring in the upper back between your shoulders.")),
        .upperChest: Gap(
            muscle: String(localized: "chest"), need: String(localized: "an incline press"),
            lead: String(localized: "Flat presses train the upper chest less. An incline puts it to work.")),
        .sideDelts: Gap(
            muscle: String(localized: "side delts"), need: ownLift,
            lead: String(localized: "Presses mostly work the front of your shoulders. Raises train the side.")),
        .rearDelts: Gap(
            muscle: String(localized: "rear delts"), need: ownLift,
            lead: String(localized: "Rows only work them a little, and presses not at all.")),
        .tricepsOverhead: Gap(
            muscle: String(localized: "triceps"), need: String(localized: "an overhead extension"),
            lead: String(
                localized: "With your arms overhead they work at a full stretch, which builds more than pushdowns do.")),
        .biceps: Gap(
            muscle: String(localized: "biceps"), need: String(localized: "a curl"),
            lead: String(localized: "Rows and pulldowns only train them part of the way. Curls finish the job.")),
        .abs: Gap(
            muscle: String(localized: "abs"), need: ownLift,
            lead: String(
                localized: "Big lifts only ask them to brace. Add weight to a crunch and they grow like the rest.")),
    ]
}
