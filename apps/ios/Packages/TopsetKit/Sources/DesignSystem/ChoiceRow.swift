import SwiftUI

/// One option in a single-choice list: a title, what it means, and a check
/// when chosen. Goal, progression rule and AI app pickers all use it, inside
/// a `Form` or `List`.
public struct ChoiceRow: View {
    private let title: String
    private let detail: String?
    private let badge: String?
    private let isSelected: Bool
    private let action: () -> Void

    public init(
        _ title: String, detail: String? = nil, badge: String? = nil, isSelected: Bool, action: @escaping () -> Void
    ) {
        self.title = title
        self.detail = detail
        self.badge = badge
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Space.s2) {
                        Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        if let badge {
                            Text(verbatim: badge)
                                .font(.topsetLabel)
                                .foregroundStyle(Palette.ink2)
                                .padding(.horizontal, Space.s2)
                                .padding(.vertical, 2)
                                .background(Palette.fillControl, in: .capsule)
                        }
                    }
                    if let detail {
                        Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark")
                        .fontWeight(.bold)
                        .foregroundStyle(Palette.accentText)
                }
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
