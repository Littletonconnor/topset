import SwiftUI

/// A row that picks one of a few from a menu. A tap anywhere on the row opens it, not only one on the value.
public struct PageMenu<Value: Hashable, Options: View>: View {
    private let title: LocalizedStringKey
    private let value: String
    @Binding private var selection: Value
    private let options: Options

    public init(
        _ title: LocalizedStringKey, value: String, selection: Binding<Value>, @ViewBuilder options: () -> Options
    ) {
        self.title = title
        self.value = value
        _selection = selection
        self.options = options()
    }

    public var body: some View {
        Menu {
            Picker(title, selection: $selection) { options }
        } label: {
            LabeledContent {
                HStack(spacing: Space.s1) {
                    Text(verbatim: value)
                    Image(systemName: "chevron.up.chevron.down").font(.topsetFootnote).accessibilityHidden(true)
                }
            } label: {
                Text(title)
            }
            .frame(minHeight: 28)
            .contentShape(.rect)
        }
    }
}
