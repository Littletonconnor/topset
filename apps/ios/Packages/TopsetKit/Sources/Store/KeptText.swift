import CryptoKit
import Foundation

/// Turns what `UserDefaults` holds into text the account keeps, and back. The
/// same value always gives the same text, so a changed one can be told by it.
enum KeptText {
    /// Nil for a value JSON can't say.
    static func text(of value: Any) -> String? {
        let wrapped = ["v": plain(value)]
        guard JSONSerialization.isValidJSONObject(wrapped) else { return nil }
        let data = Diagnostics.attempt {
            try JSONSerialization.data(withJSONObject: wrapped, options: [.sortedKeys, .withoutEscapingSlashes])
        }
        return data.map { String(decoding: $0, as: UTF8.self) }
    }

    /// Nil when `text` holds nothing this version can read.
    static func value(of text: String) -> Any? {
        let object = Diagnostics.attempt { try JSONSerialization.jsonObject(with: Data(text.utf8)) }
        return (object as? [String: Any])?["v"].flatMap(original)
    }

    /// Sixteen hex digits that stand for the bytes, as the server makes them for a file.
    static func version(of data: Data) -> String {
        SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    static func version(of text: String) -> String { version(of: Data(text.utf8)) }

    /// JSON has no dates or bytes, so those, and lists and tables that may hold them, say what they are.
    private static func plain(_ value: Any) -> Any {
        switch value {
        case let text as String: text
        case let data as Data: ["data": data.base64EncodedString()]
        case let date as Date: ["date": date.timeIntervalSinceReferenceDate]
        case let list as [Any]: ["list": list.map(plain)]
        case let table as [String: Any]: ["table": table.mapValues(plain)]
        default: value
        }
    }

    private static func original(_ value: Any) -> Any? {
        guard let tagged = value as? [String: Any] else { return value }
        if let data = tagged["data"] as? String { return Data(base64Encoded: data) }
        if let seconds = tagged["date"] as? Double { return Date(timeIntervalSinceReferenceDate: seconds) }
        if let list = tagged["list"] as? [Any] { return list.compactMap(original) }
        if let table = tagged["table"] as? [String: Any] { return table.compactMapValues(original) }
        return nil
    }
}
