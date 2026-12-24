import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Taking the server's copy")
struct PersistentModelTakeTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    @Test("the value a row already has leaves it unchanged; a new one is written")
    func onlyWhatChanged() throws {
        let context = ModelContext(container)
        let connection = AIConnection(id: "con_1")
        connection.displayName = "Claude"
        context.insert(connection)
        try context.save()

        connection.take("Claude", at: \.displayName)
        connection.take(nil, at: \.lastUsedAt)
        #expect(!context.hasChanges)

        connection.take("ChatGPT", at: \.displayName)
        #expect(context.hasChanges)
        #expect(connection.displayName == "ChatGPT")
    }
}
