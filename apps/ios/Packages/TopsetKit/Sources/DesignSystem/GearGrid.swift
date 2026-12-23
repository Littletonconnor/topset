import SwiftUI

/// What a gym has, as pictures to tap on and off: the bar, the dumbbells, the
/// stack, and the lifter on everything else. The same tiles in setup and in
/// Settings.
public struct GearGrid<Kit: RawRepresentable & Hashable>: View where Kit.RawValue == String {
    private let kits: [Kit]
    private let title: (Kit) -> String
    private let isOn: (Kit) -> Bool
    private let metric: Bool
    private let onTap: (Kit) -> Void

    /// - Parameters:
    ///   - kits: what the tiles stand for, spelled as `GearPicture` names them.
    ///   - metric: the pictures' numbers are kilograms.
    public init(
        _ kits: [Kit], metric: Bool, title: @escaping (Kit) -> String, isOn: @escaping (Kit) -> Bool,
        onTap: @escaping (Kit) -> Void
    ) {
        self.kits = kits
        self.title = title
        self.isOn = isOn
        self.metric = metric
        self.onTap = onTap
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    public var body: some View {
        let large = typeSize.isAccessibilitySize
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: Space.s3, alignment: .top), count: large ? 1 : 2)
        LazyVGrid(columns: columns, spacing: Space.s3) {
            ForEach(kits, id: \.self) { kit in tile(kit, large: large) }
        }
        .cue(.selection, trigger: kits.filter(isOn))
    }

    private func tile(_ kit: Kit, large: Bool) -> some View {
        let on = isOn(kit)
        return Button {
            onTap(kit)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                if !large {
                    GearPicture(rawValue: kit.rawValue)?.view(metric: metric)
                        .frame(maxWidth: .infinity)
                        .frame(height: 96)
                        .padding(.top, Space.s2)
                        .opacity(on ? 1 : 0.45)
                }
                Text(verbatim: title(kit))
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                    .lineLimit(large ? nil : 1).minimumScaleFactor(0.8)
                    .padding(.horizontal, Space.s3)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min, alignment: .leading)
            }
            .background(Palette.surface1)
            .pickedRing(on)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(on ? Text("On") : Text("Off"))
    }
}

/// The picture for each kind of kit a gym can have.
public enum GearPicture: String, CaseIterable, Sendable {
    case barbellAndRack, dumbbells, cableStack, machines, pullupBar, bench

    @ViewBuilder @MainActor
    func view(metric: Bool) -> some View {
        switch self {
        case .barbellAndRack:
            WeightBar(
                plates: (metric ? [20, 10] : [45, 25]).map { WeightPlate($0, metric: metric) }, leading: Space.s4)
        case .dumbbells: GymWeight(.dumbbell, label: metric ? "24" : "50")
        case .cableStack: GymWeight(.stack, label: metric ? "25" : "50", share: 0.35)
        case .machines: ExerciseIcon("leg-press", size: 92)
        case .pullupBar: ExerciseIcon("pull-up", size: 92)
        case .bench: ExerciseIcon("dumbbell-bench-press", size: 92)
        }
    }
}

#Preview {
    @Previewable @State var on: Set<GearPicture> = [.barbellAndRack, .dumbbells]
    GearGrid(
        GearPicture.allCases, metric: false, title: { $0.rawValue }, isOn: { on.contains($0) },
        onTap: { on.formSymmetricDifference([$0]) }
    )
    .padding()
    .background(Palette.bg)
}
