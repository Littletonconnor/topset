import Testing

@testable import AppFeature

@Suite("The heaviest paths of a freeze")
struct HeavyPathTests {
    @Test("the first goes as deep as most looks agree, and the next is where the rest were")
    func heaviest() {
        let looks: [[UInt]] = [
            [1, 2, 3, 10], [1, 2, 3, 11], [1, 2, 3, 12], [1, 2, 3, 13], [1, 2, 3, 14], [1, 2, 3, 15],
        ]
        let others: [[UInt]] = [[1, 2, 4, 20], [1, 2, 4, 20], [1, 2, 4, 20], [1, 5]]
        #expect(
            HeavyPath.among(looks + others, least: 0.2) == [
                .init(calls: [1, 2, 3], share: 0.6), .init(calls: [1, 2, 4, 20], share: 0.3),
            ])
    }

    @Test("one look is told whole, and looks that found nothing tell nothing")
    func few() {
        #expect(HeavyPath.among([[1, 2, 3]]) == [.init(calls: [1, 2, 3], share: 1)])
        #expect(HeavyPath.among([[], []]).isEmpty)
        #expect(HeavyPath.among([]).isEmpty)
    }

    @Test("what is left once the heaviest are told is not told again as a part of them")
    func parts() {
        let looks = Array(repeating: [1, 2, 3], count: 7) + [[1, 2, 7], [1, 2, 8], [1, 2, 9]] as [[UInt]]
        #expect(HeavyPath.among(looks, least: 0.2) == [.init(calls: [1, 2, 3], share: 0.7)])
    }

    @Test("a launch spent in many places still names each that took a twentieth of it")
    func spread() {
        let looks = (0..<20).map { [1, 2, 10 + UInt($0 / 2)] } as [[UInt]]
        let paths = HeavyPath.among(looks)
        #expect(paths.count == 10)
        #expect(paths.allSatisfy { $0.calls.count == 3 && $0.share == 0.1 })
    }
}
