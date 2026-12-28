import Contracts
import Foundation
import Testing

@testable import Store

@Suite("Kept files")
struct KeptFileListTests {
    let list: KeptFileList

    init() throws {
        list = KeptFileList(try #require(UserDefaults(suiteName: "kept-files-\(UUID().uuidString)")))
    }

    @Test("a photo goes up once")
    func sendsOnce() {
        #expect(list.work(here: ["photo/a": nil]) == .init(delete: [], send: ["photo/a"], fetch: []))
        list.agree("photo/a", version: "1")
        #expect(list.work(here: ["photo/a": nil]) == .init(delete: [], send: [], fetch: []))
    }

    @Test("a phone without its files, as from a backup, fetches them and deletes nothing")
    func missing() {
        list.agree("photo/a", version: "1")
        #expect(list.work(here: [:]) == .init(delete: [], send: [], fetch: ["photo/a"]))
    }

    @Test("only the lifter's own delete takes a file from the account")
    func deletes() {
        list.agree("photo/a", version: "1")
        list.delete("photo/a")
        let work = list.work(here: [:])
        #expect(work == .init(delete: ["photo/a"], send: [], fetch: []))
        #expect(work.unsent == 1)
        list.recordDeleted("photo/a")
        #expect(list.work(here: [:]) == .init(delete: [], send: [], fetch: []))
    }

    @Test("a file deleted on another phone goes here too, and one never seen here says nothing")
    func deletedElsewhere() {
        list.agree("photo/a", version: "1")
        #expect(list.take([.init(key: "photo/a", version: nil), .init(key: "photo/b", version: nil)]) == ["photo/a"])
        #expect(list.work(here: [:]).fetch.isEmpty)
    }

    @Test("a profile photo changed here goes up, one changed elsewhere comes down")
    func changes() {
        #expect(list.work(here: ["avatar": "1"]).send == ["avatar"])
        list.agree("avatar", version: "1")
        #expect(list.work(here: ["avatar": "2"]) == .init(delete: [], send: ["avatar"], fetch: []))
        _ = list.take([.init(key: "avatar", version: "3")])
        #expect(list.work(here: ["avatar": "1"]) == .init(delete: [], send: [], fetch: ["avatar"]))
        // Changed on both: this phone's goes up.
        #expect(list.work(here: ["avatar": "2"]) == .init(delete: [], send: ["avatar"], fetch: []))
    }

    @Test("a phone that never sent its profile photo takes the account's")
    func firstMeeting() {
        _ = list.take([.init(key: "avatar", version: "3")])
        #expect(list.work(here: ["avatar": "1"]) == .init(delete: [], send: [], fetch: ["avatar"]))
    }
}
