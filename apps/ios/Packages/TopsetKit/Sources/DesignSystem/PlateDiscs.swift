import SwiftUI

/// The plates to pick up, heaviest first: each a flat disc in its own colour
/// with its weight on it. Two or more of one plate are one disc and "×2".
public struct PlateDiscs: View {
    private let plates: [WeightPlate]

    public init(_ plates: [WeightPlate]) {
        self.plates = plates
    }

    static let size: CGFloat = 40

    /// Each plate once, with how many there are.
    static func counted(_ plates: [WeightPlate]) -> [(plate: WeightPlate, count: Int)] {
        plates.sorted { $0.weight > $1.weight }.reduce(into: []) { groups, plate in
            if groups.last?.plate == plate {
                groups[groups.count - 1].count += 1
            } else {
                groups.append((plate, 1))
            }
        }
    }

    public var body: some View {
        HStack(spacing: Space.s2) {
            ForEach(Array(Self.counted(plates).enumerated()), id: \.offset) { _, group in
                HStack(spacing: Space.s1) {
                    disc(group.plate)
                    if group.count > 1 {
                        Text(verbatim: "×\(group.count)")
                            .font(.topsetCallout.weight(.semibold)).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                            .fixedSize()
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func disc(_ plate: WeightPlate) -> some View {
        Text(verbatim: plate.letters)
            .font(.topsetCallout.weight(.bold)).monospacedDigit()
            .foregroundStyle(plate.color.ink)
            .lineLimit(1).minimumScaleFactor(0.6)
            .padding(.horizontal, Space.s1)
            // A mark at a fixed size: past this the number no longer fits its plate.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(width: Self.size, height: Self.size)
            .background(plate.color.fill, in: .circle)
            .overlay { Circle().strokeBorder(Palette.ink.opacity(0.16), lineWidth: 1) }
    }
}

#Preview {
    PlateDiscs([45, 45, 25, 5, 2.5].map { WeightPlate($0, metric: false) })
        .padding()
        .background(Palette.surface1)
}
