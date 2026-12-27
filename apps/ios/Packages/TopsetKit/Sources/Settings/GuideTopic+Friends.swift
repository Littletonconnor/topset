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
                    "Each friend has a dot for every workout in the last 3 months. Tap a friend to see their lifts. Walks and runs move you all up one trail, which starts again on Monday.",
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
                id: "race-first", symbol: "flag.checkered", lift: "push-up", title: "Challenge a friend",
                text:
                    "Pick 1 v 1 or Group, then tap a picture for its three steps. Push-ups, a dead hang, a deck of cards, reps at one weight or a mile: the name says how you win.",
                place: "Today › Friends › +",
                picture: .rows([
                    GuideRow(lead: .person("You"), title: "You", trail: .value("64 push-ups")),
                    GuideRow(lead: .person("Maya"), title: "Maya", trail: .value("51 push-ups")),
                ])),
            GuideTopic(
                id: "race-workouts", symbol: "figure.strengthtraining.functional", lift: "back-squat",
                title: "Pull a rope with friends",
                text:
                    "Every set you finish pulls the rope your way, counted as a share of your own plan, so 3 days a week against 5 is even. Sets past your plan don't pull. With several friends you pull in two sides.",
                place: "Today › Friends › +",
                picture: .rows([
                    GuideRow(lead: .person("You"), title: "You", trail: .value("38 of 52 sets")),
                    GuideRow(lead: .person("Maya"), title: "Maya", trail: .value("29 of 45 sets")),
                ])),
            GuideTopic(
                id: "race-lift", symbol: "chart.line.uptrend.xyaxis", lift: "barbell-bench-press",
                title: "Raise the bar on one lift",
                text:
                    "Pick a lift you both train, for two weeks or more. Your bar goes up a hole for each half percent your est. max gains, and the highest wins. It counts percent, so a lighter bar can beat a heavier one.",
                place: "Today › Friends › +",
                picture: .rows([
                    GuideRow(lead: .person("You"), title: "You", trail: .value("+3.2%")),
                    GuideRow(lead: .person("Maya"), title: "Maya", trail: .value("+1.8%")),
                ])),
            GuideTopic(
                id: "race-distance", symbol: "figure.walk", lift: "walk", title: "See who goes furthest",
                text:
                    "Walking counts the same as running. Whoever has gone furthest at the end wins. Turn on Head start and whoever covers less in a usual week starts further along.",
                place: "Today › Friends › +",
                picture: .rows([
                    GuideRow(lead: .person("Ana"), title: "Ana", trail: .value("9.2 \(miles)")),
                    GuideRow(lead: .person("You"), title: "You", trail: .value("6.4 \(miles)")),
                ])),
            GuideTopic(
                id: "race-games", symbol: "square.grid.3x3", lift: "push-up", title: "Play a game with friends",
                text:
                    "Throw a ball on with each workout, get three in a row on a bingo card, or match a friend's push-ups. Two you win together: keep the sun up until the end, or carry a baton to the flag.",
                place: "Today › Friends › +",
                picture: .rows([
                    GuideRow(lead: .person("Maya"), title: "Maya", trail: .value("Has the ball")),
                    GuideRow(lead: .person("You"), title: "You", trail: .value("5 squares")),
                ])),
            GuideTopic(
                id: "race-several", symbol: "person.3", lift: "sled-push", title: "Challenge several friends",
                text:
                    "Tap Group when you start one, then up to nine faces. It starts once everyone has answered, or after 3 days with whoever is in. Everyone tied at the top wins.",
                place: "Today › Friends › +",
                picture: .rows([
                    GuideRow(lead: .person("Maya"), title: "1st · Maya", trail: .value("140 min")),
                    GuideRow(lead: .person("You"), title: "2nd · You", trail: .value("95 min")),
                    GuideRow(lead: .person("Ana"), title: "3rd · Ana", trail: .value("60 min")),
                ])),
            GuideTopic(
                id: "end-challenge", symbol: "xmark", lift: "plank", title: "End a challenge",
                text:
                    "Hurt or sick? End it for both of you with no winner, and start again when you're back. One with several friends goes on when you leave.",
                place: "The challenge › ⋯",
                picture: .rows([GuideRow(lead: .symbol("xmark"), title: "End challenge")])),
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
