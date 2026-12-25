import Testing

@testable import Training

@Suite("Rest setting")
struct RestSettingTests {
    @Test("rest is 2:30 and 1:30 until the lifter changes it")
    func start() {
        #expect(RestSettingStore().setting == RestSetting(compound: 150, accessory: 90))
    }

    @Test("a superset keeps a rest of its own only once the lifter picks one")
    func own() {
        #expect(RestSetting.own(90, was: nil, usual: 90) == nil)
        #expect(RestSetting.own(60, was: nil, usual: 90) == 60)
        #expect(RestSetting.own(90, was: 90, usual: 90) == 90)
        #expect(RestSetting.own(90, was: 60, usual: 90) == nil)
    }
}
