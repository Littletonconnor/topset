import Foundation
import Store

extension GuideTopic {
    static var friends: [GuideTopic] { adding + racing }

    /// "miles", or "km" for a kilogram lifter, as challenges say it.
    private static var miles: String { ChallengeArrival.distanceWord }

    private static var adding: [GuideTopic] {
        [
            GuideTopic(
                id: "add-friend", symbol: "person.badge.plus", lift: "kettlebell-swing", title: "Add a friend",
                text:
                    "Send your link. Once they accept, you see each other's workouts and weights and can challenge each other.",
                place: "You › Friends",
                picture: .rows([
                    GuideRow(lead: .person("Maya"), title: "Maya", detail: "Push, yesterday"),
                    GuideRow(lead: .person("Ana"), title: "Ana", detail: "Legs, Monday"),
                    GuideRow(lead: .symbol("person.badge.plus"), title: "Invite a friend"),
                ])),
            GuideTopic(
                id: "bar-and-trail", symbol: "person.2", lift: "deadlift", title: "See your friends' workouts",
                text:
                    "A kettlebell stands for each day a friend trained in the last 7 days. Tap a friend to see their lifts. Walks and runs move you all up one trail, which starts again on Monday.",
                place: "Today › Friends",
                picture: .rows([
                    GuideRow(lead: .person("Maya"), title: "Maya", detail: "Push, yesterday"),
                    GuideRow(lead: .person("Ana"), title: "Ana", detail: "Legs, Monday"),
                    GuideRow(lead: .symbol("figure.walk"), title: "The trail", trail: .value("23 \(miles)")),
                ])),
        ]
    }

    private static var racing: [GuideTopic] {
        [
            GuideTopic(
                id: "challenge", symbol: "flag.checkered", lift: "push-up", title: "Challenge a friend",
                text:
                    "Tap one friend or several, then tap a picture for its three steps: the last is how you win. Hurt or sick? End it from ⋯ on the challenge, with no winner.",
                place: "Today › Friends › +",
                picture: .rows([
                    GuideRow(lead: .person("You"), title: "You", trail: .value("64 push-ups")),
                    GuideRow(lead: .person("Maya"), title: "Maya", trail: .value("51 push-ups")),
                ])),
            GuideTopic(
                id: "trophies", symbol: "trophy", lift: "snatch", title: "See who leads",
                text:
                    "Every challenge you win gives you a trophy. The leaderboard shows who has the most, who holds each record, and who finishes their plan most weeks.",
                place: "Today › Friends › Leaderboard",
                picture: .rows([
                    GuideRow(lead: .person("Maya"), title: "1st · Maya", trail: .value("9 trophies")),
                    GuideRow(lead: .person("You"), title: "2nd · You", trail: .value("7 trophies")),
                    GuideRow(lead: .person("Ana"), title: "3rd · Ana", trail: .value("5 trophies")),
                ])),
        ]
    }
}
