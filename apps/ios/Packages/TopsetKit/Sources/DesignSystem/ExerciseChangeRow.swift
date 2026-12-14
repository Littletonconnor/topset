import SwiftUI

/// One exercise in a review: its drawing with a mark (+ added, − removed,
/// ⇄ swapped or changed), the name, and what it was struck through beside
/// what it becomes. A tag says whose change it is when a draft was edited.
public struct ExerciseChangeRow: View {
    public enum Kind: Hashable, Sendable {
        case added
        case removed
        case changed
    }

    private let kind: Kind
    private let exerciseID: String
    private let name: String
    private let before: String?
    private let after: String
    private let note: String?
    private let tag: String?
    private let tagIsYours: Bool

    public init(
        _ kind: Kind, exerciseID: String, name: String, before: String? = nil, after: String, note: String? = nil,
        tag: String? = nil, tagIsYours: Bool = false
    ) {
        self.kind = kind
        self.exerciseID = exerciseID
        self.name = name
        self.before = before
        self.after = after
        self.note = note
        self.tag = tag
        self.tagIsYours = tagIsYours
    }

    public var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(exerciseID, size: 44)
                .overlay(alignment: .bottomTrailing) { mark.offset(x: 5, y: 5) }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: name)
                        .font(.topsetCallout.weight(.semibold))
                        .strikethrough(kind == .removed, color: Palette.ink3)
                        .foregroundStyle(kind == .removed ? Palette.ink2 : Palette.ink)
                        .lineLimit(1)
                    if let tag {
                        Text(verbatim: tag)
                            .font(.topsetMicro).textCase(.uppercase).tracking(0.4)
                            .foregroundStyle(tagIsYours ? Palette.accentText : Palette.ink2)
                            .padding(.horizontal, 6).frame(minHeight: 18)
                            .background(Palette.fillControl, in: .rect(cornerRadius: 6))
                    }
                }
                HStack(spacing: 6) {
                    if let before {
                        Text(verbatim: before).strikethrough(color: Palette.ink3).foregroundStyle(Palette.ink2)
                            .accessibilityLabel(Text("Was \(before)"))
                        Image(glyph: "arrow.right").font(.caption2.weight(.bold)).foregroundStyle(Palette.ink3)
                            .accessibilityHidden(true)
                    }
                    Text(verbatim: after)
                        // A removed lift's prescription is struck through, as
                        // its old value is, rather than fainter than 4.5:1.
                        .strikethrough(kind == .removed, color: Palette.ink3)
                        .foregroundStyle(Palette.ink2)
                        .fontWeight(before == nil ? .medium : .semibold)
                }
                .font(.system(.subheadline, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                if let note {
                    Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 68)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "\(label), \(name)"))
    }

    private var label: String {
        switch kind {
        case .added: "Added"
        case .removed: "Removed"
        case .changed: "Changed"
        }
    }

    private var mark: some View {
        let symbol: String
        let fill: Color
        switch kind {
        case .added: (symbol, fill) = ("plus", Palette.ready)
        case .removed: (symbol, fill) = ("minus", Palette.alert)
        case .changed: (symbol, fill) = ("arrow.left.arrow.right", Palette.ink)
        }
        return Image(glyph: symbol)
            .font(.system(size: 10, weight: .heavy))
            .foregroundStyle(kind == .changed ? Palette.bg : .white)
            .frame(width: 22, height: 22)
            .background(fill, in: .circle)
            .overlay(Circle().stroke(Palette.surface1, lineWidth: 2.5))
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 0) {
        ExerciseChangeRow(.added, exerciseID: "t-bar-row", name: "T-Bar Row", after: "3 × 4–6 @ 8 · 2:30 rest")
        ExerciseChangeRow(
            .changed, exerciseID: "back-squat", name: "Back Squat", before: "4 × 4–6", after: "5 × 3–5 · 245",
            tag: "Claude")
        ExerciseChangeRow(
            .removed, exerciseID: "single-arm-dumbbell-row", name: "Single-Arm Dumbbell Row", after: "3 × 10–12",
            tag: "You", tagIsYours: true)
    }
    .cardSurface()
    .padding()
    .background(Palette.bg)
}
