import Store
import SwiftUI

extension EnvironmentValues {
    /// iOS's permission prompts, for an answer that asks for a reminder. `AppFeature` sets the real ones.
    @Entry public var systemPermissions = SystemPermissions.none
}
