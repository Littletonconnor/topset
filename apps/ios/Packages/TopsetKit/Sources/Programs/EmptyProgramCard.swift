import DesignSystem
import SwiftUI

/// Nothing running or starting: a few questions lead to a program, and a workout
/// can start without one. The other ways to a program are in the + menu. At
/// the largest text sizes the picture goes, so both buttons fit.
struct EmptyProgramCard: View {
    let onFind: () -> Void
    /// Nil while a workout is on.
    let onEmpty: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !typeSize.isAccessibilitySize {
                LiftScene("back-squat", light: TrailLight(at: .now), across: 0.6).frame(height: 132)
            }
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Get a program that fits").font(.topsetTitle3).foregroundStyle(Palette.ink)
                    Text("A few questions, then every lift, set and rep.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                CardButton("Find my program", action: onFind)
                if let onEmpty { CardButton("Empty workout", .tinted, systemImage: "plus", action: onEmpty) }
            }
            .padding(Space.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
