import Testing

@testable import Training

@Suite("Bluetooth heart rate readings")
struct HeartRateMeasurementTests {
    @Test("one byte, or two low byte first when the first flag says so")
    func formats() {
        #expect(HeartRateMeasurement.bpm([0x00, 72]) == 72)
        #expect(HeartRateMeasurement.bpm([0x16, 140, 0x10, 0x03]) == 140)
        #expect(HeartRateMeasurement.bpm([0x01, 0xB4, 0x00]) == 180)
    }

    @Test("too short, or no contact yet, reads as nothing")
    func nothing() {
        #expect(HeartRateMeasurement.bpm([]) == nil)
        #expect(HeartRateMeasurement.bpm([0x00]) == nil)
        #expect(HeartRateMeasurement.bpm([0x01, 0x50]) == nil)
        #expect(HeartRateMeasurement.bpm([0x00, 0]) == nil)
    }
}
