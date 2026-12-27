import SwiftSyntax

extension VariableDeclSyntax {
    /// The property's name when it is one stored `var` of an instance; nil for a computed, static or constant one.
    var storedName: String? {
        guard bindingSpecifier.tokenKind == .keyword(.var), bindings.count == 1, let binding = bindings.first,
            let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text,
            !modifiers.contains(where: { ["static", "class", "lazy"].contains($0.name.text) })
        else { return nil }
        guard let accessors = binding.accessorBlock?.accessors else { return name }
        guard case .accessors(let list) = accessors else { return nil }
        return list.contains { ["get", "set", "_read"].contains($0.accessorSpecifier.text) } ? nil : name
    }

    func attribute(named name: String) -> AttributeSyntax? {
        attributes.lazy.compactMap { $0.as(AttributeSyntax.self) }
            .first { $0.attributeName.trimmedDescription.split(separator: ".").last.map(String.init) == name }
    }
}

extension DeclGroupSyntax {
    /// "public " when the type is public, so what a macro adds is as visible as the type.
    var accessPrefix: String {
        modifiers.contains { ["public", "open"].contains($0.name.text) } ? "public " : ""
    }

    var typeName: String {
        (self as? any NamedDeclSyntax)?.name.text ?? "Self"
    }
}
