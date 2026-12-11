import Store
import SwiftData
import Testing

@Suite("TopsetStore")
struct TopsetStoreTests {
    @Test("an in-memory database opens with every model")
    func opensInMemory() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        #expect(container.schema.entities.count == TopsetSchemaV1.models.count)
    }
}
