import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// `@Model`: marks each stored property `@_Persisted`, adds the observation registrar and lists the relationships.
struct ModelMacro: MemberMacro, MemberAttributeMacro, ExtensionMacro {
    static func expansion(
        of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let relationships = declaration.memberBlock.members.compactMap { member -> String? in
            guard let variable = member.decl.as(VariableDeclSyntax.self), let name = variable.storedName,
                let relationship = variable.attribute(named: "Relationship"),
                let inverse = relationship.arguments?.as(LabeledExprListSyntax.self)?
                    .first(where: { $0.label?.text == "inverse" })
            else { return nil }
            return "SwiftData._inverse(\\Self.\(name), \(inverse.expression.trimmedDescription))"
        }
        let optionals = declaration.memberBlock.members.compactMap { member -> String? in
            guard let variable = member.decl.as(VariableDeclSyntax.self), let name = variable.storedName,
                variable.attribute(named: "Transient") == nil,
                variable.bindings.first?.typeAnnotation?.trimmedDescription.hasSuffix("?") == true
            else { return nil }
            return "SwiftData._leave(model, \\.\(name))"
        }
        return [
            """
            \(raw: declaration.accessPrefix)static func _$leave(_ model: \(raw: declaration.typeName)) {
                \(raw: optionals.joined(separator: "\n"))
            }
            """,
            "@SwiftData.Transient private let _$registrar = Observation.ObservationRegistrar()",
            """
            nonisolated func _$access(_ keyPath: KeyPath<\(raw: declaration.typeName), some Any>) {
                _$registrar.access(self, keyPath: keyPath)
            }
            """,
            """
            nonisolated func _$mutate<T>(_ keyPath: KeyPath<\(raw: declaration.typeName), some Any>, _ change: () -> T) -> T {
                SwiftData._ModelNotes.changed(self)
                return _$registrar.withMutation(of: self, keyPath: keyPath, change)
            }
            """,
            """
            \(raw: declaration.accessPrefix)static var _$inverses: [any SwiftData._InverseLink] {
                [\(raw: relationships.joined(separator: ", ").replacingOccurrences("Self.", with: "\(declaration.typeName)."))]
            }
            """,
        ]
    }

    static func expansion(
        of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax,
        providingAttributesFor member: some DeclSyntaxProtocol, in context: some MacroExpansionContext
    ) throws -> [AttributeSyntax] {
        guard let variable = member.as(VariableDeclSyntax.self), variable.storedName != nil,
            variable.attribute(named: "Transient") == nil
        else { return [] }
        return ["@SwiftData._Persisted"]
    }

    static func expansion(
        of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax,
        providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [ExtensionDeclSyntax] {
        [
            try ExtensionDeclSyntax(
                "nonisolated extension \(type.trimmed): SwiftData.PersistentModel, Observation.Observable {}"),
            try ExtensionDeclSyntax("@available(*, unavailable) nonisolated extension \(type.trimmed): Sendable {}"),
        ]
    }
}

/// `@_Persisted`: a model's property, observed, and kept in step with the other end of its relationship.
struct PersistedMacro: AccessorMacro, PeerMacro {
    static func expansion(
        of node: AttributeSyntax, providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        guard let name = declaration.as(VariableDeclSyntax.self)?.storedName else { return [] }
        return [
            "@storageRestrictions(initializes: _\(raw: name)) init(initialValue) { _\(raw: name) = initialValue }",
            "get { _$access(\\.\(raw: name)); return _\(raw: name) }",
            """
            set {
                let old = _\(raw: name)
                _$mutate(\\.\(raw: name)) { _\(raw: name) = newValue }
                SwiftData._relate(self, \\.\(raw: name), old, newValue)
            }
            """,
        ]
    }

    static func expansion(
        of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let variable = declaration.as(VariableDeclSyntax.self), let name = variable.storedName,
            let binding = variable.bindings.first
        else { return [] }
        let type = binding.typeAnnotation?.trimmedDescription ?? ""
        let value = binding.initializer?.trimmedDescription ?? (type.hasSuffix("?") ? "= nil" : "")
        return ["@SwiftData.Transient private var _\(raw: name)\(raw: type) \(raw: value)"]
    }
}

/// `@ModelActor`: the container, the executor and the initializer Apple's macro writes.
struct ModelActorMacro: MemberMacro, ExtensionMacro {
    static func expansion(
        of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let access = declaration.accessPrefix
        return [
            "\(raw: access)nonisolated let modelExecutor: any SwiftData.ModelExecutor",
            "\(raw: access)nonisolated let modelContainer: SwiftData.ModelContainer",
            """
            \(raw: access)init(modelContainer: SwiftData.ModelContainer) {
                let modelContext = SwiftData.ModelContext(modelContainer)
                self.modelExecutor = SwiftData.DefaultSerialModelExecutor(modelContext: modelContext)
                self.modelContainer = modelContainer
            }
            """,
        ]
    }

    static func expansion(
        of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax,
        providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [ExtensionDeclSyntax] {
        [try ExtensionDeclSyntax("extension \(type.trimmed): SwiftData.ModelActor {}")]
    }
}

extension String {
    fileprivate func replacingOccurrences(_ text: String, with other: String) -> String {
        split(separator: text, omittingEmptySubsequences: false).joined(separator: other)
    }
}
