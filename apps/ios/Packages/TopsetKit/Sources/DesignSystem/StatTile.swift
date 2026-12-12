import SwiftUI

/// A label, a big tabular number and an optional change, three across:
/// Time, Tonnage, Sets. Changes are facts ("+6% vs last"), never praise. A
/// detail is a quiet line under the number, such as the date a rep max was set.
public struct StatTile: View {
    private let label: LocalizedStringKey
    private let value: String
    private let unit: String?
    private let delta: String?
    private let detail: String?

    public init(
        _ label: LocalizedStringKey, value: String, unit: String? = nil, delta: String? = nil, detail: String? = nil
    ) {
        self.label = label
        self.value = value
        self.unit = unit
        self.delta = delta
        self.detail = detail
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(label)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .numberStyle(.sm)
                    .foregroundStyle(Palette.ink)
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
                    .foregroundStyle(Palette.accentText)
            }
            if let detail {
                Text(verbatim: detail)
                    .font(.caption)
                    .foregroundStyle(Palette.ink2)
            }
        }
        .padding(Space.s3)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.md))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HStack(spacing: Space.s2) {
        StatTile("Time", value: "58:12")
        StatTile("Tonnage", value: "21.6k", unit: "lb", delta: "+6% vs last")
        StatTile("Sets", value: "15")
    }
    .padding()
    .background(Palette.bg)
}
