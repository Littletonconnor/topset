import Foundation
import Testing
import Training

@testable import Home

@Suite("Wilks compare")
struct WilksCompareTests {
    @Test("the headline names the share, the sex and the age group")
    func headline() {
        let reading = WilksStanding.reading(326.1, scale: .men, age: 30)
        #expect(WilksCompare.headline(reading, scale: .men) == "Stronger than 21% of men aged 24 to 39 who compete.")
    }

    @Test("the oldest group has no top age, and no age compares with everyone")
    func fields() {
        #expect(WilksCompare.field(.ages70up, scale: .women) == "women aged 70 and up who compete")
        #expect(WilksCompare.field(nil, scale: .men) == "men who compete")
    }

    @Test("below the field's range, the headline says how close")
    func belowRange() {
        let reading = WilksStanding.reading(100, scale: .women, age: 45)
        #expect(
            WilksCompare.headline(reading, scale: .women) == "Just below the range of women aged 40 to 49 who compete.")
    }

    @Test("birth years run from age 14 back to 90, youngest first")
    func birthYears() {
        let years = WilksCompare.birthYears(2026)
        #expect(years.first == 2012)
        #expect(years.last == 1936)
    }
}
