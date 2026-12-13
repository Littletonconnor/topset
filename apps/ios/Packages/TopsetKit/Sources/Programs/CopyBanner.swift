import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// What a copy started from: the program's name and what came across.
struct CopySource: Equatable {
    let name: String
    let days: Int
    let exercises: Int

    init(_ program: Program) {
        name = program.name
        let plan = program.current?.plan
        days = plan?.days.count ?? 0
        exercises = plan?.days.reduce(0) { $0 + $1.prescriptions.count } ?? 0
    }

    /// "4 days, 19 exercises, sets and reps".
    var detail: String {
        let dayText = days == 1 ? "1 day" : "\(days) days"
        let exerciseText = exercises == 1 ? "1 exercise" : "\(exercises) exercises"
        return "\(dayText), \(exerciseText), sets and reps"
    }
}

/// "Copied from Upper/Lower" over what came across, on the builder's first step.
struct CopyBanner: View {
    let source: CopySource

    var body: some View {
        HStack(spacing: Space.s3) {
            RowIcon("doc.on.doc", prominent: true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "Copied from \(source.name)").font(.topsetCallout).foregroundStyle(Palette.ink)
                Text(verbatim: source.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(Space.s3)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .accessibilityElement(children: .combine)
    }
}
