import Foundation
import Store

extension AskTopic {
    /// One thing the lifter does, and the one fact that helps them do it.
    struct Step: Equatable, Identifiable {
        let title: String
        let detail: String

        var id: String { title }
    }

    /// What the lifter does, in order: connects an AI when there is none, tells it, then reviews what comes back.
    func steps(_ client: AIClient?) -> [Step] {
        let connect = Step(
            title: String(localized: "Connect your AI"),
            detail: String(localized: "Claude, ChatGPT, Gemini or another AI app."))
        return (client == nil ? [connect] : []) + [ask(client), arrives]
    }

    private func ask(_ client: AIClient?) -> Step {
        Step(title: askTitle, detail: client.map { Self.how($0, adding: adding) } ?? before)
    }

    /// "The prompt is already typed. Add your own words, then send."
    static func how(_ client: AIClient, adding: String) -> String {
        switch client.askStyle {
        case .prefilled: String(localized: "The prompt is already typed. \(adding), then send.")
        case .copyAndOpen: String(localized: "Paste the prompt in \(client.name). \(adding), then send.")
        case .copyOnly: String(localized: "Paste the prompt in \(client.name) on your computer. \(adding), then send.")
        }
    }

    /// What goes into the chat beside the prompt.
    private var adding: String {
        self == .coachProgram
            ? String(localized: "Add the program or a photo of it") : String(localized: "Add your own words")
    }

    private var askTitle: String {
        switch self {
        case .newProgram: String(localized: "Ask for your program")
        case .coachProgram: String(localized: "Paste the program, or attach a photo")
        case .session: String(localized: "Say how much time you have")
        case .program, .day: String(localized: "Say what's going on")
        case .exercise: String(localized: "Say what you want instead")
        case .checkIn: String(localized: "Ask how the week went")
        }
    }

    /// The same step before there is an AI to name.
    private var before: String {
        switch self {
        case .newProgram: String(localized: "It builds one from your workouts, your bests and how hard each set was.")
        case .coachProgram: String(localized: "It writes in the same lifts, sets and reps, week by week.")
        case .session: String(localized: "It suggests lifts from your training.")
        case .program, .day: String(localized: "A short night, a sore knee, a busy week.")
        case .exercise: String(localized: "Another lift, a lighter weight or fewer sets.")
        case .checkIn: String(localized: "It reads your workouts and how hard each set was.")
        }
    }

    /// What reaches the app at the end, for the last step.
    var arrives: Step {
        switch self {
        case .newProgram:
            Step(
                title: String(localized: "Review it here"),
                detail: String(localized: "Edit anything. It starts once you accept."))
        case .coachProgram:
            Step(
                title: String(localized: "Check it here against your coach's"),
                detail: String(localized: "It starts once you accept."))
        case .session:
            Step(
                title: String(localized: "Add the lifts it suggests"),
                detail: String(localized: "Tap Add exercise for each. It fills in from your last workout."))
        case .program:
            Step(
                title: String(localized: "Review it here"),
                detail: String(localized: "Your program changes from next week, once you accept."))
        case .day(let date, _, _, _), .exercise(let date, _, _, _):
            Step(
                title: String(localized: "Review it here"),
                detail: String(localized: "Only \(Self.dayName(date)) changes, once you accept."))
        case .checkIn:
            Step(
                title: String(localized: "Read its take on that week"),
                detail: String(localized: "Any change it suggests waits for you to review."))
        }
    }

    /// "today", or "Thursday".
    static func dayName(_ date: Date, calendar: Calendar = .current) -> String {
        calendar.isDateInToday(date) ? String(localized: "today") : date.formatted(.dateTime.weekday(.wide))
    }
}
