import Foundation
import Testing

@testable import Training

@Suite("Gym gear")
struct GymGearTests {
    struct Document: Decodable, Sendable {
        let full: [FullCase]
        let missing: [MissingCase]
    }

    struct FullCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let saved: [String]
        let has: [String]
        let lacks: [String]

        var testDescription: String { name }
    }

    struct MissingCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let needs: [String]
        let owned: [String]
        let expected: [String]

        var testDescription: String { name }
    }

    struct EquipmentFile: Decodable {
        struct Section: Decodable {
            let items: [GymGear.Item]
        }

        let sections: [Section]
    }

    /// The full equipment list in packages/catalog, which the TypeScript test reads too.
    static func equipment() throws -> [GymGear.Item] {
        var url = URL(filePath: #filePath).resolvingSymlinksInPath()
        for _ in 0..<7 { url = url.deletingLastPathComponent() }
        let file = url.appending(path: "packages/catalog/equipment.json")
        return try JSONDecoder().decode(EquipmentFile.self, from: Data(contentsOf: file)).sections.flatMap(\.items)
    }

    static let items = (try? equipment()) ?? []
    static let loaded = loadFixture("gym-gear", as: Document.self)
    static let document = try? loaded.get()

    @Test("the equipment list and the shared cases load")
    func loads() throws {
        #expect(try Self.equipment().count > 100)
        #expect(try Self.loaded.get().full.count > 3)
    }

    @Test("a saved list has what its answers stood for", arguments: document?.full ?? [])
    func full(_ testCase: FullCase) {
        let gear = GymGear.full(testCase.saved, items: Self.items)
        #expect(gear.isSuperset(of: testCase.has))
        #expect(gear.isDisjoint(with: testCase.lacks))
    }

    @Test("what an exercise needs that the gym lacks", arguments: document?.missing ?? [])
    func missing(_ testCase: MissingCase) {
        #expect(GymGear.missing(testCase.needs, owned: Set(testCase.owned)) == testCase.expected)
    }

    @Test("an answer changed later moves only what goes with it")
    func changing() {
        let picked: Set<String> = [
            "bodyweight", "machine", "leg_press_machine", "cable", "rope_attachment", "yoke",
        ]
        let without = GymGear.changing(picked, adding: [], removing: ["machine"], items: Self.items)
        #expect(without == ["bodyweight", "cable", "rope_attachment", "yoke"])
        let bench = GymGear.changing(without, adding: ["bench"], removing: [], items: Self.items)
        #expect(bench.isSuperset(of: ["bench", "incline_bench", "yoke"]))
        #expect(!bench.contains("leg_press_machine"))
    }
}
