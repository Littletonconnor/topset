import Foundation
import Sentry
import Store
import Testing
import UIKit

@testable import AppFeature

@Suite("Which hangs are reported")
struct CrashReportingHangsTests {
    @Test("the SDK's hang is sent only from a launch that never came out of it; anything else always is")
    func alwaysSent() {
        let firstOpen = FirstOpen()
        #expect(
            CrashReporting.isSent(Self.hang(at: firstOpen.launchedAt.addingTimeInterval(-60)), firstOpen: firstOpen))
        #expect(!CrashReporting.isSent(Self.hang(at: .now), firstOpen: firstOpen))
        #expect(CrashReporting.isSent(Event(level: .error), firstOpen: firstOpen))
    }

    @Test("a hang kept from a launch that went to the background unseen is not sent")
    func keptUnseen() {
        let firstOpen = FirstOpen()
        let kept = Self.hang(at: firstOpen.launchedAt.addingTimeInterval(-60))
        func isSent(_ steps: [String]) -> Bool {
            kept.breadcrumbs = Self.crumbs(steps)
            return CrashReporting.isSent(kept, firstOpen: firstOpen)
        }
        #expect(!isSent(["crash reporting started", "tabs opened", "app backgrounded"]))
        #expect(isSent(["crash reporting started", "app backgrounded", "app brought on screen"]))
        #expect(isSent(["crash reporting started", "app opened", "app backgrounded"]))
        #expect(isSent(["crash reporting started", "tabs opened"]))
        // The launch is no longer among the steps, so an earlier opening may be missing too.
        #expect(isSent(["set logged", "app backgrounded"]))
    }

    /// A hang as the SDK reports one.
    private static func hang(at date: Date) -> Event {
        let event = Event(level: .error)
        event.timestamp = date
        let exception = Exception(value: "App hanging", type: "App Hang Fully Blocked")
        exception.mechanism = Mechanism(type: "AppHang")
        event.exceptions = [exception]
        return event
    }

    /// The steps an event arrives with.
    private static func crumbs(_ steps: [String]) -> [Breadcrumb] {
        steps.map { step in
            let crumb = Breadcrumb(level: .info, category: "app")
            crumb.message = step
            return crumb
        }
    }
}
