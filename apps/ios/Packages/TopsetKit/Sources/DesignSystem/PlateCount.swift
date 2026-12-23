import SwiftUI

/// Someone's week small enough for a list row: a plate on edge for each day
/// planned, in their colour once it is done and a short stub until then, so
/// a white plate still reads as done. It says nothing to VoiceOver:
/// the days written beside it do.
public struct PlateCount: View {
    private let done: Int
    private let planned: Int
    private let color: PlateColor

    /// More than this and the plates would crowd out the name.
    static let most = 7

    public init(done: Int, planned: Int?, color: PlateColor) {
        self.done = min(done, Self.most)
        self.planned = min(max(planned ?? done, done), Self.most)
        self.color = color
    }

    public var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<planned, id: \.self) { place in
                RoundedRectangle(cornerRadius: 2)
                    .fill(place < done ? color.fill : Palette.track)
                    .overlay {
                        RoundedRectangle(cornerRadius: 2)
                            .strokeBorder(place < done ? Palette.ink2 : .clear, lineWidth: 0.5)
                    }
                    .frame(width: 6, height: place < done ? 20 : 8)
            }
        }
        .frame(height: 20)
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s3) {
        PlateCount(done: 2, planned: 4, color: .red)
        PlateCount(done: 3, planned: nil, color: .yellow)
        PlateCount(done: 0, planned: 3, color: .green)
    }
    .padding()
    .background(Palette.surface1)
}
