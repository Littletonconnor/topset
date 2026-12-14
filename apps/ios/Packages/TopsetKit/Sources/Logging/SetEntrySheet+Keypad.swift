import DesignSystem
import Store
import SwiftUI
import Training

/// The keypad half of the set sheet: chips, digits with delete, Next and
/// Log beside them, and the five RPE keys that replace the digits on RPE.
extension SetEntrySheet {
    @ViewBuilder
    var chips: some View {
        let shortcuts = shortcuts
        if shortcuts.count > 1 {
            HStack(spacing: Space.s1 + 2) {
                ForEach(shortcuts, id: \.self) { shortcut in
                    Button {
                        taps += 1
                        entry.set(shortcut.value)
                    } label: {
                        HStack(spacing: 4) {
                            Text(verbatim: loadText(shortcut.value)).font(.system(.subheadline, weight: .semibold))
                            if let note = shortcut.note {
                                Text(verbatim: note).font(.caption).foregroundStyle(Palette.ink2)
                            }
                        }
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(Palette.ink)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    var shortcuts: [Shortcut] {
        switch entry.field {
        case .weight:
            guard loadsWeight else { return [] }
            return Self.weightShortcuts(
                planned: planned,
                lastTime: context.lastTime?.loadLb,
                previous: context.previous.map { (label: $0.label, loadLb: $0.loadLb) },
                loading: context.set.exercise.flatMap { Catalog.exercise($0.exerciseID) }?.loadingType)
        case .reps:
            return timed ? [] : Self.repShortcuts(range: context.set.exercise?.repRange)
        case .rpe:
            return []
        }
    }

    /// Digits on the left; delete, Next and Log down the right, Log two keys tall.
    var keypad: some View {
        let key: CGFloat = 54
        let gap = Space.s1 + 2
        return HStack(alignment: .top, spacing: gap) {
            NumberPad(allowsPoint: entry.field == .weight, keyHeight: key) {
                taps += 1
                if case .clear = $0 { entry.clear() } else if let key = $0.entryKey { entry.press(key) }
            }
            VStack(spacing: gap) {
                padKey(height: key, background: .clear) {
                    taps += 1
                    entry.press(.delete)
                } label: {
                    Image(glyph: "delete.left").font(.title3).foregroundStyle(Palette.ink2)
                }
                .buttonRepeatBehavior(.enabled)
                .accessibilityLabel("Delete")
                nextKey(height: key)
                padKey(height: key * 2 + gap, background: Palette.accent, action: commit) {
                    VStack(spacing: 2) {
                        Text(verbatim: logTitle).font(.system(.body, weight: .bold))
                        Text(verbatim: figure).font(.footnote.weight(.semibold)).monospacedDigit()
                            .foregroundStyle(Palette.onAccent.opacity(0.85))
                    }
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.onAccent)
                    .minimumScaleFactor(0.7)
                }
                .disabled(!canLog)
                .opacity(canLog ? 1 : 0.5)
            }
            .frame(width: 96)
        }
    }

    /// Moves to the next field and names it under "Next".
    func nextKey(height: CGFloat) -> some View {
        padKey(height: height, background: Palette.fillControl) {
            if let next = SetEntry.next(after: entry.field, asksRPE: context.asksRPE) { entry.focus(next) }
        } label: {
            VStack(spacing: 2) {
                Text("Next").font(.system(.body, weight: .semibold))
                if let next = SetEntry.next(after: entry.field, asksRPE: context.asksRPE) {
                    Text(name(of: next)).font(.caption).foregroundStyle(Palette.ink2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(Palette.ink)
        }
        .disabled(SetEntry.next(after: entry.field, asksRPE: context.asksRPE) == nil)
    }

    var rpeKeys: some View {
        HStack(spacing: Space.s1 + 2) {
            ForEach(RPE.values, id: \.self) { value in
                let on = entry.rpe == value
                Button {
                    taps += 1
                    entry.pick(rpe: value)
                } label: {
                    VStack(spacing: 4) {
                        Text(verbatim: decimalText(value)).font(.system(.title, weight: .semibold)).monospacedDigit()
                        Text(verbatim: RPE.reserveLabel(value))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(on ? Palette.onAccent.opacity(0.85) : Palette.ink2)
                            .lineLimit(2).minimumScaleFactor(0.8)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(on ? Palette.onAccent : Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: 92)
                    .background(on ? Palette.accent : Palette.surface1, in: .rect(cornerRadius: Radius.md))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("RPE \(decimalText(value)), \(RPE.reserveLabel(value))")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    func padKey(
        height: CGFloat, background: Color, action: @escaping () -> Void, @ViewBuilder label: () -> some View
    ) -> some View {
        Button(action: action) {
            label()
                .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
                .background(background, in: .rect(cornerRadius: Radius.sm))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    func capsule(_ label: some View, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label
                .font(.system(.body, weight: .semibold)).monospacedDigit()
                .foregroundStyle(prominent ? Palette.onAccent : Palette.ink)
                .frame(maxWidth: .infinity, minHeight: HitTarget.gym)
                .background(prominent ? Palette.accent : Palette.fillControl, in: .capsule)
        }
        .buttonStyle(.plain)
    }
}
