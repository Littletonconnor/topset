import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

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

    private static let height: CGFloat = 190
    /// The picture's own room under the words.
    private static let picture: CGFloat = 124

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
        let trail = OwnTrail(minutes: week.minutes, target: target)
        let now = skyTime ?? .now
        let light = trail.light(at: now)
        return Button(action: onOpen) {
            HStack(alignment: .top, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: text.title).font(.topsetTitle2)
                    Text(verbatim: text.progress).font(.topsetCallout).monospacedDigit()
                    // The lifter, the flag and the plate, under the words however large they are.
                    Spacer(minLength: Self.picture)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Space.s2)
                Chevron(on: light).padding(.top, Space.s1)
            }
            .onSky(light)
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .frame(minHeight: Self.height, alignment: .top)
            .background { trail.run(at: now, kind: CardioMemory().choices.last) }
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens your trail")
    }

    private func words(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
            DottedText(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}
