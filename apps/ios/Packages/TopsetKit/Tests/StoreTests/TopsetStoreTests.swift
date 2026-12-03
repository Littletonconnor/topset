import Store
import Testing

@Suite("TopsetStore")
struct TopsetStoreTests {
    @Test("an in-memory database opens")
    func opensInMemory() throws {
        _ = try TopsetStore.makeContainer(inMemory: true)
    }
}
