import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Who sent it and when, the title, and its shape in a few chips.
struct ReviewHeader: View {
    let proposal: Proposal
    let record: ProposalRecord
    let before: ProgramSpec?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                Image(systemName: "sparkles")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
                    .frame(width: 36, height: 36)
                    .background(Palette.fillControl, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: sender).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: when).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            Text(verbatim: headline).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if !chips.isEmpty {
                HStack(spacing: Space.s2) {
                    ForEach(chips, id: \.self) { chip in
                        Text(verbatim: chip)
                            .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
                            .padding(.horizontal, Space.s3).frame(minHeight: 30)
                            .background(Palette.fillControl, in: .capsule)
                    }
                }
            }
        }
        .padding(.top, Space.s2)
    }

    /// "Claude sent a new program".
    private var sender: String {
        switch proposal.kind {
        case .newProgram: "\(proposal.authorName) sent a new program"
        case .programChange: "\(proposal.authorName) suggests a change"
        case .sessionAdjustment: "\(proposal.authorName) changed today's workout"
        }
    }

    /// "12 Dec at 7:42 · waiting for you".
    private var when: String {
        let time = proposal.createdAt.formatted(.dateTime.day().month(.abbreviated).hour().minute())
        return proposal.isPending() ? "\(time) · waiting for you" : time
    }

    private var headline: String {
        if case .newProgram(let spec) = record.payload { return spec.name }
        return record.title
    }

    private var chips: [String] {
        switch record.payload {
        case .newProgram(let spec):
            let deload = spec.deload.map { PlanText.weeks(from: $0.weeks.first ?? 0, to: $0.weeks.last ?? 0) }
            return [
                "\(spec.weeks) weeks", "\(spec.days.count) days a week", deload.map { "Deload \($0.lowercased())" },
            ]
            .compactMap { $0 }
        case .programChange:
            guard let before else { return [] }
            let to = record.diff.toVersion.map { "version \($0)" }
            return [before.name, to].compactMap { $0 }
        case .sessionAdjustment(let adjustment):
            return ["One workout only", adjustment.date]
        }
    }
}

/// The AI's reason, in its own words, set as a quote.
struct WhyCard: View {
    let reason: String
    let isNewProgram: Bool

    var body: some View {
        Text(verbatim: reason)
            .font(.topsetBody)
            .foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, Space.s4)
            .overlay(alignment: .leading) {
                Capsule().fill(Palette.accentText).frame(width: 3)
            }
            .accessibilityLabel(Text(isNewProgram ? "Why this plan: \(reason)" : "Why: \(reason)"))
    }
}

/// Why there are no buttons: the draft was decided or ran out.
struct StatusNote: View {
    let proposal: Proposal

    var body: some View {
        Label(text, systemImage: "info.circle")
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
    }

    private var text: LocalizedStringKey {
        switch proposal.status {
        case .accepted: "You accepted this. Undo it from Settings › Data › Change log."
        case .rejected: "You rejected this. Undo it from Settings › Data › Change log."
        case .superseded: "A newer draft from the same AI replaced this one."
        case .stale: "Your program changed since this was drafted."
        case .withdrawn: "The AI withdrew this draft."
        case .expired, .pending: "This draft expired."
        }
    }
}
