import Foundation
import Store

extension GuideTopic {
    static var friends: [GuideTopic] { adding + racing }

    /// "miles", or "km" for a kilogram lifter, as races say it.
    private static var miles: String { ChallengeArrival.distanceWord }

    private static var adding: [GuideTopic] {
        [
            GuideTopic(
                id: "add-friend", symbol: "person.badge.plus", lift: "kettlebell-swing", title: "Add a friend",
                text: "Send your link. Once they accept, you see each other's week, new bests and workouts.",
                place: "You › Friends",
                picture: .rows([
                    GuideRow(lead: .person("Maya"), title: "Maya", detail: "2 of 4 days this week"),
                    GuideRow(lead: .person("Ana"), title: "Ana", detail: "3 of 3 days this week"),
                    GuideRow(lead: .symbol("person.badge.plus"), title: "Invite a friend"),
                ])),
            GuideTopic(
                id: "bar-and-trail", symbol: "dumbbell", lift: "deadlift", title: "Fill your bar beside friends",
                text:
                    "Everyone has a bar as long as their own plan, and each workout puts a plate on it. Walks and runs move you all up one trail. Both start again on Monday.",
                place: "Today › Friends",
                picture: .rows([
                    GuideRow(lead: .person("You"), title: "You", trail: .value("2 of 4")),
                    GuideRow(lead: .person("Maya"), title: "Maya", trail: .value("3 of 4")),
                    GuideRow(lead: .symbol("figure.walk"), title: "The trail", trail: .value("23 \(miles)")),
                ])),
            GuideTopic(
                id: "cheer", symbol: "hands.clap", lift: "clean-and-jerk", title: "Cheer a friend on",
                text:
                    "They see your cheer on Today, and again before the first set of their next workout. When they train, Today tells you.",
                place: "Today › Friends",
                picture: .rows([
                    GuideRow(
                        lead: .person("Maya"), title: "Maya", detail: "Finished Squat, 14 sets",
                        trail: .button("Cheer"))
                ])),
        ]
    }

    private static var racing: [GuideTopic] {
        [
            GuideTopic(
                id: "race-workouts", symbol: "flag.checkered", lift: "back-squat", title: "Race on workouts",
                text:
                    "Each of you fills a bar as long as your own plan, so 3 days against 5 is fair. The fullest on Sunday wins.",
                place: "Today › Friends › Start",
                picture: .rows([
                    GuideRow(lead: .person("You"), title: "You", trail: .value("2 of 3")),
                    GuideRow(lead: .person("Maya"), title: "Maya", trail: .value("3 of 4")),
                ])),
            GuideTopic(
                id: "race-distance", symbol: "figure.walk", lift: "walk", title: "Race on walks and runs",
                text: "Walking counts the same as running. Whoever has gone furthest on Sunday wins.",
                place: "Today › Friends › Start",
                picture: .rows([
                    GuideRow(lead: .person("Ana"), title: "Ana", trail: .value("9.2 \(miles)")),
                    GuideRow(lead: .person("You"), title: "You", trail: .value("6.4 \(miles)")),
                ])),
            GuideTopic(
                id: "call-off", symbol: "xmark", lift: "plank", title: "Call off a race",
                text: "Hurt or sick? End it for both of you with no winner, and race again when you're back.",
                place: "The race › ⋯",
                picture: .rows([GuideRow(lead: .symbol("xmark"), title: "Call it off")])),
            GuideTopic(
                id: "trophies", symbol: "trophy", lift: "snatch", title: "See your trophies",
                text: "Every race you win is kept with its result.",
                place: "Today › Friends › Past races",
                picture: .rows([
                    GuideRow(lead: .symbol("trophy"), title: "Workouts race won", detail: "With Maya"),
                    GuideRow(
                        lead: .symbol("trophy"), title: "\(ChallengeArrival.distanceTitle) race won",
                        detail: "With Ana"),
                ])),
        ]
    }
}
