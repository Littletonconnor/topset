import Activities
import Foundation
import Testing

@testable import Home

struct WidgetSnapshotBuilderTodayTests {
    @Test func namesTheNextWorkoutsDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        var session = WidgetSnapshot.Session(
            name: "Upper", localDate: "2026-12-09", detail: "", week: nil, exercises: [])
        #expect(WidgetSnapshotBuilder.nextText(session, today: "2026-12-09", calendar: calendar) == "Upper today")
        session.localDate = "2026-12-11"
        #expect(WidgetSnapshotBuilder.nextText(session, today: "2026-12-09", calendar: calendar) == "Upper on Friday")
    }

    @Test func printsASetAsWeightTimesReps() {
        #expect(WidgetSnapshotBuilder.figure(loadLb: 315, reps: 5) == "315 × 5")
        #expect(WidgetSnapshotBuilder.figure(loadLb: 187.5, reps: nil) == "187.5 × –")
        #expect(WidgetSnapshotBuilder.figure(loadLb: nil, reps: 12) == "12 reps")
        #expect(WidgetSnapshotBuilder.figure(loadLb: nil, reps: 1) == "1 rep")
        #expect(WidgetSnapshotBuilder.figure(loadLb: 0, reps: 8) == "8 reps")
    }
}
