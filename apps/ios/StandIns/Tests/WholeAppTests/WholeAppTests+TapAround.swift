import Foundation
import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// Taps whatever is on the screen, and types odd text into whatever takes it, the way no planned test
    /// would. Every screen it reaches has to read well, and no tap may fail or crash.
    ///
    /// A failure names the lifter and the taps that led there. After a crash, run it again with
    /// `TAP_TRAIL=1`, which prints each tap before it is made; the taps are the same every run.
    @MainActor
    @Suite("Tap around", .serialized)
    struct TapAround {
        private struct Dice {
            var state: UInt64
            mutating func roll(_ count: Int) -> Int {
                state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return Int((state >> 33) % UInt64(count))
            }
        }

        private static let typed = ["", "0", "-5", "1e99", "999999999999", "12,5", "  ", "Belt 💪🏽 squat", "\u{0}é"]

        @Test(
            "keeps working whatever is tapped",
            arguments: ["week3", "mid-workout", "no-program", "first-day", "every-kind", "kilograms"])
        func tap(_ seed: String) async throws {
            let app = try OpenApp(seed)
            var dice = Dice(state: UInt64(seed.utf8.reduce(7) { $0 * 31 + UInt64($1) }))
            var trail: [String] = []
            var known: Set<String> = []
            for _ in 0..<Self.taps {
                for problem in Set(await app.problems()) where known.insert(problem).inserted {
                    Issue.record("\(seed): \(problem)\n  after \(trail.suffix(8).joined(separator: " → "))")
                }
                let fields = app.reading.fields.filter(\.isEnabled)
                let buttons = app.reading.buttons.filter(\.isEnabled)
                if !fields.isEmpty, dice.roll(4) == 0 {
                    let field = fields[dice.roll(fields.count)]
                    let text = Self.typed[dice.roll(Self.typed.count)]
                    step("type \(text.debugDescription) into \(field.words)", &trail)
                    field.type(text)
                } else if !buttons.isEmpty {
                    let button = buttons[dice.roll(buttons.count)]
                    step(button.words, &trail)
                    button.tap()
                } else {
                    Issue.record("\(seed): no way on\n  after \(trail.suffix(8).joined(separator: " → "))")
                    break
                }
            }
            await app.close()
        }

        private static let taps = 60

        private func step(_ name: String, _ trail: inout [String]) {
            trail.append(String(name.prefix(60)))
            guard ProcessInfo.processInfo.environment["TAP_TRAIL"] != nil else { return }
            FileHandle.standardError.write(Data("tap: \(trail.last ?? "")\n".utf8))
        }
    }
}
