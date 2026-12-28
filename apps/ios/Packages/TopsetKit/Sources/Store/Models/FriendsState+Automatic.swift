import Contracts
import Foundation

extension FriendsState {
    /// The challenges that start themselves; all off before the first read.
    public var automatic: AutomaticChallengesRecord {
        automaticData.flatMap { data in
            Diagnostics.attempt { try WireFormat.decoder().decode(AutomaticChallengesRecord.self, from: data) }
        } ?? .off
    }

    func apply(_ automatic: AutomaticChallengesRecord?) {
        let latest = automatic.flatMap { value in
            Diagnostics.attempt { try WireFormat.encoder().encode(value) }
        }
        guard latest != automaticData else { return }
        automaticData = latest
        version &+= 1
    }
}
