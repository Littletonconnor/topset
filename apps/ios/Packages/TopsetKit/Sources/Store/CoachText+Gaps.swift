import Foundation
import Training

/// What a program leaves out, in words: what the muscle needs, what the
/// program does for it now, and why that isn't enough.
extension CoachText {
    struct Gap {
        /// "triceps", for the page's small title.
        var muscle: String
        /// What it needs: "an overhead extension".
        var need: String
        /// Today's row: what the program does now.
        var detail: String
        var lead: String

        /// "Your triceps need an overhead extension".
        var title: String {
            muscle.hasSuffix("s")
                ? String(localized: "Your \(muscle) need \(need)") : String(localized: "Your \(muscle) needs \(need)")
        }
    }

    static func gap(_ job: MuscleJob?) -> Gap {
        job.flatMap { words[$0] } ?? Gap(muscle: "", need: "", detail: "", lead: "")
    }

    private static let ownLift = String(localized: "their own lift")

    private static let words: [MuscleJob: Gap] = legs.merging(upper) { first, _ in first }

    private static let legs: [MuscleJob: Gap] = [
        .legCurl: Gap(
            muscle: String(localized: "hamstrings"), need: String(localized: "a leg curl"),
            detail: String(localized: "Nothing bends your knee against weight"),
            lead: String(
                localized: "They bend the knee as well as extend the hip, and squats and hinges skip that half.")),
        .hinge: Gap(
            muscle: String(localized: "hamstrings"), need: String(localized: "a hinge"),
            detail: String(localized: "Nothing loads them in a stretch"),
            lead: String(
                localized: "A hinge loads them in a deep stretch at the hip, which leg curls and squats don’t.")),
        .kneeExtension: Gap(
            muscle: String(localized: "quads"), need: String(localized: "a leg extension"),
            detail: String(localized: "Squats leave part of them behind"),
            lead: String(
                localized: "Squats and presses barely work the quad muscle that crosses your hip. Leg extensions do.")),
        .calves: Gap(
            muscle: String(localized: "calves"), need: ownLift,
            detail: String(localized: "Squats barely work them"),
            lead: String(localized: "Squats and presses barely work them. Raises through a full stretch do.")),
    ]

    private static let upper: [MuscleJob: Gap] = [
        .verticalPull: Gap(
            muscle: String(localized: "back"), need: String(localized: "a pulldown"),
            detail: String(localized: "Nothing pulls from overhead"),
            lead: String(localized: "Pulling from overhead trains your lats from a full stretch, which rows don’t.")),
        .row: Gap(
            muscle: String(localized: "back"), need: String(localized: "a row"),
            detail: String(localized: "Nothing pulls in toward your chest"),
            lead: String(localized: "Pulldowns train your lats. Rows bring in the upper back between your shoulders.")),
        .upperChest: Gap(
            muscle: String(localized: "chest"), need: String(localized: "an incline press"),
            detail: String(localized: "Flat presses reach the top less"),
            lead: String(localized: "Flat presses train the upper chest less. An incline puts it to work.")),
        .sideDelts: Gap(
            muscle: String(localized: "side delts"), need: ownLift,
            detail: String(localized: "Presses barely work them"),
            lead: String(localized: "Presses mostly work the front of your shoulders. Raises train the side.")),
        .rearDelts: Gap(
            muscle: String(localized: "rear delts"), need: ownLift,
            detail: String(localized: "Rows only work them a little"),
            lead: String(localized: "Rows only work them a little, and presses not at all.")),
        .tricepsOverhead: Gap(
            muscle: String(localized: "triceps"), need: String(localized: "an overhead extension"),
            detail: String(localized: "Nothing trains them stretched"),
            lead: String(
                localized: "With your arms overhead they work at a full stretch, which builds more than pushdowns do.")),
        .biceps: Gap(
            muscle: String(localized: "biceps"), need: String(localized: "a curl"),
            detail: String(localized: "Rows only do part of the work"),
            lead: String(localized: "Rows and pulldowns only train them part of the way. Curls finish the job.")),
        .abs: Gap(
            muscle: String(localized: "abs"), need: ownLift,
            detail: String(localized: "Squats barely work them"),
            lead: String(
                localized: "Big lifts only ask them to brace. Add weight to a crunch and they grow like the rest.")),
    ]
}
