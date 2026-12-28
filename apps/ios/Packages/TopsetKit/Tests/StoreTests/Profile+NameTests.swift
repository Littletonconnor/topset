import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("The name friends see")
struct ProfileNameTests {
    let container: ModelContainer
    let profile: Profile

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        profile = Profile(context: container.mainContext)
    }

    @Test("signing up without a name leaves none, and the server's stand-in for it is none too")
    func unnamed() {
        let athlete = profile.create(name: "", account: .none)
        #expect(athlete.isUnnamed)
        athlete.displayName = "Lifter"
        #expect(athlete.isUnnamed)
        athlete.displayName = "Sam"
        #expect(!athlete.isUnnamed)
    }

    @Test("a name is trimmed, saved and sent; a blank one changes nothing")
    func setName() throws {
        let athlete = profile.create(name: "", account: .none)
        let context = container.mainContext
        for entry in try context.fetch(FetchDescriptor<OutboxEntry>()) { context.delete(entry) }
        profile.setName("  ", for: athlete)
        #expect(athlete.isUnnamed)
        #expect(try context.fetch(FetchDescriptor<OutboxEntry>()).isEmpty)
        profile.setName(" Sam ", for: athlete)
        #expect(athlete.displayName == "Sam")
        #expect(try context.fetch(FetchDescriptor<OutboxEntry>()).map(\.kind) == [.putProfile])
    }
}
