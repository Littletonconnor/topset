import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// One fact shown on two screens says the same on both, for every demo lifter.
    @MainActor
    @Suite("Same everywhere", .serialized)
    struct SameEverywhere {
        @Test("Today, Train and the workout agree on the next one", arguments: DemoSeed.Scenario.allCases)
        func nextWorkout(_ seed: DemoSeed.Scenario) async throws {
            let today = try await words(of: "home", for: seed)
            let train = try await words(of: "programs", for: seed)
            let start = first(#/^(Start .+ now|Start workout)$/#, in: today)
            let day = first(#/^(\d+) exercises? · /#, in: today)
            // Only a day both screens offer can disagree: a rest day or a running workout has none on Today.
            if let start, let other = first(#/^(Start .+ now|Start workout)$/#, in: train) { #expect(start == other) }
            guard let day else { return }
            let other = first(#/^(\d+) exercises? · /#, in: train)
            #expect(other == nil || other == day)
            let length = first(#/^\d+ exercises? · .*(~\d+ min)$/#, in: today)
            #expect(length == first(#/^\d+ exercises? · .*(~\d+ min)$/#, in: train) || other == nil)

            // The card of a later day shows that day's week, which a workout started early isn't in.
            guard !today.contains(where: { $0.hasPrefix("Next: ") }) else { return }
            guard start != nil, let sets = first(#/^\d+ exercises? · (\d+) sets?/#, in: today) else { return }
            let workout = try await words(of: "home", for: seed) { app in
                app.reading.buttons.first { $0.words.hasPrefix("Start ") && $0.isEnabled }?.tap()
            }
            let lifts = workout.compactMap { $0.wholeMatch(of: #/0 of (\d+) sets? logged/#).flatMap { Int($0.1) } }
            #expect(Int(day) == lifts.count, "Today says \(day) exercises")
            #expect(Int(sets) == lifts.reduce(0, +), "Today says \(sets) sets")
        }

        @Test("History and a lift's own page agree on its weight", arguments: DemoSeed.Scenario.allCases)
        func lift(_ seed: DemoSeed.Scenario) async throws {
            let app = try OpenApp(seed.rawValue, on: "history")
            await app.reading.settle(limit: 20)
            let row = app.reading.buttons.first { $0.words.contains(#/\d (?:lb|kg) Weight/#) }
            guard let row, let weight = row.words.firstMatch(of: #/([\d.]+ (?:lb|kg)) Weight/#) else {
                return await app.close()
            }
            row.tap()
            await app.reading.settle(limit: 20)
            let page = app.reading.words
            #expect(page.contains { $0.contains(weight.1) }, "\(row.words) isn't on its page: \(page.suffix(60))")
            await app.close()
        }

        private func words(
            of screen: String, for seed: DemoSeed.Scenario, after act: (OpenApp) -> Void = { _ in }
        ) async throws -> [String] {
            let app = try OpenApp(seed.rawValue, on: screen)
            await app.reading.settle(limit: 20)
            act(app)
            await app.reading.settle(limit: 20)
            let words = app.reading.words
            await app.close()
            return words
        }

        private func first(_ pattern: Regex<(Substring, Substring)>, in words: [String]) -> String? {
            words.lazy.compactMap { $0.firstMatch(of: pattern).map { String($0.1) } }.first
        }
    }
}
