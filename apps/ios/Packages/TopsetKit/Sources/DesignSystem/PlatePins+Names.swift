import SwiftUI

extension PlatePins {
    /// What each pin is, on the ground under it, then the name of each group of them or what a plate stands for.
    public struct Names: View {
        /// Pins that belong together, side by side: a program's phase.
        public struct Group: Equatable, Sendable {
            let name: String
            let pins: Int
            /// It holds the pin selected.
            let isOn: Bool

            public init(_ name: String, pins: Int, isOn: Bool) {
                self.name = name
                self.pins = pins
                self.isOn = isOn
            }
        }

        private let pins: [Pin]
        private let light: TrailLight
        private let selected: String?
        private let groups: [Group]
        private let note: String?
        private let onSelect: ((String) -> Void)?

        @Environment(\.dynamicTypeSize) private var typeSize
        @State private var width: CGFloat = 0

        /// Narrower than this, only the pin selected has room for its number.
        private static var room: CGFloat { 17 }

        /// - Parameters:
        ///   - selected: the pin whose name stands on white.
        ///   - note: what a plate is, once the names don't say; left out at the largest text sizes.
        ///   - onSelect: a tap on a name, with its pin's id.
        public init(
            _ pins: [Pin], light: TrailLight, selected: String? = nil, groups: [Group] = [], note: String? = nil,
            onSelect: ((String) -> Void)? = nil
        ) {
            self.pins = pins
            self.light = light
            self.selected = selected
            self.groups = groups
            self.note = note
            self.onSelect = onSelect
        }

        private var column: CGFloat { PlatePinsShape(width: width, height: 0, pins: pins).column }

        public var body: some View {
            VStack(spacing: Space.s1) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(pins) { pin in
                        name(pin)
                            .frame(maxWidth: .infinity)
                            .padding(.leading, pin.startsGroup && pin.id != pins.first?.id ? PlatePinsShape.gap : 0)
                    }
                }
                if !groups.isEmpty { groupNames }
                if let note, !typeSize.isAccessibilitySize {
                    Text(verbatim: note).font(.topsetFootnote).foregroundStyle(light.groundInk)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, Space.s2)
                }
            }
            .padding(.horizontal, PlatePinsShape.margin)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                width = $0
            }
            .cue(.selection, trigger: selected)
        }

        private var groupNames: some View {
            HStack(spacing: PlatePinsShape.gap) {
                ForEach(Array(groups.enumerated()), id: \.offset) { _, group in
                    Text(verbatim: group.name)
                        .font(.topsetFootnote.weight(group.isOn ? .bold : .medium))
                        .foregroundStyle(group.isOn ? .white : light.groundInk)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .inFixedShape()
                        .frame(width: column * CGFloat(group.pins))
                }
            }
            .accessibilityHidden(true)
        }

        @ViewBuilder
        private func name(_ pin: Pin) -> some View {
            if let onSelect {
                Button {
                    onSelect(pin.id)
                } label: {
                    words(pin).frame(maxWidth: .infinity, minHeight: 32).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: pin.spoken))
                .accessibilityAddTraits(pin.id == selected ? .isSelected : [])
            } else {
                words(pin)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: pin.spoken))
            }
        }

        private func words(_ pin: Pin) -> some View {
            let isOn = pin.id == selected
            let hasRoom = isOn || column == 0 || column >= Self.room
            return VStack(spacing: 0) {
                Text(verbatim: pin.label)
                    .font(.topsetFootnote.weight(isOn ? .bold : .semibold))
                    .monospacedDigit()
                    .foregroundStyle(isOn ? Color.black : .white)
                    .fixedSize(horizontal: isOn, vertical: false)
                    .padding(.horizontal, isOn ? 6 : 0)
                    .frame(minWidth: isOn ? 24 : 0, minHeight: 24)
                    .background(isOn ? Color.white : .clear, in: .capsule)
                    .opacity(hasRoom ? 1 : 0)
                if let detail = pin.detail {
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(light.groundInk)
                }
            }
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 1)
            .inFixedShape()
        }
    }
}
