@_exported import Observation

@attached(member, names: arbitrary)
@attached(memberAttribute)
@attached(extension, conformances: PersistentModel, Observable, Sendable)
public macro Model() = #externalMacro(module: "StandInMacros", type: "ModelMacro")

@attached(accessor, names: named(init), named(get), named(set))
@attached(peer, names: prefixed(_))
public macro _Persisted() = #externalMacro(module: "StandInMacros", type: "PersistedMacro")

@attached(member, names: named(modelExecutor), named(modelContainer), named(init))
@attached(extension, conformances: ModelActor)
public macro ModelActor() = #externalMacro(module: "StandInMacros", type: "ModelActorMacro")

@attached(peer)
public macro Attribute(_ options: Schema.Attribute.Option..., originalName: String? = nil) =
    #externalMacro(module: "StandInMacros", type: "MarkerMacro")

@attached(peer)
public macro Relationship(
    _ options: Schema.Relationship.Option..., deleteRule: Schema.Relationship.DeleteRule = .nullify,
    minimumModelCount: Int? = 0, maximumModelCount: Int? = 0, originalName: String? = nil,
    inverse: AnyKeyPath? = nil
) = #externalMacro(module: "StandInMacros", type: "MarkerMacro")

@attached(peer)
public macro Transient() = #externalMacro(module: "StandInMacros", type: "MarkerMacro")
