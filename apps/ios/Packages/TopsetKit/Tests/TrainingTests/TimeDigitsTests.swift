import Testing

@testable import Training

@Suite("Time digits")
struct TimeDigitsTests {
    @Test("digits fill m:ss from the right")
    func seconds() {
        #expect(TimeDigits.seconds("45") == 45)
        #expect(TimeDigits.seconds("130") == 90)
        #expect(TimeDigits.seconds("1000") == 600)
        #expect(TimeDigits.seconds("10000") == 3600)
        #expect(TimeDigits.seconds("90") == 90)
        #expect(TimeDigits.seconds("") == nil)
    }

    @Test("seconds type back as the same digits")
    func roundTrip() {
        for seconds in [0.0, 5, 45, 59, 60, 90, 118, 600, 1800, 3725] {
            #expect(TimeDigits.seconds(TimeDigits.digits(seconds)) == seconds)
        }
    }

    @Test("the field shows the digits as a time while typing")
    func text() {
        #expect(TimeDigits.text("") == "")
        #expect(TimeDigits.text("4") == "0:04")
        #expect(TimeDigits.text("45") == "0:45")
        #expect(TimeDigits.text("130") == "1:30")
        #expect(TimeDigits.text("3000") == "30:00")
        #expect(TimeDigits.text("10205") == "1:02:05")
    }
}
