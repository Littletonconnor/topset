import Foundation
import os

/// How to do one lift: up to four cues in the order of the rep, then a tip or
/// two in one plain line each. Written in packages/catalog/guides.json, where
/// lifts done the same way share one and each line keeps the page it came from.
public nonisolated struct LiftGuide: Sendable, Equatable {
    /// One cue: "Lower", "Pull the bar down to you", and why it works.
    public nonisolated struct Step: Sendable, Equatable, Decodable {
        public let phase: String
        public let cue: String
        public let why: String
    }

    public let cues: [Step]
    /// "Feet sliding? Set them wider."
    public let tips: [String]

    /// The guide for a catalog lift. Nil for one the lifter made.
    public static func of(_ exerciseID: String) -> LiftGuide? {
        guard let key = file.lifts[exerciseID], let words = file.guides[key] else { return nil }
        return LiftGuide(cues: words.cues, tips: words.tips.map(\.tip))
    }

    nonisolated struct File: Decodable {
        nonisolated struct Tip: Decodable {
            let tip: String
        }

        nonisolated struct Words: Decodable {
            let cues: [Step]
            let tips: [Tip]
        }

        let guides: [String: Words]
        let lifts: [String: String]
    }

    /// Reads every guide now, on a background task, so opening one never
    /// waits for the file.
    public static func warm() {
        Task.detached(priority: .utility) { _ = file.lifts.count }
    }

    /// Read once, by `warm` at launch or by the first guide asked for.
    static let file = load()

    private static func load() -> File {
        let log = Logger(subsystem: "app.topset.Topset", category: "design-system")
        guard let url = Bundle.module.url(forResource: "guides", withExtension: "json") else {
            log.fault("guides.json is missing from the DesignSystem bundle")
            return File(guides: [:], lifts: [:])
        }
        do {
            return try JSONDecoder().decode(File.self, from: Data(contentsOf: url))
        } catch {
            log.fault("guides.json did not decode: \(error.localizedDescription, privacy: .public)")
            return File(guides: [:], lifts: [:])
        }
    }
}
