import Foundation
import Testing

@testable import Training

@Suite("Exercise name index")
struct ExerciseNameIndexTests {
    struct CatalogFile: Decodable {
        struct Row: Decodable {
            let id: String
            let name: String
            let aliases: [String]
            let equipment: [String]
        }

        let exercises: [Row]
    }

    /// The seed catalog in packages/catalog, which the TypeScript test ranks too.
    static func catalog() throws -> CatalogFile {
        var url = URL(filePath: #filePath).resolvingSymlinksInPath()
        for _ in 0..<7 { url = url.deletingLastPathComponent() }
        let file = url.appending(path: "packages/catalog/exercises.json")
        return try JSONDecoder().decode(CatalogFile.self, from: Data(contentsOf: file))
    }

    static let rows = (try? catalog().exercises) ?? []
    static let index = ExerciseNameIndex(
        rows.map { ExerciseNameIndex.Entry(name: $0.name, aliases: $0.aliases, equipment: $0.equipment) })
    static let cases = (try? ExerciseNamesDocument.loaded.get().matches) ?? []

    @Test("the catalog and the shared cases load")
    func loads() throws {
        #expect(try Self.catalog().exercises.count > 600)
        #expect(Self.cases.count > 50)
    }

    @Test("other apps' names find the fixture's exercise", arguments: cases)
    func matchesFixture(_ testCase: ExerciseNamesDocument.Match) {
        let ranked = Self.index.rank(testCase.name)
        #expect(ranked.first.map { Self.rows[$0.index].id } == testCase.expected.id)
        #expect(ExerciseNameIndex.isClear(ranked) == testCase.expected.sure)
    }

    @Test("a name of only equipment names no exercise")
    func onlyGear() {
        #expect(Self.index.rank("Barbell").isEmpty)
    }

    @Test("equal scores keep the list's order and are a toss-up")
    func ties() {
        let twins = ExerciseNameIndex([
            .init(name: "Lying Leg Curl", aliases: [], equipment: ["machine"]),
            .init(name: "Seated Leg Curl", aliases: [], equipment: ["machine"]),
        ])
        let ranked = twins.rank("Leg Curl")
        #expect(ranked.map(\.index) == [0, 1])
        #expect(!ExerciseNameIndex.isClear(ranked))
    }
}
