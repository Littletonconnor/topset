import Foundation
import Testing

@testable import Training

@Suite("Training types")
struct TrainingTypesTests {
    @Test("halves round up, as JavaScript's Math.round does")
    func halvesRoundUp() {
        #expect(roundHalfUp(240.5) == 241)
        #expect(roundHalfUp(-0.5) == 0)
        #expect(roundHalfUp(2.49) == 2)
    }

    @Test("the standard gym is a 45 lb bar with 2.5 lb plates and 5 lb dumbbell steps")
    func standardGym() {
        #expect(GymInput.standard.barLb == 45)
        #expect(GymInput.standard.platesLb.min() == 2.5)
        #expect(GymInput.standard.dumbbells.stepLb == 5)
    }
}

/// Reads one of the JSON fixtures in packages/training/fixtures, which the
/// TypeScript math also runs, so both ports must produce the same numbers.
func fixture<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
    let root = URL(filePath: #filePath)
        .resolvingSymlinksInPath()
        .deletingLastPathComponent()  // TrainingTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // TopsetKit
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()  // ios
        .deletingLastPathComponent()  // apps
        .deletingLastPathComponent()  // repository root
    let url = root.appending(path: "packages/training/fixtures/\(name).json")
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return try decoder.decode(T.self, from: Data(contentsOf: url))
}

/// A fixture read once per suite. A failed read is kept, so the suite's
/// "has cases" test reports why instead of every case silently vanishing.
func loadFixture<T: Decodable & Sendable>(_ name: String, as type: T.Type) -> Result<T, FixtureError> {
    do {
        return .success(try fixture(name, as: type))
    } catch {
        return .failure(FixtureError(file: name, reason: String(describing: error)))
    }
}

struct FixtureError: Error, CustomStringConvertible {
    let file: String
    let reason: String

    var description: String { "\(file).json: \(reason)" }
}

/// Every fixture file is a list of named cases.
struct Cases<Case: Decodable & Sendable>: Decodable, Sendable {
    let cases: [Case]
}

/// Any JSON, for comparing a result with a fixture's expected value exactly
/// as written, keys and all.
enum JSONValue: Decodable, Equatable, Sendable, CustomStringConvertible {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }

    subscript(_ key: String) -> JSONValue {
        if case .object(let fields) = self { return fields[key] ?? .null }
        return .null
    }

    var items: [JSONValue] {
        if case .array(let items) = self { return items }
        return []
    }

    var text: String {
        if case .string(let text) = self { return text }
        return ""
    }

    var description: String {
        switch self {
        case .null: "null"
        case .bool(let value): String(value)
        case .number(let value): String(value)
        case .string(let value): "\"\(value)\""
        case .array(let items): "[" + items.map(\.description).joined(separator: ", ") + "]"
        case .object(let fields):
            "{" + fields.keys.sorted().map { "\($0): \(fields[$0] ?? .null)" }.joined(separator: ", ") + "}"
        }
    }

    /// Equal, counting a missing key the same as null, as the TypeScript
    /// tests do for optional fields.
    func matches(_ other: JSONValue) -> Bool {
        switch (self, other) {
        case (.object(let mine), .object(let theirs)):
            return Set(mine.keys).union(theirs.keys).allSatisfy { (mine[$0] ?? .null).matches(theirs[$0] ?? .null) }
        case (.array(let mine), .array(let theirs)):
            return mine.count == theirs.count && zip(mine, theirs).allSatisfy { $0.matches($1) }
        default:
            return self == other
        }
    }

    /// A value as the TypeScript math writes it: snake_case keys, nulls kept.
    static func encoding(_ value: some Encodable) throws -> JSONValue {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return try JSONDecoder().decode(JSONValue.self, from: encoder.encode(value))
    }

    /// Decodes part of a fixture into a typed input, snake_case keys and all.
    func decode<T: Decodable>(as type: T.Type = T.self) throws -> T {
        let data = try JSONEncoder().encode(self)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(T.self, from: data)
    }
}

extension JSONValue: Encodable {
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let items): try container.encode(items)
        case .object(let fields): try container.encode(fields)
        }
    }
}

/// A whole fixture file as written, without key conversion.
func rawFixture(_ name: String) throws -> JSONValue {
    let root = URL(filePath: #filePath).resolvingSymlinksInPath()
    var url = root
    for _ in 0..<7 { url = url.deletingLastPathComponent() }
    let file = url.appending(path: "packages/training/fixtures/\(name).json")
    return try JSONDecoder().decode(JSONValue.self, from: Data(contentsOf: file))
}

/// Checks a result against a fixture's expected JSON, naming the case and both values when they differ.
func expectMatch(_ actual: some Encodable, _ expected: JSONValue, _ name: String) throws {
    let encoded = try JSONValue.encoding(actual)
    #expect(encoded.matches(expected), "\(name)\nactual:   \(encoded)\nexpected: \(expected)")
}
