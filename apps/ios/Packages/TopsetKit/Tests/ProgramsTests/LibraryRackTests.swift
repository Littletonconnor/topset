import CoreGraphics
import Testing

@testable import Programs

@Suite("The rack beside each program")
struct LibraryRackTests {
    @Test("a week stands as tall as the share of its workouts done, and an extra one adds nothing")
    func heights() {
        #expect(LibraryRack.shares([4, 2, 0, 5], planned: 4) == [1, 0.5, 0, 1])
        #expect(LibraryRack.plate(1, of: 4, share: 0.5).height == LibraryRack.size.height / 2)
    }

    @Test("a long program's weeks share plates, and the last may hold fewer")
    func long() {
        let shares = LibraryRack.shares(Array(repeating: 4, count: 25) + [2], planned: 4)
        #expect(shares.count == 9)
        #expect(shares.first == 1 && shares.last == 0.75)
    }

    @Test("every plate fits side by side and stays wide enough to see", arguments: [1, 8, 12, 13, 26, 52])
    func inside(weeks: Int) {
        let shares = LibraryRack.shares(Array(repeating: 4, count: weeks), planned: 4)
        let plates = shares.indices.map { LibraryRack.plate($0, of: shares.count, share: 1) }
        #expect(plates.allSatisfy { $0.minX >= 0 && $0.maxX <= LibraryRack.size.width && $0.width >= 3 })
        #expect(zip(plates, plates.dropFirst()).allSatisfy { $0.maxX < $1.minX })
    }

    @Test("a program with no days a week draws only its bar")
    func noDays() {
        #expect(LibraryRack.shares([1], planned: 0) == [0])
    }
}
