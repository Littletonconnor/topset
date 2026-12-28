import Contracts
import DesignSystem
import Store
import SwiftUI

/// The pages Body pushes: a measure's entries and progress photos. You's
/// stack opens them from here.
struct BodyPages: View {
    let page: SettingsPage
    let permissions: SystemPermissions

    var body: some View {
        switch page {
        case .body: BodyScreen(permissions: permissions)
        case .measurement(let raw):
            if let kind = MetricKind(rawValue: raw) { MeasurementScreen(kind: kind, permissions: permissions) }
        case .photos: ProgressPhotosScreen()
        default: EmptyView()
        }
    }
}
