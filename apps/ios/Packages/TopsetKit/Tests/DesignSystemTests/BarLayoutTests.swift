import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Where plates go on the bar")
struct BarLayoutTests {
    private func layout(_ slots: Int) -> BarLayout {
        BarLayout(size: CGSize(width: 370, height: 146), leading: 104, slots: slots)
    }

    @Test("every planned workout fits on the sleeve, with thicker plates for a smaller group", arguments: 1...26)
    func fits(slots: Int) {
        #expect(layout(slots).face(of: slots) <= BarLayout.room + 1)
        #expect(layout(slots).thickness >= layout(slots + 1).thickness)
    }

    @Test("plates stack from the collar out toward the lifter")
    func stacks() {
        let bar = layout(14)
        #expect(bar.point(bar.middle(of: 1)).x < bar.point(bar.middle(of: 0)).x)
        #expect(bar.point(BarLayout.sleeveEnd).x.rounded() == 104)
    }

    @Test("a group past 26 workouts is full only when every one is done")
    func bigGroups() {
        #expect(BarLayout.drawn(done: 9, planned: 14) == 9)
        #expect(BarLayout.drawn(done: 39, planned: 40) == 25)
        #expect(BarLayout.drawn(done: 40, planned: 40) == 26)
        #expect(BarLayout.drawn(done: 0, planned: 40) == 0)
    }

    @Test("there is a picture for every part of every plate")
    func pictures() {
        let parts = BarLayout.thicknesses.flatMap { size in
            ["shade", "shine", "gold"].map { "plate-\(size)-\($0)" }
        }
        for name in parts + ["bar", "collar", "cast"] {
            #expect(LoadedBar.hasPicture(name), "barbell-\(name)")
        }
    }
}
