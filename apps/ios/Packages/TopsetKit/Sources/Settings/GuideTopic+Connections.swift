import Foundation
import Training

/// The lifter's own AI, and their data on this phone and elsewhere.
extension GuideTopic {
    static var assistant: [GuideTopic] {
        [
            GuideTopic(
                id: "connect-ai", symbol: "sparkles", lift: "barbell-row", title: "Connect your AI",
                text: "Claude, ChatGPT and others can read your training and draft programs. You approve every change.",
                place: "You › AI connections",
                picture: .rows([
                    GuideRow(lead: .client("claude"), title: "Claude", trail: .check),
                    GuideRow(lead: .client("chatgpt"), title: "ChatGPT", trail: .button("Connect")),
                    GuideRow(lead: .client("gemini"), title: "Gemini", trail: .button("Connect")),
                ])),
            GuideTopic(
                id: "review-draft", symbol: "checklist", lift: "barbell-bench-press", title: "Review a draft",
                text:
                    "See what would change and why, then accept, edit or reject it. Undo an accepted one from the Change log.",
                place: "Today",
                picture: .rows([
                    GuideRow(
                        lead: .lift("barbell-bench-press"), title: "Bench Press", detail: "3 sets to 4 sets"),
                    GuideRow(
                        lead: .client("claude"), title: "Bring your chest work up", detail: "Claude's reason",
                        trail: .button("Accept")),
                ])),
        ]
    }

    static var data: [GuideTopic] {
        [
            GuideTopic(
                id: "offline", symbol: "wifi.slash", lift: "trap-bar-deadlift", title: "Train with no signal",
                text: "Everything you log is saved on your iPhone first. It syncs when you're back online.",
                place: "You › Your data",
                picture: .rows([
                    GuideRow(lead: .symbol("iphone"), title: "Saved on your iPhone", trail: .check),
                    GuideRow(lead: .symbol("arrow.triangle.2.circlepath"), title: "Syncs when you're online"),
                ])),
            GuideTopic(
                id: "import", symbol: "square.and.arrow.down", lift: "front-rack-carry", title: "Bring your history",
                text:
                    "Share your export from MacroFactor, Strong, Hevy or Fitbod to Topset, or pick screenshots from any other app. Your weights start from what you've lifted.",
                place: "You › Your data › Import history",
                picture: .rows([
                    GuideRow(lead: .symbol("doc.text"), title: "Strong"),
                    GuideRow(lead: .symbol("doc.text"), title: "Hevy"),
                    GuideRow(lead: .symbol("doc.text"), title: "MacroFactor"),
                    GuideRow(lead: .symbol("doc.text"), title: "Fitbod"),
                ])),
            GuideTopic(
                id: "export", symbol: "square.and.arrow.up", lift: "farmer-s-carry", title: "Export everything",
                text: "Save every set as a spreadsheet or JSON.",
                place: "You › Your data › Export",
                picture: .rows([
                    GuideRow(
                        lead: .symbol("tablecells"), title: "Spreadsheet", detail: "One row per set", trail: .check),
                    GuideRow(
                        lead: .symbol("list.bullet"), title: "Everything", detail: "Sets, programs, notes and reports"),
                ])),
            GuideTopic(
                id: "gym", symbol: "dumbbell", lift: "dumbbell-shrug", title: "Set up your gym",
                text:
                    "Take out the exercises you skip, and set your bar, plates and dumbbells. Search, swaps and new programs keep to what's left.",
                place: "You › My gym",
                picture: .rows([
                    GuideRow(title: "Bar", trail: .value(GuidePicture.load(lb: 45, kg: 20))),
                    GuideRow(title: "Smallest plate", trail: .value(GuidePicture.load(lb: 2.5, kg: 1.25))),
                    GuideRow(title: "Heaviest dumbbell", trail: .value(GuidePicture.load(lb: 100, kg: 50))),
                ])),
            GuideTopic(
                id: "health", symbol: "heart", lift: "outdoor-run", title: "Connect Apple Health",
                text: "Saves your workouts to Health and reads your body weight, sleep and heart rate.",
                place: "You › Health and wearables",
                picture: .rows([
                    GuideRow(
                        lead: .symbol("figure.strengthtraining.traditional"), title: "Workouts",
                        detail: "Saved to Health"),
                    GuideRow(lead: .symbol("scalemass"), title: "Weight", detail: "Read from Health"),
                    GuideRow(lead: .symbol("bed.double"), title: "Sleep", detail: "Read from Health"),
                ])),
            GuideTopic(
                id: "wearables", symbol: "applewatch", lift: "outdoor-run", title: "Connect a wearable",
                text:
                    "Turn on Apple Health in your wearable's own app. Your cardio, heart rate and sleep then come in by themselves.",
                place: "You › Health and wearables",
                picture: .rows([
                    GuideRow(lead: .step(1), title: "Your wearable"),
                    GuideRow(lead: .step(2), title: "Apple Health"),
                    GuideRow(lead: .step(3), title: "Topset", trail: .check),
                ])),
        ]
    }
}
