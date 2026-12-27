@_exported import Foundation
@_exported import FoundationGaps

public protocol ActivityAttributes: Decodable, Encodable { associatedtype ContentState: Codable, Hashable }
public struct ActivityContent<State: Codable & Hashable>: Equatable {
    public var state: State
    public var staleDate: Date?
    public init(state: State, staleDate: Date?, relevanceScore: Double = 0) {
        (self.state, self.staleDate) = (state, staleDate)
    }
}
extension ActivityContent: Sendable where State: Sendable {}
public struct ActivityUIDismissalPolicy: Sendable {
    public static let immediate = Self(), `default` = Self()
    public static func after(_ date: Date) -> Self { Self() }
}
public struct ActivityAuthorizationInfo {
    public init() {}
    public var areActivitiesEnabled: Bool { false }
}
public final class Activity<Attributes: ActivityAttributes>: Identifiable, @unchecked Sendable {
    public let id = ""
    public let attributes: Attributes
    public let content: ActivityContent<Attributes.ContentState>
    init(_ attributes: Attributes, _ content: ActivityContent<Attributes.ContentState>) {
        (self.attributes, self.content) = (attributes, content)
    }
    public static var activities: [Activity<Attributes>] { [] }
    public static func request(attributes: Attributes, content: ActivityContent<Attributes.ContentState>) throws
        -> Activity<Attributes>
    {
        Activity(attributes, content)
    }
    public func update(_ content: ActivityContent<Attributes.ContentState>) async {}
    public func end(
        _ content: ActivityContent<Attributes.ContentState>?, dismissalPolicy: ActivityUIDismissalPolicy = .default
    ) async {}
}
