import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Showing the profile photo to friends")
struct FriendsBookPhotoTests {
    let container: ModelContainer
    let book: FriendsBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = FriendsBook(context: container.mainContext)
    }

    private var queued: [OutboxEntry.Kind] {
        ((try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []).map(\.kind)
    }

    @Test("a first photo is shown to friends, and removing it takes it back")
    func firstPhoto() {
        #expect(FriendsBook.showsPhoto(book.state(), hasPhoto: false))
        book.photoChanged(hadPhoto: false, hasPhoto: true)
        #expect(queued == [.putPhoto])
        #expect(FriendsBook.showsPhoto(book.state(), hasPhoto: true))
        book.photoChanged(hadPhoto: true, hasPhoto: false)
        #expect(queued == [.deletePhoto])
    }

    @Test("a photo picked before friends could see it stays on the phone until it is shown")
    func olderPhoto() {
        #expect(!FriendsBook.showsPhoto(book.state(), hasPhoto: true))
        book.photoChanged(hadPhoto: true, hasPhoto: true)
        #expect(queued.isEmpty)
        book.setShowsPhoto(true, hasPhoto: true)
        #expect(queued == [.putPhoto])
    }

    @Test("turned off, a new photo is never sent")
    func turnedOff() {
        book.setShowsPhoto(false, hasPhoto: false)
        #expect(queued == [.deletePhoto])
        book.photoChanged(hadPhoto: false, hasPhoto: true)
        #expect(queued == [.deletePhoto])
        #expect(!FriendsBook.showsPhoto(book.state(), hasPhoto: true))
    }

    @Test("a new phone gets the photo back, and one taken back elsewhere stops showing here")
    func ownPhoto() {
        #expect(SyncEngine.ownPhoto(server: "a", phone: nil, choice: .undecided) == .newer)
        #expect(SyncEngine.ownPhoto(server: "b", phone: "a", choice: .shown) == .newer)
        #expect(SyncEngine.ownPhoto(server: "a", phone: "a", choice: .shown) == .upToDate)
        #expect(SyncEngine.ownPhoto(server: nil, phone: "a", choice: .shown) == .takenBack)
        #expect(SyncEngine.ownPhoto(server: nil, phone: "a", choice: .undecided) == .upToDate)
        #expect(SyncEngine.ownPhoto(server: nil, phone: nil, choice: .shown) == .upToDate)
    }
}
