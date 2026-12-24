import Foundation

/// One page of You › Guide: a question answered in two sentences, one picture
/// made from the app's own parts, and where to find it. Written in the same
/// work as the feature it explains.
struct GuideTopic: Identifiable {
    typealias Words = String.LocalizationValue

    let id: String
    let symbol: String
    /// The lift its page opens on.
    let lift: String
    let title: Words
    /// The page's own title, where it asks what the list names: "Missed a day?".
    var question: Words?
    let text: Words
    /// The way there, in the app's own names: "Programs › Change log".
    let place: Words
    let picture: GuidePicture

    var heading: String { String(localized: question ?? title) }

    /// A lifter in their first year reads the reps they had left, never RPE.
    static func groups(countsRepsLeft: Bool) -> [GuideTopicGroup] {
        [
            GuideTopicGroup(title: "In a workout", topics: workout(countsRepsLeft: countsRepsLeft)),
            GuideTopicGroup(title: "Your plan", topics: plan),
            GuideTopicGroup(title: "Your progress", topics: progress),
            GuideTopicGroup(title: "Friends and challenges", topics: friends),
            GuideTopicGroup(title: "Your AI", topics: assistant),
            GuideTopicGroup(title: "Your data", topics: data),
        ]
    }

    static func find(_ id: String, countsRepsLeft: Bool) -> GuideTopic? {
        groups(countsRepsLeft: countsRepsLeft).lazy.flatMap(\.topics).first { $0.id == id }
    }
}
