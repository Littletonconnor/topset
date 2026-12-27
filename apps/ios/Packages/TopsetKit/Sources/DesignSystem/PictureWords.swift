import SwiftUI

/// The words on a `PictureCard`: what it is about, its one number, and one
/// line on what the number means.
public struct PictureWords: View {
    /// A number and the words that belong to it, set smaller: "182.4" and "lb".
    public struct Figure: Equatable, Sendable {
        let value: String
        let unit: String?
        let isTight: Bool

        /// - Parameter isTight: the unit is a letter against the number: "7h".
        public init(_ value: String, _ unit: String? = nil, isTight: Bool = false) {
            self.value = value
            self.unit = unit
            self.isTight = isTight
        }
    }

    private let label: String
    private let figures: [Figure]
    private let detail: String?
    private let corner: String?
    private let isNews: Bool
    private let isUp: Bool

    @Environment(\.pictureInk) private var ink
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .title) private var scale: CGFloat = 1

    /// - Parameters:
    ///   - corner: when the number is from, across from the label.
    ///   - isNews: the label is news of the day, on gold.
    ///   - isUp: the detail is a gain, in green with an arrow.
    public init(
        _ label: String, _ figures: [Figure], detail: String? = nil, corner: String? = nil, isNews: Bool = false,
        isUp: Bool = false
    ) {
        self.label = label
        self.figures = figures
        self.detail = detail
        self.corner = corner
        self.isNews = isNews
        self.isUp = isUp
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if isNews { NewBestMark(.pill(label)) } else { top }
            if !figures.isEmpty {
                Text(number).foregroundStyle(ink ?? Palette.ink)
                    .maxLines(2).minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.7)
            }
            if let detail { line(detail) }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var top: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
            Text(verbatim: label).font(.topsetFootnote.weight(.semibold))
            if let corner {
                Spacer(minLength: 0)
                Text(verbatim: corner).font(.topsetFootnote)
            }
        }
        .foregroundStyle(ink ?? Palette.ink2)
    }

    @ViewBuilder
    private func line(_ detail: String) -> some View {
        if isUp {
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Image(systemName: "arrow.up.right").font(.topsetLabel).accessibilityHidden(true)
                Text(verbatim: detail)
            }
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(ink ?? Palette.statusUp)
        } else {
            Text(verbatim: detail).font(.system(.subheadline, weight: .medium)).foregroundStyle(ink ?? Palette.ink2)
        }
    }

    /// One text, so a long one wraps as words do.
    private var number: AttributedString {
        let style = NumberStyle.md
        return figures.enumerated().reduce(into: AttributedString()) { line, entry in
            var value = AttributedString((entry.offset == 0 ? "" : " ") + entry.element.value)
            value.font = Font.system(size: style.size * scale, weight: style.weight).monospacedDigit()
            line += value
            guard let words = entry.element.unit else { return }
            var unit = AttributedString((entry.element.isTight ? "" : " ") + words)
            unit.font = Font.system(size: NumberStyle.sm.size * scale, weight: NumberStyle.sm.weight)
            line += unit
        }
    }
}

/// The words on a `PictureCard` before it has a number: what will show there,
/// and the button that starts it.
public struct PictureAsk: View {
    private let sentence: String
    private let button: String?
    private let action: () -> Void

    @Environment(\.pictureInk) private var ink

    public init(_ sentence: String, button: String? = nil, action: @escaping () -> Void = {}) {
        self.sentence = sentence
        self.button = button
        self.action = action
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: sentence).font(.topsetHeadline).foregroundStyle(ink ?? Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let button {
                if ink == nil {
                    Button(button, action: action).buttonStyle(.pillProminent)
                } else {
                    Button(button, action: action).buttonStyle(.pillOnPicture)
                }
            }
        }
        .multilineTextAlignment(.leading)
    }
}
