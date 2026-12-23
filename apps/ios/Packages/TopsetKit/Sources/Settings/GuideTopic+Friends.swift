import Foundation
import Store

extension GuideTopic {
    static var friends: [GuideTopic] { oneFriend + groupChallenges + afterwards }

    /// "miles", or "km" for a kilogram lifter, as the challenges say it.
    private static var miles: String { ChallengeArrival.distanceWord }

    private static var oneFriend: [GuideTopic] {
        [
            GuideTopic(
                id: "add-friend", symbol: "person.badge.plus", title: "Add a friend",
                text: "Send your link. Once they accept, you see each other's week, new bests and workouts.",
                place: "You › Friends",
                picture: .rows([
                    GuideRow(lead: .person("Maya"), title: "Maya", detail: "2 of 4 days this week"),
                    GuideRow(lead: .person("Ana"), title: "Ana", detail: "3 of 3 days this week"),
                    GuideRow(lead: .symbol("person.badge.plus"), title: "Invite a friend"),
                ])),
            GuideTopic(
                id: "challenge-friend", symbol: "person.2", title: "Challenge one friend",
                text:
                    "Compete over a week of workouts, a week of \(miles), or est. max on one lift. Lifts are paced by level, so a newer lifter can win.",
                place: "Today › Challenges › +",
                picture: .rows([
                    GuideRow(lead: .symbol("dumbbell"), title: "Workouts duel", detail: "One week"),
                    GuideRow(
                        lead: .symbol("figure.run"), title: "\(ChallengeArrival.distanceTitle) duel",
                        detail: "One week"),
                    GuideRow(
                        lead: .symbol("chart.line.uptrend.xyaxis"), title: "Lift duel", detail: "Est. max on one lift"),
                ])),
        ]
    }

    private static var groupChallenges: [GuideTopic] {
        [
            GuideTopic(
                id: "workouts-race", symbol: "flag.checkered", title: "Start a workouts race",
                text:
                    "Up to 12 people score points for doing their own plan. Someone wins each week, and there's a champion after 12.",
                place: "Today › Challenges › + › A group",
                picture: .rows([
                    GuideRow(
                        lead: .place(1, "Maya"), title: "Maya", detail: "2 of 4 days", trail: .value("150")),
                    GuideRow(lead: .place(2, "You"), title: "You", detail: "2 of 4 days", trail: .value("136")),
                    GuideRow(lead: .place(3, "Ana"), title: "Ana", detail: "2 of 4 days", trail: .value("122")),
                ])),
            GuideTopic(
                id: "together", symbol: "target", title: "Work toward one goal together",
                text:
                    "Add everyone's planned days into one target for the month. Nobody is ranked. With one friend, start a Week together.",
                place: "Today › Challenges › +",
                picture: .rows([
                    GuideRow(title: "Everyone's days", detail: "This month", trail: .value("22 of 36")),
                    GuideRow(lead: .person("You"), title: "You", trail: .value("8")),
                    GuideRow(lead: .person("Maya"), title: "Maya", trail: .value("8")),
                    GuideRow(lead: .person("Ana"), title: "Ana", trail: .value("6")),
                ])),
            GuideTopic(
                id: "run-group", symbol: "figure.run", title: "Run as a group",
                text:
                    "Race for the most \(miles) in 4 weeks with up to 30 people, or share one \(miles) goal every month.",
                place: "Today › Challenges › + › A group",
                picture: .rows([
                    GuideRow(lead: .place(1, "Ana"), title: "Ana", trail: .value("14.2 \(miles)")),
                    GuideRow(lead: .place(2, "You"), title: "You", trail: .value("11.6 \(miles)")),
                    GuideRow(lead: .place(3, "Maya"), title: "Maya", trail: .value("9.8 \(miles)")),
                ])),
        ]
    }

    private static var afterwards: [GuideTopic] {
        [
            GuideTopic(
                id: "pause", symbol: "pause", title: "Pause a challenge",
                text: "Hurt or sick? Pause ends a challenge with no result, and you can start a rematch later.",
                place: "The challenge › ⋯",
                picture: .rows([
                    GuideRow(lead: .symbol("info.circle"), title: "How it works"),
                    GuideRow(lead: .symbol("pause"), title: "Pause for illness or injury"),
                ])),
            GuideTopic(
                id: "cheer", symbol: "hands.clap", title: "Cheer a workout",
                text: "Tap Cheer on a friend's workout to let them know you saw it.",
                place: "Today › Friends",
                picture: .rows([
                    GuideRow(
                        lead: .person("Maya"), title: "Maya", detail: "Finished Squat, 14 sets",
                        trail: .button("Cheer"))
                ])),
            GuideTopic(
                id: "trophies", symbol: "trophy", title: "See your trophies",
                text: "Every challenge you win or finish together is kept with its result.",
                place: "Today › Challenges › Past challenges",
                picture: .rows([
                    GuideRow(lead: .symbol("trophy"), title: "Workouts race", detail: "Champion of 6"),
                    GuideRow(lead: .symbol("trophy"), title: "Week together", detail: "With Maya, 7 of 7 days"),
                ])),
        ]
    }
}
