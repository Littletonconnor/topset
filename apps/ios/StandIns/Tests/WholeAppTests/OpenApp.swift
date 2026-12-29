import Contracts
import Foundation
import Health
import Store
import SwiftData
import SwiftUI
import Synchronization
import Training

@testable import AppFeature

/// The whole app, open on one screen with a demo lifter on the phone, as `-TopsetSeed` and
/// `-TopsetScreen` open it.
@MainActor
final class OpenApp {
    let reading: ScreenReading
    let container: ModelContainer
    let sync: SyncService
    private let issues = Mutex<[String]>([])

    /// - Parameter lifter: a database already holding one, for a seed too large to load for each screen.
    init(_ seed: String, on screen: String? = nil, lifter: ModelContainer? = nil) throws {
        // What one lifter chose must not reach the next one.
        WeightUnitSetting.shared.unit = .pounds
        for key in UserDefaults.standard.dictionaryRepresentation().keys {
            UserDefaults.standard.removeObject(forKey: key)
        }
        UserDefaults.standard.set(screen, forKey: ScreenTour.key)
        container = try lifter ?? TopsetStore.makeContainer(inMemory: true)
        DemoSeed.apply(seed, to: container.mainContext)
        ScreenTour.prepare(container.mainContext)
        sync = SyncService(container: container)
        let root = RootView(
            version: "1", sync: sync, health: HealthService(container: container),
            runs: RunKeeper(container: container), membership: MembershipService(sync: sync), signIn: OnDeviceSignIn())
        reading = ScreenReading(
            root.environment(sync).environment(NotificationRouter()).modelContainer(container))
        Diagnostics.install(
            Diagnostics.Sink(
                issue: { [weak self] issue in
                    guard !issue.isWarning else { return }
                    self?.issues.withLock { $0.append("\(issue.area): \(issue.kind) \(issue.detail ?? "")") }
                }, note: { _ in }))
    }

    func close() async {
        await reading.close()
        Diagnostics.install(nil)
        UserDefaults.standard.removeObject(forKey: ScreenTour.key)
        WeightUnitSetting.shared.unit = .pounds
    }

    /// The last button that says `words` and can be tapped. A card read off the main thread can arrive after the
    /// screen looks settled, on a busy computer above all, so this waits up to two seconds for it.
    func button(saying words: String) async -> ScreenReading.Tappable? {
        for _ in 0..<100 {
            await reading.settle(limit: 20)
            if let button = reading.buttons.last(where: { $0.words.contains(words) && $0.isEnabled }) { return button }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return nil
    }

    /// Checks off each set of the workout on screen, until none is left.
    func logEverySet() async {
        for _ in 0..<60 {
            await reading.settle(limit: 20)
            guard let check = reading.buttons.first(where: { $0.words.hasPrefix("Log set") && $0.isEnabled })
            else { return }
            check.tap()
        }
    }

    /// Everything wrong with the screen as it stands, one line each. Empty is a good screen.
    func problems() async -> [String] {
        var found: [String] = []
        if !(await reading.settle(limit: 20)) {
            found.append("never stops redrawing: \(reading.changed.prefix(4) + reading.acted.prefix(4)) keep changing")
        }
        for (view, reads) in reading.readsWhileDrawing.sorted(by: { $0.key < $1.key }) {
            found.append("\(view) reads the database \(reads) times each time it draws: read it in a task or a @Query")
        }
        for (view, ids) in reading.twins.sorted(by: { $0.key < $1.key }) {
            found.append("\(view) has two rows with one id, \(ids), so one of them is never shown")
        }
        for text in reading.words {
            found += WordCheck.problems(in: text, unit: .current).map { "\"\(text)\" \($0)" }
        }
        for button in reading.buttons where button.words.trimmingCharacters(in: .whitespaces).isEmpty {
            found.append("a button in \(button.view) says nothing to VoiceOver: give it an accessibilityLabel")
        }
        found += issues.withLock { issues in
            defer { issues = [] }
            return issues.map { "reported a failure, \($0)" }
        }
        return found
    }
}
