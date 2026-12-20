import SwiftUI

/// A label, a big tabular number and an optional change, three across:
/// Time, Sets, Workouts. Changes are facts ("+6% vs last"), never praise. A
/// detail is a quiet line under the number, such as the date a rep max was set.
/// A tint is a data colour for what the number measures (heart rate's red).
///
/// A figure has no surface of its own: it sits in whatever holds it, a list
/// row or one `Card` around the whole row of figures, never a tile per number.
public struct StatFigure: View {
    private let label: LocalizedStringKey
    private let value: String
    private let unit: String?
    private let delta: String?
    private let detail: String?
    private let tint: Color

    public init(
        _ label: LocalizedStringKey, value: String, unit: String? = nil, delta: String? = nil, detail: String? = nil,
        tint: Color = Palette.ink
    ) {
        self.label = label
        self.value = value
        self.unit = unit
        self.delta = delta
        self.detail = detail
        self.tint = tint
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(label)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .numberStyle(.sm)
                    .foregroundStyle(tint)
                if let unit {
                    Text(unit)
                        .font(.topsetFootnote.weight(.semibold))
                        .foregroundStyle(Palette.ink2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            if let delta {
                Text(delta)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Palette.ink2)
            }
            if let detail {
                Text(verbatim: detail)
                    .font(.caption)
                    .foregroundStyle(Palette.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    Card {
        HStack(alignment: .top, spacing: Space.s4) {
            StatFigure("Time", value: "58:12")
            StatFigure("Sets", value: "16", delta: "+2 vs last")
            StatFigure("Sets", value: "15")
        }
    }
    .padding()
    .background(Palette.bg)
}
