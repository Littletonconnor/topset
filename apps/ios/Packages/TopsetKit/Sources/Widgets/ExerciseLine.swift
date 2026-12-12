import Activities
import DesignSystem
import SwiftUI

/// One exercise on Next workout: its drawing, its name and its target.
/// The exercise of the next set is ringed and its line is in volt.
struct ExerciseLine: View {
    let id: String
    let name: String
    let detail: String
    var current = false
    var size: CGFloat = 32

    var body: some View {
        HStack(spacing: Space.s2) {
            ExerciseIcon(id, size: size, style: current ? .current : .plain)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: name)
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                Text(verbatim: detail)
                    .font(.topsetMicro)
                    .foregroundStyle(current ? Palette.accentText : Palette.ink2)
            }
            .lineLimit(1)
        }
    }
}
