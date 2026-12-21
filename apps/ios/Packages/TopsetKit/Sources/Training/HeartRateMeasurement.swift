import Foundation

/// Reads one heart rate measurement as Bluetooth's standard heart rate
/// service sends it (a chest strap, a Whoop broadcasting, a watch app): a
/// flags byte, then the beat as one byte, or two (low byte first) when the
/// first flag is set.
public enum HeartRateMeasurement {
    /// Beats a minute, or nil for a reading that is too short or says nothing
    /// (a strap not yet touching skin sends 0).
    public static func bpm(_ bytes: [UInt8]) -> Int? {
        guard let flags = bytes.first else { return nil }
        let value: Int
        if flags & 0x01 == 0 {
            guard bytes.count >= 2 else { return nil }
            value = Int(bytes[1])
        } else {
            guard bytes.count >= 3 else { return nil }
            value = Int(bytes[1]) | Int(bytes[2]) << 8
        }
        return (20...250).contains(value) ? value : nil
    }
}
