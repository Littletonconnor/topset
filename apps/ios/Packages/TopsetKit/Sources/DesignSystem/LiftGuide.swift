import Foundation
import os

/// How to do one lift, in cues traced to named coaches: up to four in the
/// order of the rep, then what to change when it goes wrong. Written in
/// packages/catalog/guides.json, where lifts done the same way share one.
public nonisolated struct LiftGuide: Sendable, Equatable {
    /// One cue: "Lower", "Pull the bar down to you", and why it works.
    public nonisolated struct Step: Sendable, Equatable, Decodable {
        public let phase: String
        public let cue: String
        public let why: String
        let source: String
    }

    /// One thing that goes wrong and what fixes it.
    public nonisolated struct Fix: Sendable, Equatable, Decodable {
        public let problem: String
        public let fix: String
        let source: String
    }

    /// The coach's own article or video.
    public nonisolated struct Source: Sendable, Equatable, Decodable {
        public let coach: String
        public let title: String
        public let url: URL
    }

    public let cues: [Step]
    public let fixes: [Fix]
    private let library: [String: Source]

    /// The coach a cue or fix comes from.
    public func coach(of step: Step) -> String { library[step.source]?.coach ?? "" }
    public func coach(of fix: Fix) -> String { library[fix.source]?.coach ?? "" }

    /// Every source once, in the order the cues use them.
    public var sources: [Source] {
        var seen: Set<String> = []
        return (cues.map(\.source) + fixes.map(\.source))
            .filter { seen.insert($0).inserted }
            .compactMap { library[$0] }
    }

    /// The guide for a catalog lift. Nil for one the lifter made.
    public static func of(_ exerciseID: String) -> LiftGuide? {
        guard let key = file.lifts[exerciseID], let words = file.guides[key] else { return nil }
        return LiftGuide(cues: words.cues, fixes: words.fixes, library: file.sources)
    }

    nonisolated struct File: Decodable {
        nonisolated struct Words: Decodable {
            let cues: [Step]
            let fixes: [Fix]
        }

        let sources: [String: Source]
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
            return File(sources: [:], guides: [:], lifts: [:])
        }
        do {
            return try JSONDecoder().decode(File.self, from: Data(contentsOf: url))
        } catch {
            log.fault("guides.json did not decode: \(error.localizedDescription, privacy: .public)")
            return File(sources: [:], guides: [:], lifts: [:])
        }
    }
}
