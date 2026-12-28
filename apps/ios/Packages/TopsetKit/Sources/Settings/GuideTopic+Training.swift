import Foundation
import Training

/// The plan, and what comes of following it.
extension GuideTopic {
    static var plan: [GuideTopic] {
        [
            GuideTopic(
                id: "program", symbol: "list.bullet.rectangle", lift: "power-clean", title: "Get a program",
                text:
                    "Say what you want most and get a finished program, with a reason for every lift. Or write your own.",
                place: "Train › +",
                picture: .rows([
                    GuideRow(lead: .symbol("wand.and.stars"), title: "Find my program"),
                    GuideRow(lead: .symbol("square.and.pencil"), title: "Build it yourself"),
                    GuideRow(lead: .symbol("sparkles"), title: "Ask your AI"),
                ])),
            GuideTopic(
                id: "weights", symbol: "chart.line.uptrend.xyaxis", lift: "barbell-bench-press",
                title: "How weights go up",
                text:
                    "Reach the top of the rep range on every set and the weight goes up next time. In your first year, finishing every rep is enough on the big barbell lifts.",
                place: "⋯ › Why this weight",
                picture: .rows([
                    GuideRow(
                        title: "Today", detail: "10, 10 and 10 reps",
                        trail: .value(GuidePicture.load(lb: 135, kg: 60))),
                    GuideRow(
                        title: "Next time", detail: "8–10 reps",
                        trail: .value(GuidePicture.load(lb: 140, kg: 62.5))),
                ])),
            GuideTopic(
                id: "change-day", symbol: "calendar", lift: "barbell-row", title: "Change one day",
                text: "Swap a lift or change its sets, then say if it lasts this week or from now on.",
                place: "Train › the day",
                picture: .rows([
                    GuideRow(
                        lead: .lift("barbell-bench-press"), title: "Bench Press", detail: "3 × 8–10"),
                    GuideRow(lead: .symbol("calendar"), title: "Just this week"),
                    GuideRow(lead: .symbol("repeat"), title: "From now on"),
                ])),
            GuideTopic(
                id: "short-time", symbol: "clock", lift: "dumbbell-curl", title: "Short on time",
                text: "Pick how long you have. Your main lifts stay and the rest is trimmed, for that workout only.",
                place: "Today › ⋯ › Short on time",
                picture: .rows([
                    GuideRow(title: "Full workout"),
                    GuideRow(title: "45 min", trail: .check),
                    GuideRow(title: "30 min"),
                ])),
            GuideTopic(
                id: "missed-day", symbol: "calendar.badge.clock", lift: "back-squat", title: "Missed a day",
                question: "Missed a day?",
                text:
                    "Today offers the best fix: move it to a day that still fits, add its first lifts to your next workout, or skip it. The rest of the week stays as planned.",
                place: "Today, the day after",
                picture: .rows([
                    GuideRow(lead: .day("Mon"), title: "Bench", detail: "Done", trail: .check),
                    GuideRow(lead: .day("Wed"), title: "Squat", detail: "Missed", trail: .button("Move")),
                    GuideRow(lead: .day("Fri"), title: "Deadlift", detail: "Planned"),
                ])),
            GuideTopic(
                id: "goals", symbol: "flag", lift: "back-squat", title: "Goals for your big lifts",
                text:
                    "Each big lift has a goal for the end of your program, and says if you're on pace. Make one easier or harder, or pick your own.",
                place: "Train › your program › Goals",
                picture: .rows([
                    GuideRow(
                        lead: .lift("back-squat"), title: "Back Squat", detail: "On pace",
                        trail: .value(GuidePicture.load(lb: 265, kg: 120))),
                    GuideRow(
                        lead: .lift("barbell-bench-press"), title: "Bench Press", detail: "Behind",
                        trail: .value(GuidePicture.load(lb: 195, kg: 87.5))),
                ])),
            GuideTopic(
                id: "undo", symbol: "arrow.uturn.backward", lift: "romanian-deadlift", title: "Undo a change",
                text: "Every edit is kept as a version, whether you made it or your AI did. Undo any of them.",
                place: "Train › your program › ⋯ › Change log",
                picture: .rows([
                    GuideRow(title: "Bench Press, 3 to 4 sets", detail: "You, today", trail: .button("Undo")),
                    GuideRow(title: "Squat moved to Thursday", detail: "You, Monday", trail: .button("Undo")),
                ])),
        ]
    }

    static var progress: [GuideTopic] {
        [
            GuideTopic(
                id: "find-lift", symbol: "magnifyingglass", lift: "front-squat", title: "Find a lift",
                text:
                    "Search by name to see how your weight has moved, and what you did last time.",
                place: "History",
                picture: .rows([
                    GuideRow(
                        lead: .lift("barbell-bench-press"), title: "Bench Press", detail: "Est. max",
                        trail: .value(GuidePicture.load(lb: 180, kg: 80))),
                    GuideRow(
                        lead: .lift("back-squat"), title: "Back Squat", detail: "Est. max",
                        trail: .value(GuidePicture.load(lb: 245, kg: 110))),
                ])),
            GuideTopic(
                id: "look-back", symbol: "clock.arrow.circlepath", lift: "pull-up", title: "Look back at a day",
                text:
                    "Open the calendar and tap a day to see its sets. Do this again starts the same workout today, and Edit sets in ⋯ fixes a number you typed wrong.",
                place: "History › Calendar", picture: .week),
            GuideTopic(
                id: "pinned", symbol: "pin", lift: "overhead-press", title: "Pin the numbers you care about",
                text:
                    "Choose the numbers Today shows under Your progress, such as sets per muscle or body weight. See all opens their full charts.",
                place: "Today › ⋯ › Edit Pinned",
                picture: .rows([
                    GuideRow(title: "Records", trail: .toggle(true)),
                    GuideRow(title: "Sets per muscle", trail: .toggle(true)),
                    GuideRow(title: "Body weight", trail: .toggle(false)),
                ])),
            GuideTopic(
                id: "body", symbol: "scalemass", lift: "bodyweight-squat", title: "Track your body",
                text:
                    "Log weight, measurements and photos. Weight reads as an average, so one heavy morning doesn't throw it off.",
                place: "You › Body",
                picture: .rows([
                    GuideRow(title: "7-day average", trail: .value(GuidePicture.load(lb: 181, kg: 82))),
                    GuideRow(title: "This morning", trail: .value(GuidePicture.load(lb: 183, kg: 83))),
                ])),
            GuideTopic(
                id: "run", symbol: "figure.run", lift: "outdoor-run", title: "Track your cardio",
                text: "Time and heart rate for a class, distance and pace for a run or a walk.",
                place: "Train › Cardio", picture: .run),
        ]
    }
}
