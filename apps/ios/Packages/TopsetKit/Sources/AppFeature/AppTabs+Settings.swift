import Settings
import Store
import SwiftUI

extension AppTabs {
    /// Opens what You asks for: a sheet another feature owns, signing out, or deleting data or the account.
    func open(_ route: SettingsRoute) {
        switch route {
        case .connectAI: sheet = .connectAI
        case .connect(let client): sheet = .connectApp(client)
        case .signIn: sheet = .signIn
        case .importHistory: sheet = .importHistory
        case .changeLog: sheet = .changeLog
        case .friends: sheet = .addFriends
        case .practice: practice = PracticeStart()
        case .deleteAccount, .deleteAllData, .signOut: onLeave(route)
        }
    }
}
