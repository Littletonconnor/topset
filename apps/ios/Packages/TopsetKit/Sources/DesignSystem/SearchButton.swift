import SwiftUI

/// Where to search on a page that opens on a sky: it looks like the field that a tap on it brings up.
public struct SearchButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    /// - Parameter title: "Search exercises", as the field says too.
    public init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                Image(systemName: "magnifyingglass")
                Text(title)
                Spacer(minLength: 0)
            }
            .font(.topsetBody)
            .foregroundStyle(Palette.ink2)
            .padding(.horizontal, Space.s3)
            .frame(minHeight: HitTarget.min)
            .background(Palette.fillControl, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}
