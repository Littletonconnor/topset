import Contracts
import Foundation
import SwiftData
import Training

/// Reads of the Health days the phone holds.
public enum MetricQuery {
    /// Days the server has not taken yet, oldest first.
    static func unsent() -> FetchDescriptor<BodyMetric> {
        FetchDescriptor(predicate: #Predicate { $0.sentAt == nil }, sortBy: [SortDescriptor(\.localDate)])
    }
}
