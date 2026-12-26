import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// A weekly cardio target on Train: a row that offers one, then the
/// lifter's own trail to it, which opens the whole trail.
struct CardioTargetSection: View {
    /// Changes when a workout is saved or the day turns, so the week is read again.
    let mark: Mark
    let onOpen: () -> Void

    struct Mark: Equatable {
        let workouts: Int
        let newest: String?
        let revs: Int
        let today: Date
    }

    @AppStorage(CardioTargetWeek.key) private var target = 0
    @State private var week = CardioTargetWeek()
    @State private var isSetting = false
    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if target > 0 { card } else { offer }
        }
        .onChange(of: mark, initial: true) { week = CardioTargetWeek.read(in: context) }
        .sheet(isPresented: $isSetting) { CardioTargetSheet(usual: week.usual) }
    }

    private var offer: some View {
        Button {
            isSetting = true
        } label: {
            HStack(spacing: Space.s3) {
                RowIcon("flag")
                words(String(localized: "Set a weekly target"), String(localized: "Every kind of cardio counts"))
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .cardSurface()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var card: some View {
        let text = CardioTargetText(week, target: target)
        return Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 0) {
                if !typeSize.isAccessibilitySize {
                    OwnTrail(minutes: week.minutes, target: target).strip(at: skyTime ?? .now).frame(height: 170)
                }
                HStack(spacing: Space.s3) {
                    words(text.title, text.progress)
                    Spacer(minLength: Space.s2)
                    Chevron()
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens your trail")
    }

    private func words(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}
