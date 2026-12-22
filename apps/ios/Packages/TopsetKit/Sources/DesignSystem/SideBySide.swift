import SwiftUI

/// The middle and right of a row: words on the left, a figure, a button or a
/// mark on the right. At the accessibility text sizes there is no room for
/// both on one line, so what was on the right moves under the words and
/// neither is cut short.
public struct SideBySide<Leading: View, Trailing: View>: View {
    private let alignment: VerticalAlignment
    private let leading: Leading
    private let trailing: Trailing

    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter alignment: how the two line up while they share a line.
    public init(
        alignment: VerticalAlignment = .center, @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.alignment = alignment
        self.leading = leading()
        self.trailing = trailing()
    }

    public var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Space.s1) {
                leading
                trailing
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: alignment, spacing: Space.s3) {
                leading
                Spacer(minLength: Space.s2)
                trailing
            }
        }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        SideBySide {
            Text(verbatim: "Barbell Bench Press").font(.topsetBody).maxLines(1)
        } trailing: {
            Text(verbatim: "205 × 8").font(.topsetHeadline)
        }
        SideBySide {
            Text(verbatim: "Barbell Bench Press").font(.topsetBody).maxLines(1)
        } trailing: {
            Text(verbatim: "205 × 8").font(.topsetHeadline)
        }
        .dynamicTypeSize(.accessibility3)
    }
    .padding()
    .background(Palette.surface1)
}
