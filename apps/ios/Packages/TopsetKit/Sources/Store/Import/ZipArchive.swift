import Foundation

#if canImport(Compression)
    import Compression
#endif

/// Reads the files inside a zip archive, which is what an Excel workbook is.
/// Only what a workbook uses: stored and deflated entries, no encryption and
/// no archives over 4 GB. Entries are found from the central directory at
/// the end of the file, whose sizes are right even when the local headers
/// leave them out.
struct ZipArchive: Sendable {
    enum Problem: Error, Equatable {
        /// Not a zip archive, or one cut short.
        case damaged
        /// An entry packed a way a workbook never is.
        case unsupported
    }

    private struct Entry: Sendable {
        let method: UInt16
        let compressedSize: Int
        let size: Int
        let localHeader: Int
    }

    /// The largest file inside an archive that is read: 256 MB.
    static let maxSize = 256 << 20

    private let bytes: [UInt8]
    private let entries: [String: Entry]

    /// The four bytes every zip archive, and so every .xlsx, starts with.
    static func isArchive(_ data: Data) -> Bool {
        data.prefix(4).elementsEqual([0x50, 0x4B, 0x03, 0x04])
    }

    init(_ data: Data) throws(Problem) {
        bytes = [UInt8](data)
        entries = try Self.directory(bytes)
    }

    var names: [String] { Array(entries.keys) }

    /// The named file's contents, or nil when the archive has no such file.
    func file(_ name: String) throws(Problem) -> Data? {
        guard let entry = entries[name] else { return nil }
        let header = entry.localHeader
        guard header + 30 <= bytes.count, Self.uint32(bytes, header) == 0x0403_4B50 else { throw .damaged }
        let start = header + 30 + Int(Self.uint16(bytes, header + 26)) + Int(Self.uint16(bytes, header + 28))
        guard start + entry.compressedSize <= bytes.count else { throw .damaged }
        let packed = bytes[start..<(start + entry.compressedSize)]
        switch entry.method {
        case 0: return Data(packed)
        case 8: return try Self.inflate(packed, size: entry.size)
        default: throw .unsupported
        }
    }

    /// The central directory's entries, by name. The end record sits in the
    /// last 64 KB of the file, before an optional comment.
    private static func directory(_ bytes: [UInt8]) throws(Problem) -> [String: Entry] {
        guard bytes.count >= 22 else { throw .damaged }
        let floor = max(0, bytes.count - 22 - 0xFFFF)
        var end = bytes.count - 22
        while end >= floor, uint32(bytes, end) != 0x0605_4B50 { end -= 1 }
        guard end >= floor else { throw .damaged }
        let count = Int(uint16(bytes, end + 10))
        var offset = Int(uint32(bytes, end + 16))
        var entries: [String: Entry] = [:]
        for _ in 0..<count {
            guard offset + 46 <= bytes.count, uint32(bytes, offset) == 0x0201_4B50 else { throw .damaged }
            let nameLength = Int(uint16(bytes, offset + 28))
            let extraLength = Int(uint16(bytes, offset + 30))
            let commentLength = Int(uint16(bytes, offset + 32))
            guard offset + 46 + nameLength <= bytes.count else { throw .damaged }
            let name = String(decoding: bytes[(offset + 46)..<(offset + 46 + nameLength)], as: UTF8.self)
            entries[name] = Entry(
                method: uint16(bytes, offset + 10), compressedSize: Int(uint32(bytes, offset + 20)),
                size: Int(uint32(bytes, offset + 24)), localHeader: Int(uint32(bytes, offset + 42)))
            offset += 46 + nameLength + extraLength + commentLength
        }
        return entries
    }

    /// Raw DEFLATE, which Apple's zlib decoder reads as is.
    private static func inflate(_ packed: ArraySlice<UInt8>, size: Int) throws(Problem) -> Data {
        guard size > 0 else { return Data() }
        // The size comes from the file itself, so a damaged one could ask for
        // gigabytes. DEFLATE packs at most about 1,032 to 1, and no workout
        // log comes near the ceiling.
        guard size <= maxSize, size <= packed.count * 1_032 + 64 else { throw .damaged }
        #if canImport(Compression)
            var out = [UInt8](repeating: 0, count: size)
            let written = packed.withUnsafeBufferPointer { source in
                out.withUnsafeMutableBufferPointer { target in
                    guard let from = source.baseAddress, let into = target.baseAddress else { return 0 }
                    return compression_decode_buffer(into, size, from, source.count, nil, COMPRESSION_ZLIB)
                }
            }
            guard written == size else { throw .damaged }
            return Data(out)
        #else
            throw .unsupported
        #endif
    }

    private static func uint16(_ bytes: [UInt8], _ at: Int) -> UInt16 {
        UInt16(bytes[at]) | UInt16(bytes[at + 1]) << 8
    }

    private static func uint32(_ bytes: [UInt8], _ at: Int) -> UInt32 {
        UInt32(uint16(bytes, at)) | UInt32(uint16(bytes, at + 2)) << 16
    }
}
