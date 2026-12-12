import Testing
import Training

@testable import History

@Suite("Plate load")
struct PlateLoadTests {
    @Test("an estimate draws as the heaviest load at or under it, and the caption adds up")
    func plates() {
        let load = PlateLoad(292)
        #expect(load.loadLb == 290)
        #expect(load.perSide == [45, 45, 25, 5, 2.5])
        #expect(load.text == "45 lb bar + 45 + 45 + 25 + 5 + 2.5 a side = 290 lb")
        #expect(load.spoken == "two 45s, a 25, a 5 and a 2.5 a side on a 45 lb bar, 290 lb")
    }

    @Test("53 lb draws as 50: a 45 lb bar and 2.5 a side")
    func light() {
        let load = PlateLoad(53)
        #expect(load.loadLb == 50)
        #expect(load.perSide == [2.5])
        #expect(load.text == "45 lb bar + 2.5 a side = 50 lb")
        #expect(ProgressHero.barCaption(load, e1rm: 53) == "45 lb bar + 2.5 a side = 50 lb, the nearest load under 53")
        #expect(ProgressHero.barCaption(PlateLoad(135), e1rm: 135) == "45 lb bar + 45 a side = 135 lb")
    }

    @Test("the gym's own bar and plates")
    func gym() {
        var gym = GymInput.standard
        gym.barLb = 35
        let load = PlateLoad(53, gym: gym)
        #expect(load.loadLb == 50)
        #expect(load.perSide == [5, 2.5])
        #expect(load.text == "35 lb bar + 5 + 2.5 a side = 50 lb")
    }

    @Test("under the bar's weight there is no bar to draw")
    func bar() {
        #expect(!PlateLoad.fits(30))
        #expect(PlateLoad.fits(45))
        #expect(PlateLoad(45).text == "Just the 45 lb bar")
    }
}
