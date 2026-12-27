import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("The podium's shape")
struct PodiumShapeTests {
    private func shape(_ width: CGFloat, count: Int, size: PodiumSize = .page) -> PodiumShape {
        PodiumShape(width: width, height: PodiumShape.height(size), count: count, size: size)
    }

    @Test("every cup and block stays inside its picture", arguments: [CGFloat(320), 402, 440], [1, 2, 3])
    func fits(width: CGFloat, count: Int) {
        for size in [PodiumSize.page, .card] {
            let shape = shape(width, count: count, size: size)
            for index in 0..<count {
                let front = shape.front(index, place: index + 1)
                #expect(front.minX >= 16 && front.maxX <= width - 16)
                #expect(front.maxY == shape.height)
                #expect(shape.cup(index, place: index + 1).minY >= 0)
            }
        }
    }

    @Test("first stands tallest, two level stand as high as each other, and fourth is as low as third")
    func places() {
        let shape = shape(402, count: 3)
        let tops = [1, 2, 3].map { shape.front(0, place: $0).minY }
        #expect(tops == tops.sorted() && Set(tops).count == 3)
        #expect(shape.front(0, place: 2).minY == shape.front(2, place: 2).minY)
        #expect(shape.front(0, place: 4).minY == shape.front(0, place: 3).minY)
    }
}
