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
        Notice(
            .info, systemImage: "doc.on.doc", title: Text(verbatim: "Copied from \(source.name)"),
            detail: Text(verbatim: source.detail))
    }
}
