import Contracts
import Foundation
import SwiftData

/// The links a lifter sends: what Messages shows for each, and links to workouts and PRs. The phone makes a link's
/// code, so the link can be sent at once, and what it shows follows through the outbox.
@MainActor
public struct LinkBook {
    enum Failure: Error { case notDrawn, notLinkable }

    let context: ModelContext

    public init(context: ModelContext) { self.context = context }

    /// "https://mcp.gettopset.app/p/7K3M9Q2X5V": `page` is "p" for a program and "w" for a workout.
    static func url(_ page: String, code: String) -> URL {
        let api = Backend.production?.api ?? URL(filePath: "/")
        return api.appending(path: page).appending(path: code)
    }

    /// A new link to a workout or a PR. It opens once `keep(_:for:showing:weights:)` has gone up.
    public func newWorkoutLink() -> URL { Self.url("w", code: ULID.linkCode()) }

    /// Keeps the picture drawn for a program's link and queues it.
    public func keep(_ jpeg: Data?, for link: URL) {
        guard let jpeg = drawn(jpeg) else { return }
        store(LinkUpload(code: link.lastPathComponent, body: jpeg), as: .putLinkPicture)
    }

    /// Keeps the picture drawn for the lifter's friend link and queues it.
    /// - Parameter name: the first name on it.
    public func keep(_ jpeg: Data?, forFriendLink link: FriendLinkRecord, name: String) {
        guard let jpeg = drawn(jpeg) else { return }
        store(LinkUpload(code: link.code, body: jpeg, name: name), as: .putLinkPicture)
    }

    /// Whether the friend link still needs a picture with this name on it.
    public func needsPicture(_ link: FriendLinkRecord, name: String) -> Bool {
        !name.isEmpty && upload(link.code)?.name != name
    }

    /// Keeps what a workout or PR link shows, its words and its picture, and queues it.
    /// - Parameter weights: whether the lifter shows them; without them the words name no load.
    public func keep(_ jpeg: Data?, for link: URL, showing moment: ShareMoment, weights: Bool) {
        guard let jpeg = drawn(jpeg) else { return }
        guard let spec = moment.linkSpec(weights: weights, jpeg: jpeg) else {
            Diagnostics.report(Failure.notLinkable, area: "links.workout")
            return
        }
        guard let body = Diagnostics.attempt({ try JSONEncoder().encode(spec) }) else { return }
        store(LinkUpload(code: link.lastPathComponent, body: body), as: .putWorkoutLink)
        Diagnostics.note("workout link made", area: "links", ["lifts": .int(spec.lines.count)])
    }

    private func drawn(_ jpeg: Data?) -> Data? {
        if jpeg == nil { Diagnostics.report(Failure.notDrawn, area: "links.picture") }
        return jpeg
    }

    private func upload(_ code: String) -> LinkUpload? {
        var descriptor = FetchDescriptor<LinkUpload>(predicate: #Predicate { $0.code == code })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    private func store(_ new: LinkUpload, as kind: OutboxEntry.Kind) {
        if let kept = upload(new.code) {
            kept.body = new.body
            kept.name = new.name
        } else {
            context.insert(new)
        }
        Outbox.enqueue(kind, recordID: new.code, in: context, at: .now)
        Diagnostics.attempt { try context.save() }
    }
}

extension ShareMoment {
    /// The workout a link to this opens; nil when it can't be sent as one.
    public var workoutID: String? {
        switch self {
        case .workout(let workout): workout.workoutID
        case .best(let best): best.workoutID
        }
    }

    /// The words on a link's page, as the lifter chose to show them.
    func linkSpec(weights: Bool, jpeg: Data) -> WorkoutLinkSpecRecord? {
        guard let id = workoutID.flatMap(SessionID.init(rawValue:)) else { return nil }
        switch self {
        case .workout(let workout):
            let lines = workout.lines.prefix(60).map { line in
                WorkoutLinkSpecRecord.Line(
                    name: String(line.name.prefix(100)), figure: weights ? line.figure : line.figureWithoutWeights,
                    best: line.isBest)
            }
            return WorkoutLinkSpecRecord(
                sessionID: id, kind: .workout, name: String(workout.name.prefix(100)),
                detail: workout.tally.isEmpty ? nil : workout.tally, lines: lines, jpeg: jpeg)
        case .best(let best):
            return WorkoutLinkSpecRecord(
                sessionID: id, kind: .best, name: String(best.name.prefix(100)), detail: best.line(weights: weights),
                lines: [], jpeg: jpeg)
        }
    }
}

extension SharedBest {
    /// "255 lb × 6", or "12 reps" for a lift with no load; nil when it has one the lifter keeps private.
    public func line(weights: Bool) -> String? {
        weights || figure == figureWithoutWeights ? "\(figure.number) \(figure.measure)" : nil
    }
}

extension Program {
    /// What a link to it says under its name: "4 days a week", "8 weeks".
    public var linkLines: [String] {
        guard let plan = current?.plan else { return [] }
        let days = plan.days.count
        return [
            days == 1 ? String(localized: "1 day a week") : String(localized: "\(days) days a week"),
            plan.weeks == 1 ? String(localized: "1 week") : String(localized: "\(plan.weeks) weeks"),
        ]
    }

    /// Its days by name, in order, a plate each on the link's bar.
    public var linkDays: [String] { current?.plan.days.map(\.name) ?? [] }
}
