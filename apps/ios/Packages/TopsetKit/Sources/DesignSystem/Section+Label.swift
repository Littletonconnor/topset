import SwiftUI

extension Section where Parent == SectionLabel, Content: View, Footer == EmptyView {
    /// A form section under Topset's small uppercase label, as on the canvas,
    /// in place of the system's sentence-case header.
    public init(label: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(content: content, header: { SectionLabel(label) })
    }
}

extension Section where Parent == SectionLabel, Content: View, Footer: View {
    /// A labelled form section with a footer under it.
    public init(label: LocalizedStringKey, @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.init(content: content, header: { SectionLabel(label) }, footer: footer)
    }
}
