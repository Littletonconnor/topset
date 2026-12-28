import Foundation
import Testing
import Training

@testable import Store

@Suite("The lifts in a gym")
struct GymLiftsTests {
    private let smith = Set(
        Catalog.lifts.filter { GymGear.missing($0.equipment, owned: []).contains("smith_machine") }.map(\.id))

    @Test("a new gym has every lift, and turning equipment off takes its lifts")
    func everything() {
        #expect(GymLifts().list() == Catalog.lifts)
        #expect(GymLifts(nil).list(.chest) == MuscleFilter.chest.catalog)
        let gym = Gym(name: "My gym", kind: .commercial, isDefault: true)
        gym.kit.remove("smith_machine")
        #expect(smith.count > 20)
        #expect(gym.lifts.list().count == Catalog.lifts.count - smith.count)
    }

    @Test("one lift out leaves its equipment and every other lift, and adding it back is as before")
    func oneLift() {
        var lifts = GymLifts()
        lifts.remove(["back-squat"])
        #expect(!lifts.has("back-squat"))
        #expect(lifts.list(.legs).count == MuscleFilter.legs.catalog.count - 1)
        #expect(lifts.kit == Gym.commercialKit)
        lifts.add(["back-squat"])
        #expect(lifts == GymLifts())
    }

    @Test("every Smith lift out takes the Smith machine too, and the machine back on brings them all back")
    func equipmentFollows() {
        var lifts = GymLifts()
        lifts.remove(smith)
        #expect(lifts.kit == Gym.commercialKit.subtracting(["smith_machine"]))
        #expect(lifts.removed.isEmpty)
        #expect(GymLifts(kit: Gym.commercialKit, removed: lifts.removed) == GymLifts())
    }

    @Test("adding one Smith lift back brings the machine and that lift alone")
    func oneBack() throws {
        var lifts = GymLifts()
        lifts.remove(smith)
        let one = try #require(smith.min())
        lifts.add([one])
        #expect(lifts.kit.contains("smith_machine"))
        #expect(smith.filter(lifts.has) == [one])
        lifts.add(smith)
        #expect(lifts == GymLifts())
    }

    @Test("removing a muscle and adding it back changes nothing else", arguments: MuscleFilter.allCases)
    func roundTrip(_ muscle: MuscleFilter) {
        var lifts = GymLifts()
        lifts.remove(["cable-fly", "back-squat"])
        let before = Set(lifts.list().map(\.id))
        let ids = Set(muscle.catalog.map(\.id))
        lifts.remove(ids)
        #expect(lifts.list(muscle).isEmpty)
        lifts.add(ids)
        #expect(Set(lifts.list().map(\.id)) == before.union(ids))
    }

    @Test("the lifter's own exercises are always in")
    func own() {
        #expect(GymLifts(kit: [], removed: ["custom-lever-row"]).has("custom-lever-row"))
    }

    @Test("a search leaves out what was taken out, and offers it back only when nothing kept matches")
    func search() {
        var lifts = GymLifts()
        lifts.remove(["back-squat"])
        #expect(!lifts.search("back squat").lifts.contains { $0.id == "back-squat" })
        lifts.remove(smith)
        let found = lifts.search("smith")
        #expect(found.lifts.isEmpty)
        #expect(Set(found.removed.map(\.id)) == smith)
        #expect(lifts.search("bench").removed.isEmpty)
        #expect(lifts.search("zottman zebra") == GymLifts.Found())
        #expect(found.without(found.removed[0].id).removed.count == smith.count - 1)
    }

    @Test("a tap that takes a lift out, and the lists after it, stay inside a frame")
    func budget() throws {
        _ = GymLifts().list()
        let clock = ContinuousClock()
        let times = Catalog.lifts.prefix(8).map { lift in
            clock.measure {
                var lifts = GymLifts()
                lifts.remove([lift.id])
                _ = MuscleFilter.allCases.map { lifts.list($0).count }
            }
        }
        // 8 ms on an iPhone; a debug build on a shared Linux runner gets ten times that.
        #expect(try #require(times.min()) < .milliseconds(80))
    }
}
