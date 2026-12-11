import Contracts
import Foundation
import Testing

@Suite("Metric records")
struct MetricRecordTests {
    @Test("encode with the schema's snake_case keys and a per-day external id")
    func encodes() throws {
        let record = MetricRecord(
            type: .sleepMin, value: 431, measuredAt: Date(timeIntervalSince1970: 1_796_000_000),
            localDate: "2026-12-11")
        let data = try WireFormat.encoder().encode(MetricBatchRecord(metrics: [record]))
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains(#""provider":"apple_health""#))
        #expect(json.contains(#""external_id":"sleep_min:2026-12-11""#))
        #expect(json.contains(#""local_date":"2026-12-11""#))
        #expect(json.contains(#""measured_at":"#))
    }

    @Test("decode what they encode")
    func roundTrips() throws {
        let record = MetricRecord(
            type: .hrvMs, value: 52.5, measuredAt: Date(timeIntervalSince1970: 1_796_000_000), localDate: "2026-12-11")
        let data = try WireFormat.encoder().encode(record)
        #expect(try WireFormat.decoder().decode(MetricRecord.self, from: data) == record)
    }
}
