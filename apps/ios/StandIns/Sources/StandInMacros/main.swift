// The macro plugin, as the compiler starts it: Apple's macros, near enough to compile and run the app's code.
// SwiftPM's own CompilerPlugin needs swift-syntax built from source; the toolchain already holds this much of it.
@_spi(PluginMessage) import SwiftCompilerPluginMessageHandling
import SwiftSyntaxMacros

struct StandInMacros: PluginProvider {
    static let macros: [String: any Macro.Type] = [
        "ModelMacro": ModelMacro.self, "PersistedMacro": PersistedMacro.self, "ModelActorMacro": ModelActorMacro.self,
        "EntryMacro": EntryMacro.self, "PreviewMacro": PreviewMacro.self, "MarkerMacro": MarkerMacro.self,
        "QueryMacro": QueryMacro.self,
    ]

    struct Unknown: Error, CustomStringConvertible {
        let description: String
    }

    func resolveMacro(moduleName: String, typeName: String) throws -> any Macro.Type {
        guard let macro = Self.macros[typeName] else { throw Unknown(description: "No stand-in macro \(typeName)") }
        return macro
    }
}

let listener = CompilerPluginMessageListener(
    connection: try StandardIOMessageConnection(), provider: StandInMacros())
try listener.main()
