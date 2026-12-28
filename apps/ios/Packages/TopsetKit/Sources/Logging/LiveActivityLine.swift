import ActivityKit
import Foundation
import Store
import UIKit

/// Starts, updates and ends one kind of Live Activity. ActivityKit answers
/// from another process and holds the thread that asked until it does, so
/// every call to it is made here: off the main thread, one at a time, in the
/// order the app asked.
final class LiveActivityLine<Attributes: ActivityAttributes & Sendable> where Attributes.ContentState: Sendable {
    typealias Content = ActivityContent<Attributes.ContentState>
    typealias Match = @Sendable (Attributes) -> Bool

    /// What a failed start is reported under.
    private let area: String
    private let line = JobLine()
    /// What one was already started for: a lifter who swiped it away doesn't get it back with every set.
    private var startedFor: Attributes?
    /// Counts what was asked to be shown, so one waiting behind a newer one is skipped.
    private var asked = 0

    init(area: String) {
        self.area = area
    }

    /// Brings the activity `isSame` finds up to date, or starts it. iOS starts one only while the app is on screen.
    func show(_ attributes: Attributes, _ content: Content, isSame: @escaping Match) {
        asked += 1
        let mine = asked
        line.add { [self] in
            guard mine == asked else { return }
            let mayStart = UIApplication.shared.applicationState != .background && startedFor.map(isSame) != true
            do {
                let started = try await Self.show(attributes, content, isSame: isSame, mayStart: mayStart)
                if started { startedFor = attributes }
            } catch {
                Diagnostics.report(error, area: area)
            }
        }
    }

    /// Takes down every activity `shouldEnd` picks.
    func end(where shouldEnd: @escaping Match) {
        line.add { [self] in
            if startedFor.map(shouldEnd) == true { startedFor = nil }
            await Self.end(where: shouldEnd)
        }
    }

    // ActivityKit's activities are not Sendable, so they are looked up and
    // changed in one place off the main actor, never handed across.

    /// Returns whether it started one.
    @concurrent nonisolated private static func show(
        _ attributes: Attributes, _ content: Content, isSame: Match, mayStart: Bool
    ) async throws -> Bool {
        let same = Activity<Attributes>.activities.filter { isSame($0.attributes) }
        for activity in same { await activity.update(content) }
        guard same.isEmpty, mayStart, ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
        _ = try Activity<Attributes>.request(attributes: attributes, content: content)
        return true
    }

    @concurrent nonisolated private static func end(where shouldEnd: Match) async {
        for activity in Activity<Attributes>.activities where shouldEnd(activity.attributes) {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}

/// Runs what it is given one at a time, in order, without the caller waiting.
final class JobLine {
    private var last: Task<Void, Never>?

    func add(_ job: @escaping () async -> Void) {
        let before = last
        last = Task {
            await before?.value
            await job()
        }
    }

    /// Everything added so far is done.
    func finished() async { await last?.value }
}
