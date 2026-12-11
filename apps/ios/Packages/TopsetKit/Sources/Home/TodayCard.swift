import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Today's planned day: its name, size and first exercises.
struct TodayCard: View {
    let day: ProgramDay
    let program: Program

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s2) {
                SectionLabel(verbatim: "Today · \(program.name)")
                Text(verbatim: day.name).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(verbatim: PlanText.summary(day, defaultRest: { Catalog.defaultRest($0) }))
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                HStack(spacing: Space.s1) {
                    ForEach(day.prescriptions.prefix(6)) { prescription in
                        ExerciseIcon(prescription.exerciseID, size: 32)
                    }
                }
                .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A draft from an AI, waiting for a decision.
struct DraftCard: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        Button(action: onReview) {
            HStack(spacing: Space.s3) {
                Image(systemName: "sparkles").foregroundStyle(Palette.accentText)
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        verbatim: "\(proposal.authorName) sent a \(proposal.kind == .newProgram ? "program" : "change")"
                    )
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: proposal.title).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
                }
                Spacer(minLength: Space.s2)
                Text("Review").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
            }
            .padding(Space.s4)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
