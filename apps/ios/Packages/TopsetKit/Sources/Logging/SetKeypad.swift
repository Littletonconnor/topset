import DesignSystem
import Store
import SwiftUI
import Training

/// The keypad that types into a set's row, docked under the page like
/// Apple's number pad. A bar on top: ⌃ and ⌄ to the previous and next
/// number, Log across the middle, and the keyboard-down key that puts the
/// pad away. Under it the digits, or on RPE five big keys, 6 to 10, at the
/// same height so nothing jumps. Drawn by Topset rather than the system
/// keyboard so it shows on the next frame and RPE swaps in without the
/// keyboard dropping. On a barbell lift a line over the bar says what goes
/// on each side of the bar for the weight being typed. The keyboard-down key, a swipe down anywhere on the
/// pad, a tap on the page or a scroll put it away; what was typed stays.
struct SetKeypad: View {
    struct Actions {
        let key: (SetEntry.Key) -> Void
        /// A tap on an RPE key: picks it, or clears it when already picked. On
        /// a logged set it also saves and puts the pad away.
        let pick: (Double) -> Void
        let move: (SetEntry.Field) -> Void
        let log: () -> Void
        let close: () -> Void
    }

    let typing: SetTyping
    /// The set's label, "2" or "W", for VoiceOver's "Log set 2".
    let label: String
    /// Barbell lifts only: the plates for the weight typed, "Each side of a
    /// 45 lb bar: 45 + 25", or nil while it is blank, can't be made or another
    /// number is being typed. The line keeps its place so the keys never jump.
    let plates: Plates?
    /// The running rest, shown over the bar while rating a set, so the pad
    /// never hides how long is left.
    var restEndsAt: Date?
    let actions: Actions

    @Environment(\.effortScale) var effort
    @State private var taps = 0

    static let keyHeight: CGFloat = 56
    static let gap: CGFloat = 7
    /// Two RPE rows fill the same height as four rows of digits.
    static let rpeKeyHeight: CGFloat = (keyHeight * 4 + gap * 3 - gap) / 2

    var body: some View {
        VStack(spacing: Space.s2 + 2) {
            topLine
            bar
            if typing.field == .rpe { rpeKeys } else { digits }
        }
        .padding(.horizontal, 6)
        .padding(.top, Space.s2 + 2)
        .padding(.bottom, Space.s1)
        .frame(maxWidth: .infinity)
        .background(Palette.surface2, in: .rect(topLeadingRadius: Radius.dock, topTrailingRadius: Radius.dock))
        .background(alignment: .bottom) {
            // Fills under the home indicator, where the rounded panel stops.
            Palette.surface2.frame(height: 60).offset(y: 60).ignoresSafeArea()
        }
        // Simultaneous, so a swipe down that starts on a key puts the pad away too.
        .simultaneousGesture(
            DragGesture(minimumDistance: 20).onEnded { value in
                if Self.closes(value.translation) { actions.close() }
            }
        )
        // Fixed keys, like the Phone app's: past this size the digits no longer fit.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .cue(.lightTap, trigger: taps)
        .motion(.tap, value: typing.field == .rpe)
    }

    /// True for a swipe that runs more down than sideways, at least 40 pt.
    static func closes(_ translation: CGSize) -> Bool {
        translation.height > 40 && translation.height > abs(translation.width)
    }

    /// ⌃ ⌄ in one capsule, Log across the middle, then the keyboard-down key.
    private var bar: some View {
        HStack(spacing: Space.s2 + 2) {
            HStack(spacing: 0) {
                arrow("chevron.up", to: typing.previous, label: "Previous")
                arrow("chevron.down", to: typing.next, label: "Next")
            }
            .background(Palette.fillControl, in: .capsule)
            Button {
                taps += 1
                actions.log()
            } label: {
                Label(typing.set.isLogged ? LocalizedStringKey("Save") : "Log", systemImage: "checkmark")
                    .labelStyle(.titleOnly)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Palette.accent, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .disabled(!typing.canLog)
            .opacity(typing.canLog ? 1 : 0.5)
            .accessibilityLabel(Text(typing.set.isLogged ? "Save set \(label)" : "Log set \(label)"))
            done
        }
        .padding(.horizontal, Space.s1)
    }

    /// Apple's keyboard-down key: puts the pad away, keeping what was typed.
    private var done: some View {
        Button {
            actions.close()
        } label: {
            Image(systemName: "keyboard.chevron.compact.down")
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.ink)
                .frame(width: 50, height: 50).inFixedShape()
                .background(Palette.fillControl, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Hide keypad"))
    }

    private func arrow(_ systemImage: String, to field: SetEntry.Field?, label: LocalizedStringKey) -> some View {
        Button {
            if let field { actions.move(field) }
        } label: {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(field == nil ? Palette.ink3 : Palette.ink)
                .frame(width: 50, height: 50).inFixedShape()
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(field == nil)
        .accessibilityLabel(Text(label))
    }

    /// 1 to 9, then the point where the number takes one, 0 and delete.
    private var digits: some View {
        Grid(horizontalSpacing: Self.gap, verticalSpacing: Self.gap) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(1...3, id: \.self) { column in
                        let digit = row * 3 + column
                        key(.digit(digit), letters: Self.letters[digit]) { Text(verbatim: "\(digit)") }
                    }
                }
            }
            GridRow {
                if typing.entry.allowsPoint {
                    key(.point, plain: true) { Text(verbatim: ".") }
                        .accessibilityLabel("Point")
                } else {
                    Color.clear.frame(height: Self.keyHeight)
                }
                key(.digit(0)) { Text(verbatim: "0") }
                key(.delete, plain: true) { Image(systemName: "delete.left").font(.title3) }
                    .buttonRepeatBehavior(.enabled)
                    .accessibilityLabel("Delete")
            }
        }
    }

    private func key(
        _ key: SetEntry.Key, letters: String? = nil, plain: Bool = false, @ViewBuilder label: () -> some View
    ) -> some View {
        Button {
            taps += 1
            actions.key(key)
        } label: {
            VStack(spacing: 0) {
                label().font(.topsetKey)
                if let letters {
                    Text(verbatim: letters).font(.topsetKeyLetters).tracking(2)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, minHeight: Self.keyHeight, maxHeight: Self.keyHeight)
            .background(plain ? Color.clear : Palette.surface1, in: .rect(cornerRadius: Radius.sm))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

extension SetKeypad {
    /// 6 7 8 / 9 10 and delete: one tap picks, the picked key in blue. The
    /// plan's target keys wear a blue ring, so the aim shows where you pick.
    private var rpeKeys: some View {
        Grid(horizontalSpacing: Self.gap, verticalSpacing: Self.gap) {
            GridRow {
                ForEach([6.0, 7, 8], id: \.self) { rpeKey($0) }
            }
            GridRow {
                ForEach([9.0, 10], id: \.self) { rpeKey($0) }
                key(.delete, plain: true) { Image(systemName: "delete.left").font(.title3) }
                    .frame(height: Self.rpeKeyHeight)
                    .accessibilityLabel(Text("Clear \(effort.title)"))
            }
        }
    }

    private func rpeKey(_ value: Double) -> some View {
        let on = typing.entry.rpe == value
        let aim = !on && Self.isTarget(value, typing.set.exercise?.rpeRange)
        return Button {
            taps += 1
            actions.pick(value)
        } label: {
            VStack(spacing: 2) {
                Text(verbatim: effort.value(value)).font(.topsetRPEKey).monospacedDigit()
                // What the number means, so nobody has to know the RPE scale.
                Text(verbatim: effort.keyLabel(value)).font(.topsetFootnote)
                    .foregroundStyle(on ? Palette.onAccent : Palette.ink2)
            }
            .foregroundStyle(on ? Palette.onAccent : Palette.ink)
            .frame(maxWidth: .infinity, minHeight: Self.rpeKeyHeight, maxHeight: Self.rpeKeyHeight)
            .background(on ? Palette.accent : Palette.surface1, in: .rect(cornerRadius: Radius.sm))
            .overlay {
                if aim { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Palette.accentText, lineWidth: 1.5) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: spoken(value) + (aim ? String(localized: ", target") : "")))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// "RPE 8, 2 left", or "2 reps left".
    private func spoken(_ value: Double) -> String {
        effort == .rpe
            ? "\(effort.rated(value)), \(effort.keyLabel(value))" : "\(effort.value(value)) \(effort.keyLabel(value))"
    }

    /// True when the plan's RPE target covers `value`: 8 for "8", 7 and 8 for "7–8".
    static func isTarget(_ value: Double, _ target: Bounds?) -> Bool {
        guard let target else { return false }
        return (target.min...target.max).contains(value)
    }

    /// The letters under each digit, as on Apple's number pad.
    static let letters: [Int: String] = [
        2: "ABC", 3: "DEF", 4: "GHI", 5: "JKL", 6: "MNO", 7: "PQRS", 8: "TUV", 9: "WXYZ",
    ]
}
