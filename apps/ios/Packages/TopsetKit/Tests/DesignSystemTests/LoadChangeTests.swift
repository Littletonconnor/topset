import Testing

@testable import DesignSystem

@Suite("One weight taking the place of another")
struct LoadChangeTests {
    @Test("plates both weights share stay put")
    func kept() {
        let change = LoadChange(from: [45, 25], to: [45, 35, 5], progress: 0)
        #expect(change.kept == 1 && change.leaving == 1 && change.coming == 2)
        #expect(change.settled == 1)
    }

    @Test("the old plates are gone before a new one drops")
    func order() {
        for step in stride(from: 0, through: 1, by: 0.01) {
            let change = LoadChange(kept: 1, leaving: 2, coming: 2, progress: step)
            #expect(change.gone == 1 || change.falling == nil)
        }
    }

    @Test("new plates land one after another and all are on at the end, also past it")
    func lands() {
        let steps = stride(from: 0, through: 1.02, by: 0.01).map {
            LoadChange(kept: 1, leaving: 0, coming: 3, progress: $0).settled
        }
        #expect(steps == steps.sorted())
        #expect(steps.first == 1 && steps.last == 4)
        #expect(LoadChange(kept: 1, leaving: 0, coming: 3, progress: 1.01).falling == nil)
    }

    @Test("a plate falls all the way and speeds up as it does")
    func falls() {
        #expect(LoadChange.height(falling: 0) == 1 && LoadChange.height(falling: 1) == 0)
        #expect(LoadChange.height(falling: 0.5) > 0.5)
    }

    @Test("it gives only once the spring runs past the end")
    func gives() {
        #expect(LoadChange(kept: 0, leaving: 0, coming: 1, progress: 0.9).give == 0)
        #expect(LoadChange(kept: 0, leaving: 0, coming: 1, progress: 1.01).give > 0)
    }
}
