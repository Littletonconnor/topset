import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("Reminder words")
struct ReminderTextTests {
    @Test("a reminder names the program's day, or just the workout with no program")
    func title() {
        #expect(ReminderText.title(.init(at: .now, day: "Push A")) == "Push A today")
        #expect(ReminderText.title(.init(at: .now, day: nil)) == "Workout today")
    }

    @Test("after two weeks away it offers the easier workout, and says how short it is")
    func easier() {
        #expect(ReminderText.title(.init(at: .now, day: "Push A", easyMinutes: 35)) == "An easier Push A")
        #expect(ReminderText.title(.init(at: .now, day: nil, easyMinutes: 35)) == "An easier workout")
        #expect(ReminderText.easy(35) == "Two sets a lift, about 35 min")
    }

    @Test("the first lift has its set, or its name alone when the lifter picks the weight")
    func first() {
        func lift(_ target: LoadTarget, _ reps: WireRange) -> Prescription {
            Prescription(slotKey: "a.1", exerciseID: "leg-press", sets: 3, reps: reps, target: target)
        }
        let same = WireRange(min: 10, max: 10)
        #expect(ReminderText.first(lift(.load(lb: 150), same)) == "Leg Press first: \(loadText(150)) × 10")
        #expect(
            ReminderText.first(lift(.load(lb: 150), WireRange(min: 8, max: 10)))
                == "Leg Press first: \(loadText(150)) × 8–10")
        #expect(ReminderText.first(lift(.load(lb: 0), same)) == "Leg Press first")
    }

    @Test("times drop the minutes on the hour, except on a 24-hour clock")
    func time() {
        func text(_ minutes: Int, _ locale: String) -> String {
            // Apple writes a narrow space before PM.
            ReminderText.time(minutes, locale: Locale(identifier: locale)).replacing("\u{202F}", with: " ")
        }
        #expect(text(18 * 60, "en_US") == "6 PM")
        #expect(text(17 * 60 + 30, "en_US") == "5:30 PM")
        #expect(text(18 * 60, "en_GB") == "18:00")
    }
}
