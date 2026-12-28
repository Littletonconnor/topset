import Foundation
import Store

/// What the phone was doing to itself when something was timed. iOS slows the
/// processor to save the battery or to cool down, so a wait that only happens
/// then is not one the code can fix.
enum PhoneStrain {
    static var now: [String: Diagnostics.Value] {
        let phone = ProcessInfo.processInfo
        return [
            "low_power": .bool(phone.isLowPowerModeEnabled),
            "hot": .bool(phone.thermalState == .serious || phone.thermalState == .critical),
        ]
    }
}
