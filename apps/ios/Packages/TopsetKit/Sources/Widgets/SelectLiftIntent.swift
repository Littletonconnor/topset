import AppIntents
import WidgetKit

/// Edit Widget for One lift: which lift it follows. Left empty, it follows
/// whichever lift is most trained at the time.
nonisolated struct SelectLiftIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose a lift"
    static let description = IntentDescription("The lift this widget follows.")

    @Parameter(title: "Lift")
    var lift: LiftEntity?

    init() {}
}
