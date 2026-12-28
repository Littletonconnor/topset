import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("What a link shows")
struct LinkBookTests {
    let container: ModelContainer
    let book: LinkBook
    private let picture = Data([0xFF, 0xD8, 0xFF, 0xD9])

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = LinkBook(context: container.mainContext)
    }

    private var uploads: [LinkUpload] {
        (try? container.mainContext.fetch(FetchDescriptor<LinkUpload>())) ?? []
    }

    private var queued: [OutboxEntry.Kind] {
        ((try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []).map(\.kind)
    }

    private var best: SharedBest {
        SharedBest(
            exerciseID: "back-squat", name: "Back Squat", set: SetInput(type: .working, loadLb: 255, reps: 6, rpe: 9),
            workoutID: SessionID().rawValue, unit: .pounds)
    }

    @Test("a workout link opens its own page, and what it shows waits in the outbox")
    func workout() throws {
        let lift = WorkoutShare.Lift(
            exerciseID: "back-squat", name: "Back Squat",
            sets: [SetInput(type: .working, loadLb: 245, reps: 6, rpe: 8)],
            isBest: true)
        var moment = WorkoutShare.moment(name: "Lower", startedAt: .now, seconds: 60, lifts: [lift])
        moment.workoutID = SessionID().rawValue
        let link = book.newWorkoutLink()
        #expect(link.path.hasPrefix("/w/"))
        book.keep(picture, for: link, showing: .workout(moment), weights: false)

        #expect(queued == [.putWorkoutLink])
        let sent = try JSONDecoder().decode(WorkoutLinkSpecRecord.self, from: #require(uploads.first).body)
        #expect(sent.detail == "1 set, 1 PR")
        #expect(sent.lines == [.init(name: "Back Squat", figure: "1 set", best: true)], "weights stay off the link")
        #expect(sent.jpeg == picture)
    }

    @Test("a PR says its set, or with weights hidden sends no set at all")
    func hiddenWeights() throws {
        #expect(best.line(weights: true) == "255 lb × 6")
        let hidden = try #require(ShareMoment.best(best).linkSpec(weights: false, jpeg: picture))
        let body = try #require(String(bytes: JSONEncoder().encode(hidden), encoding: .utf8))
        #expect(body.contains("\"detail\":null"), "the server asks for every key")
        #expect(hidden.lines.isEmpty)
        #expect(!body.contains("lb"))
    }

    @Test("nothing goes up for a picture that couldn't be drawn")
    func notDrawn() {
        book.keep(nil, for: book.newWorkoutLink(), showing: .best(best), weights: true)
        #expect(queued.isEmpty)
        #expect(uploads.isEmpty)
    }

    @Test("a friend link gets one picture, and another once the lifter's name changes")
    func friendLink() {
        let link = FriendLinkRecord(code: "7K3M9Q2X5V", url: "https://mcp.gettopset.app/f/7K3M9Q2X5V")
        #expect(!book.needsPicture(link, name: ""), "nobody's name to put on it")
        #expect(book.needsPicture(link, name: "Connor"))
        book.keep(picture, forFriendLink: link, name: "Connor")
        #expect(!book.needsPicture(link, name: "Connor"))
        #expect(book.needsPicture(link, name: "Con"))
        #expect(queued == [.putLinkPicture])
    }
}
