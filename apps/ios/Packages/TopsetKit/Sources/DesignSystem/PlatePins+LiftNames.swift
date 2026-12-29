import SwiftUI

extension PlatePins {
    /// The lift under each pin, in whole words on two lines at most and all in one size, then what a plate stands for.
    /// It is as tall for "Row" as for "Leg Press", so the page under it never moves when the lifts are read.
    public struct LiftNames: View {
        private let pins: [Pin]
        private let light: TrailLight
        private let note: String?
        private let onSelect: (String) -> Void

        @Environment(\.dynamicTypeSize) private var typeSize
        @ScaledMetric(relativeTo: .footnote) private var size: CGFloat = 13

        /// - Parameters:
        ///   - pins: empty until the lifts are read, when the names only keep their place.
        ///   - note: what a plate is; left out at the largest text sizes.
        ///   - onSelect: a tap on a name, with its pin's id.
        public init(_ pins: [Pin], light: TrailLight, note: String?, onSelect: @escaping (String) -> Void) {
            self.pins = pins
            self.light = light
            self.note = note
            self.onSelect = onSelect
        }

        public var body: some View {
            // The footnote at the largest standard text size: past that these words stop growing with their pins.
            let size = min(size, 19)
            return VStack(spacing: Space.s1) {
                // The largest size every name fits at, so no name is smaller than the one beside it.
                ViewThatFits(in: .horizontal) {
                    names(size)
                    names(size * 0.92)
                    names(size * 0.84)
                    names(size * 0.76)
                    names(size * 0.68)
                }
                if let note, !typeSize.isAccessibilitySize {
                    Text(verbatim: note).font(.topsetFootnote).foregroundStyle(light.groundInk)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, Space.s2)
                }
            }
            .padding(.horizontal, PlatePinsShape.margin)
        }

        private func names(_ size: CGFloat) -> some View {
            EvenColumns {
                if pins.isEmpty { words(" ", size: size).accessibilityHidden(true) }
                ForEach(pins) { pin in
                    Button {
                        onSelect(pin.id)
                    } label: {
                        words(pin.label, size: size)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: pin.spoken))
                }
            }
        }

        private func words(_ label: String, size: CGFloat) -> some View {
            let lines = Self.lines(label)
            return VStack(spacing: 0) {
                Text(verbatim: lines.first)
                Text(verbatim: lines.second)
            }
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(.white)
            // For a word longer than any size above has room for, such as one a lifter made up.
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity, minHeight: 32)
            .contentShape(.rect)
        }

        /// A name on two lines, broken between words where the longer line is shortest. One word leaves the second
        /// line empty, at its full height.
        nonisolated static func lines(_ label: String) -> (first: String, second: String) {
            let words = label.split(separator: " ")
            guard words.count > 1 else { return (label, " ") }
            let splits = (1..<words.count).map {
                (first: words[..<$0].joined(separator: " "), second: words[$0...].joined(separator: " "))
            }
            return splits.min { max($0.first.count, $0.second.count) < max($1.first.count, $1.second.count) }
                ?? (label, " ")
        }
    }
}

#Preview {
    PlatePins.LiftNames(
        ["Curl", "Preacher Curl", "Overhead", "Cable Row", "Hip Abduction"].map {
            .init(id: $0, label: $0, done: 1, spoken: $0)
        }, light: .day, note: "Gold is what you’ve added."
    ) { _ in }
    .padding(.vertical, Space.s3)
    .background(TrailLight.day.ground)
}
