import Contracts
import DesignSystem
import Store
import SwiftUI

/// Body in its own stack, for the Home Bodyweight widget: the same screens as
/// You › Body, with Done to close.
public struct BodyFlow: View {
    private let permissions: SystemPermissions
    private let onClose: () -> Void

    public init(permissions: SystemPermissions, onClose: @escaping () -> Void) {
        self.permissions = permissions
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            BodyScreen(permissions: permissions)
                .navigationDestination(for: SettingsPage.self) { page in
                    BodyPages(page: page, permissions: permissions)
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close, action: onClose)
                    }
                }
        }
    }
}

/// The pages Body pushes: a measure's entries and progress photos. You's
/// stack and `BodyFlow` both open them from here.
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
