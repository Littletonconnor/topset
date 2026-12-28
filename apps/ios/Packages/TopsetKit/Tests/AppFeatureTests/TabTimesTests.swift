import Foundation
import Testing

@testable import AppFeature

@MainActor
@Suite("Tab times")
struct TabTimesTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
    /// 2026-12-28 at 10:00.
    private let morning = Date(timeIntervalSince1970: 1_798_452_000)

    @Test("the tab in front comes first, and none is old within the same minute")
    func old() {
        let times = TabTimes(morning)
        #expect(times.old(at: morning + 30, front: .history, calendar: calendar).isEmpty)
        #expect(
            times.old(at: morning + 90, front: .history, calendar: calendar) == [.history, .home, .programs, .you])
    }

    @Test("a tab brought up to date is left alone while the others catch up")
    func moved() {
        var times = TabTimes(morning)
        times.move(.home, to: morning + 90)
        #expect(times[.home] == morning + 90)
        #expect(times[.you] == morning)
        #expect(times.old(at: morning + 91, front: .home, calendar: calendar) == [.programs, .history, .you])
    }

    @Test("a new day makes every tab old, however little time has passed")
    func newDay() {
        let beforeMidnight = morning + 13 * 3600 + 59 * 60 + 50
        let times = TabTimes(beforeMidnight)
        #expect(times.old(at: beforeMidnight + 20, front: .home, calendar: calendar).count == 4)
    }

    @Test("the sky moves with the light and the day, not each time the app opens")
    func sky() {
        var times = TabTimes(morning)
        times.moveSky(to: morning + 3 * 3600, calendar: calendar)
        #expect(times.sky == morning)
        times.moveSky(to: morning + 8 * 3600, calendar: calendar)
        #expect(times.sky == morning + 8 * 3600)
        times.moveSky(to: morning + 32 * 3600, calendar: calendar)
        #expect(times.sky == morning + 32 * 3600)
    }
}
