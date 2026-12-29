import Foundation
import Training

/// The top of the page with a week's answer: the fact behind its title, the picture that proves it, and what stands
/// under the picture.
public struct CoachSky: Hashable, Sendable {
    public enum Picture: Hashable, Sendable {
        /// A plate for each set or rep, and one for each there is room for.
        case sets(done: Int, toGo: Int)
        case nights
        case weeks
        case lifter(String)
        case land
    }

    public enum Ground: Hashable, Sendable {
        /// What the picture counts, and what it is set against.
        case pair(String, String)
        /// Why, where nothing is counted.
        case words(String)
    }

    /// "Barbell Bench Press is stuck at 195 × 6".
    public var eyebrow: String?
    public var detail: String?
    public var picture: Picture
    public var ground: Ground?

    /// - Parameter proof: the nights and cardio an answer about them is read from.
    public init(_ advice: CoachAdvice, proof: WeekProof?) {
        let answer = advice.answer
        eyebrow = answer.set.flatMap { _ in answer.exerciseId }.map { _ in CoachText.stuckAt(answer) }
        picture = (advice.pictured ?? answer.exerciseId).map(Picture.lifter) ?? .land
        switch answer.kind {
        case .shortSleep:
            let less = CoachText.sleptLess(answer, proof)
            if eyebrow == nil, proof?.isLosing == true {
                eyebrow = less
                detail = String(localized: "Sleep helps you keep muscle while you lose weight")
            } else {
                eyebrow = eyebrow ?? String(localized: "The same weights feel harder")
                detail = less
            }
            if let sleep = proof?.sleep {
                picture = .nights
                ground = CoachText.nights(sleep)
            }
        case .moreCardio:
            detail = CoachText.moreMiles(answer, proof)
            if proof?.weeks.isEmpty == false { picture = .weeks }
        case .moreSets:
            guard let sets = Self.sets(answer) else { break }
            (picture, ground) = sets
        case .stoppingEarly:
            eyebrow = String(localized: "Most of your \(CoachText.muscle(answer)) sets")
            guard let reps = answer.set?.reps, let left = answer.from.map({ Int($0) }), left > 0 else { break }
            picture = .sets(done: reps, toGo: left)
            ground = .pair(
                reps == 1 ? String(localized: "1 rep done") : String(localized: "\(reps) reps done"),
                String(localized: "\(left) more in you"))
        case .shortRest:
            ground = .pair(
                String(localized: "About \(PlanText.rest(Int(answer.from ?? 0))) of rest"),
                String(localized: "Your next set loses reps"))
        case .newLift:
            ground = .words(
                String(localized: "Your effort and sets are there, so give the muscle a new lift to get strong on."))
        case .limit, .missed, .gap, .tired:
            eyebrow = nil
            ground = .words(CoachText.lead(answer, proof: proof))
        }
    }

    /// "6 sets a week now", and how many more most lifters grow on, or have room for.
    private static func sets(_ answer: CoachAnswer) -> (Picture, Ground)? {
        guard let group = answer.group, let from = answer.from else { return nil }
        let range = PlanVolume.range(for: group)
        let isUnder = from < range.lowerBound
        let more = max((isUnder ? range.lowerBound : range.upperBound) - from, 0)
        let now =
            from == 1
            ? String(localized: "1 set a week now") : String(localized: "\(HouseText.sets(from)) sets a week now")
        return (
            .sets(done: Int(from), toGo: Int(more.rounded(.up))),
            .pair(
                now,
                isUnder
                    ? String(localized: "\(HouseText.sets(more)) more to grow")
                    : String(localized: "Room for \(HouseText.sets(more)) more"))
        )
    }
}
