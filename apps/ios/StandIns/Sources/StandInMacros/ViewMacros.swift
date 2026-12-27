import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// `@Entry`: an environment key made from the property's default value.
struct EntryMacro: AccessorMacro, PeerMacro {
    static func expansion(
        of node: AttributeSyntax, providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        guard let name = declaration.as(VariableDeclSyntax.self)?.storedName else { return [] }
        return ["get { self[__Key_\(raw: name).self] }", "set { self[__Key_\(raw: name).self] = newValue }"]
    }

    static func expansion(
        of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let variable = declaration.as(VariableDeclSyntax.self), let name = variable.storedName,
            let binding = variable.bindings.first
        else { return [] }
        let value = binding.initializer?.value.trimmedDescription ?? "nil"
        let type = binding.typeAnnotation?.trimmedDescription ?? ""
        let member = type.isEmpty ? "static let defaultValue = \(value)" : "static var defaultValue\(type) { \(value) }"
        return ["private struct __Key_\(raw: name): SwiftUI.EnvironmentKey { \(raw: member) }"]
    }
}

/// `#Preview`: a function holding the preview's body, so the compiler reads it.
struct PreviewMacro: DeclarationMacro {
    static func expansion(
        of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        // A widget's or Live Activity's preview is checked as the macro's arguments; it isn't a view.
        guard let body = node.trailingClosure, !node.arguments.contains(where: { $0.label?.text == "as" }) else {
            return []
        }
        let name = context.makeUniqueName("Preview")
        return [
            """
            @MainActor private enum \(name) {
                @SwiftUI.ViewBuilder static func body() -> some SwiftUI.View { \(body.statements) }
            }
            """
        ]
    }
}

/// An attribute another macro reads, which adds nothing itself: `@Attribute`, `@Relationship`, `@Previewable`.
struct MarkerMacro: PeerMacro {
    static func expansion(
        of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] { [] }
}

/// `@Query`: the property reads a stored `Query`, whose element comes from the property's `[Element]`.
struct QueryMacro: AccessorMacro, PeerMacro {
    static func expansion(
        of node: AttributeSyntax, providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        guard let name = declaration.as(VariableDeclSyntax.self)?.storedName else { return [] }
        return ["get { _\(raw: name).wrappedValue }"]
    }

    static func expansion(
        of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let variable = declaration.as(VariableDeclSyntax.self), let name = variable.storedName,
            let type = variable.bindings.first?.typeAnnotation?.type,
            let element = type.as(ArrayTypeSyntax.self)?.element
        else { return [] }
        let arguments = node.arguments?.trimmedDescription ?? ""
        return [
            """
            private var _\(raw: name): SwiftData.Query<\(element.trimmed), \(type.trimmed)> = SwiftData.Query(\(raw: arguments))
            """
        ]
    }
}
