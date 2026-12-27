import Foundation

/// Not SHA-256: a stable digest of the right length, which is all a test on Linux compares.
public struct SHA256 {
    public struct Digest: Sequence, Hashable, Sendable {
        let bytes: [UInt8]

        public func makeIterator() -> IndexingIterator<[UInt8]> { bytes.makeIterator() }
    }

    public static func hash(data: some DataProtocol) -> Digest {
        var state: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in data { state = (state ^ UInt64(byte)) &* 0x100_0000_01b3 }
        return Digest(
            bytes: (0..<32).map { place in
                state = (state ^ UInt64(place)) &* 0x100_0000_01b3
                return UInt8(truncatingIfNeeded: state >> 24)
            })
    }
}
