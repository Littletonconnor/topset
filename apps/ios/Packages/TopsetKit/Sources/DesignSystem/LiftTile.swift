import SwiftUI

/// One of several things to pick, as the lifter doing it over its name, three
/// to a row: a ring and a check once it's picked. At the largest text sizes
/// the picture goes and the name takes the row.
public struct LiftTile: View {
    private let title: String
    private let exerciseID: String
    private let isSelected: Bool
    private let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    public init(_ title: String, exerciseID: String, isSelected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.exerciseID = exerciseID
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            VStack(spacing: Space.s2) {
                if !typeSize.isAccessibilitySize { ExerciseIcon(exerciseID, size: 58) }
                Text(verbatim: title).font(.topsetCallout).foregroundStyle(Palette.ink)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(.horizontal, Space.s2)
            .frame(maxWidth: .infinity, minHeight: typeSize.isAccessibilitySize ? HitTarget.min : 118)
            .background(Palette.surface1)
            .pickedRing(isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isSelected ? Text("On") : Text("Off"))
    }
}

#Preview {
    HStack {
        LiftTile("Side delts", exerciseID: "cable-lateral-raise", isSelected: true) {}
        LiftTile("Chest", exerciseID: "pec-deck", isSelected: false) {}
        LiftTile("Back", exerciseID: "lat-pulldown", isSelected: false) {}
    }
    .padding()
    .background(Palette.bg)
}
