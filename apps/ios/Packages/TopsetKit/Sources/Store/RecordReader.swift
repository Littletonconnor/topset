import Contracts
import Foundation
import Synchronization

/// Reads what the server sent from the JSON a model keeps, and holds on to the answer. A screen asks for the same record
/// several times each time it draws, and reading all of a lifter's friends again for each took Add friends 0.4 s.
/// The JSON itself is the key, so a record that changed is always read afresh.
enum RecordReader {
    private struct Entry {
        let data: Data
        let value: any Sendable
    }

    /// How many of each kind stay: one of most, and the friends' pages opened last.
    static let most = 8
    private static let kept = Mutex<[ObjectIdentifier: [Entry]]>([:])

    /// The record in `data`, or nil when it can't be read, which is reported under the calling file.
    static func read<Record: Decodable & Sendable>(
        _ type: Record.Type, from data: Data, file: StaticString = #fileID
    ) -> Record? {
        let key = ObjectIdentifier(type)
        let known = kept.withLock { kept in
            guard var entries = kept[key], let index = entries.firstIndex(where: { $0.data == data }) else {
                return nil as (any Sendable)?
            }
            // The one read last is the last to go.
            let entry = entries.remove(at: index)
            entries.append(entry)
            kept[key] = entries
            return entry.value
        }
        if let known = known as? Record { return known }
        // Read outside the lock, so a slow one holds nobody else up.
        guard let record = Diagnostics.attempt({ try WireFormat.decoder().decode(type, from: data) }, file: file) else {
            return nil
        }
        kept.withLock { kept in
            kept[key, default: []] = (kept[key] ?? []).suffix(most - 1) + [Entry(data: data, value: record)]
        }
        return record
    }
}
