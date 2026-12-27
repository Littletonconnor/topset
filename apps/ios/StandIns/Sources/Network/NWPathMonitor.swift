import Dispatch

public struct NWPath: Sendable {
    public enum Status: Sendable { case satisfied, unsatisfied, requiresConnection }
    public let status = Status.satisfied
    public let isExpensive = false
    public let isConstrained = false
}

public final class NWPathMonitor: @unchecked Sendable {
    public var pathUpdateHandler: (@Sendable (NWPath) -> Void)?
    public let currentPath = NWPath()

    public init() {}
    public func start(queue: DispatchQueue) {}
    public func cancel() {}
}
