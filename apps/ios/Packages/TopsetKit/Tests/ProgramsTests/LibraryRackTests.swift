import CoreGraphics
import Testing

@testable import Programs

@Suite("The rack beside each program")
struct LibraryRackTests {
    private func filled(_ week: Int, _ done: [Int], planned: Int = 4) -> CGRect? {
        LibraryRack.filled(week, done: done, planned: planned)
    }

    @Test("a week stands as tall as the share of its workouts done, and an extra one adds nothing")
    func heights() throws {
        let done = [4, 2, 0, 5]
        #expect(try #require(filled(0, done)).height == LibraryRack.size.height)
        #expect(try #require(filled(1, done)).height == LibraryRack.size.height / 2)
        #expect(filled(2, done) == nil)
        #expect(try #require(filled(3, done)).height == LibraryRack.size.height)
    }

    @Test("every week fits side by side, from one to a year of them", arguments: [1, 8, 16, 52])
    func inside(weeks: Int) throws {
        let done = Array(repeating: 4, count: weeks)
        let plates = try done.indices.map { try #require(filled($0, done)) }
        #expect(plates.allSatisfy { $0.minX >= 0 && $0.maxX <= LibraryRack.size.width && $0.width > 0 })
        #expect(zip(plates, plates.dropFirst()).allSatisfy { $0.maxX < $1.minX })
    }

    @Test("a program with no days a week draws only its bar")
    func noDays() {
        #expect(filled(0, [1], planned: 0) == nil)
    }
}
