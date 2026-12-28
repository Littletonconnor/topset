import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("The first trophy")
struct FirstTrophyTests {
    @Test("the cup is centred on its block, with the plate straight behind it", arguments: [PodiumSize.page, .card])
    func centred(size: PodiumSize) {
        let shape = FirstTrophyShape(width: 402, people: 4, size: size)
        #expect(shape.cup.midX == 201)
        #expect(shape.front.midX == 201)
        #expect(shape.cup.maxY <= shape.front.minY)
        let picture = CGSize(width: 402, height: 500)
        let sun = Landscape.Stage.firstTrophy(size, foot: 60, under: 24).plate(in: picture)
        #expect(abs(sun.midX - 201) < 0.01)
        #expect(abs(sun.midY - (500 - 24 - shape.height + shape.cup.midY)) < 0.01)
    }

    @Test("a block with nobody on it is lower, and the plate is still straight behind the cup")
    func bare() {
        let shape = FirstTrophyShape(width: 402, people: 0, size: .page)
        #expect(shape.height < FirstTrophyShape(width: 402, people: 1, size: .page).height)
        #expect(shape.front.width > shape.cup.width)
        let sun = Landscape.Stage.firstTrophy(.page, foot: 60, under: 24, hasFaces: false)
            .plate(in: CGSize(width: 402, height: 500))
        #expect(abs(sun.midY - (500 - 24 - shape.height + shape.cup.midY)) < 0.01)
    }

    @Test("the plate stays under the trophy's top, so words over it never touch it", arguments: [true, false])
    func plateUnderWords(hasFaces: Bool) {
        for size in [PodiumSize.page, .card] {
            let shape = FirstTrophyShape(width: 402, people: hasFaces ? 4 : 0, size: size)
            let sun = Landscape.Stage.firstTrophy(size, foot: 60, under: 24, hasFaces: hasFaces)
                .plate(in: CGSize(width: 402, height: 520))
            #expect(sun.minY >= 520 - 24 - shape.height - 0.01)
        }
    }

    @Test("everyone's face fits along the block", arguments: [2, 5, 10, 30], [CGFloat(288), 402])
    func faces(people: Int, width: CGFloat) {
        let shape = FirstTrophyShape(width: width, people: people, size: .page)
        #expect(shape.across(0) - shape.size.face / 2 >= shape.front.minX)
        #expect(shape.across(shape.faces - 1) + shape.size.face / 2 <= shape.front.maxX)
    }
}
