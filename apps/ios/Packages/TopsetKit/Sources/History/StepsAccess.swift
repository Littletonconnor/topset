import SwiftUI

/// How Cardio gets the lifter's steps out of Apple Health, which only the app
/// can reach. The app sets it once, over its tabs.
public struct StepsAccess {
    /// Whether iOS would still show Health's sheet.
    let needsAsking: () async -> Bool
    /// Shows it, returning once the steps it allows are on the phone.
    let ask: () async -> Void

    public init(needsAsking: @escaping () async -> Bool, ask: @escaping () async -> Void) {
        self.needsAsking = needsAsking
        self.ask = ask
    }
}

extension EnvironmentValues {
    @Entry public var stepsAccess: StepsAccess?
}
