import Testing
import Training

@testable import Logging

@MainActor
struct TimeFieldTests {
    @Test("every digit of a long run's time is kept, however fast it is typed")
    func keepsEveryDigit() {
        #expect(TimeField.kept("13000") == "13000")
        #expect(TimeDigits.text(TimeDigits.typed("13000")) == "1:30:00")
    }

    @Test("a digit past the longest time is dropped, and a pasted time keeps its digits")
    func keepsToTheLongestTime() {
        #expect(TimeField.kept("1234567") == "123456")
        #expect(TimeField.kept("1:30:00") == "13000")
    }
}
