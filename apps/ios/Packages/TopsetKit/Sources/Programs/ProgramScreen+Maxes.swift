import DesignSystem
import Store
import SwiftUI

/// The maxes a running program takes its percents from, each a tap to change.
extension ProgramScreen {
    @ViewBuilder var maxesSection: some View {
        if program.isInUse, let plan = program.current?.plan, !plan.percentLifts.isEmpty {
            TitledSection("Your maxes") {
                VStack(spacing: 0) {
                    ForEach(plan.percentLifts, id: \.self) { lift in
                        if lift != plan.percentLifts.first {
                            Divider().padding(.leading, Space.s4 + 40 + Space.s3)
                        }
                        MaxRow(plan: plan, exerciseID: lift, week: currentWeek ?? 1) {
                            ProgramBook(context: context).setMax($0, of: lift, in: program)
                        }
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s2)
                    }
                }
                .cardSurface()
            }
        }
    }
}
