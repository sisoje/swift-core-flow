import SwiftSyntax
import SwiftSyntaxMacros

/// `@FlowUp var handleUrl: (URL) async throws -> Void` — one line inside a
/// user-written `extension EnvironmentValues` declares an upward closure
/// flow. The anchor's accessor becomes the consumer entry: a genuine
/// closure calling every registered listener in order, built over the
/// hidden storage, and it keeps the declared type whole. Every generic
/// position takes the listener type instead, the declared type without
/// `@MainActor` (see `listenerType`). Peers: a key enum that is both the
/// `EnvironmentKey` and the per-name tag keying the preference channel
/// (hand-rolled — native
/// `@Entry` refuses to expand inside another macro's expansion buffer: its
/// container check cannot see the extension from there, verified
/// directly), the fileprivate settable entry holding the collector's
/// caller object, whose listeners the closure reads when it is called,
/// so a closure held longer than one pass still reaches the current
/// listeners, and a same-named `static` `_FlowUpID`
/// (legal — static and instance members may share a name) that `on` /
/// `accumulate` resolve through a metatype-rooted keypath, so one name
/// spells every call site.
///
/// The anchor's declared access level is copied onto the key enum and the
/// static — the static's return type names the key-as-tag, so exporting a
/// flow needs both public. The entry stays fileprivate regardless:
/// keypaths carry the access rights of where they were formed.
///
/// Required shape: a stored instance `var` with a function-type annotation
/// returning `Void` and no initial value — anything else THROWS, a compile
/// error at the attribute (the family-wide policy: a silently skipped
/// declaration could compile as a plain, unmanaged property).
public enum FlowUpMacro: AccessorMacro, PeerMacro {
    public static func expansion(
        of _: AttributeSyntax,
        providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        let anchor = try validated(declaration, in: context)
        let arguments = (0 ..< anchor.parameterCount).map { "a\($0)" }.joined(separator: ", ")
        let signature = arguments.isEmpty ? "" : " \(arguments) in"
        return [
            """
            get {
                let caller = self.\(raw: anchor.name)_closures
                return {\(raw: signature)
                    for wrapper in caller.wrappers {
                        for closure in wrapper.closures {
                            \(raw: anchor.effects)closure(\(raw: arguments))
                        }
                    }
                }
            }
            """,
        ]
    }

    public static func expansion(
        of _: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        // The accessor role reports the error; throwing here too would
        // duplicate it.
        guard let anchor = try? validated(declaration, in: context) else { return [] }
        let typeText = anchor.listenerType.trimmedDescription
        return [
            """
            \(raw: anchor.access)enum \(raw: anchor.name)_Key: EnvironmentKey {
                \(raw: anchor.access)static let defaultValue = _FlowUpCaller<\(raw: typeText)>()
            }
            """,
            """
            fileprivate var \(raw: anchor.name)_closures: _FlowUpCaller<\(raw: typeText)> {
                get {
                    self[\(raw: anchor.name)_Key.self]
                }
                set {
                    self[\(raw: anchor.name)_Key.self] = newValue
                }
            }
            """,
            """
            \(raw: anchor.access)static var \(raw: anchor.name): _FlowUpID<\(raw: anchor.name)_Key, \(raw: typeText)> {
                _FlowUpID(keyPath: \\.\(raw: anchor.name)_closures)
            }
            """,
        ]
    }

    private struct Anchor {
        let name: String
        let listenerType: TypeSyntax
        let parameterCount: Int
        let effects: String
        let access: String
    }

    /// The anchor's (name, listener type, arity, effects, access) — any
    /// other shape throws, a compile error at the attribute stating the
    /// required shape. The function type is found under any type
    /// attributes (`@MainActor (URL) -> Void`).
    private static func validated(
        _ declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> Anchor {
        guard let varDecl = declaration.as(VariableDeclSyntax.self),
              !isStatic(varDecl),
              varDecl.bindingSpecifier.tokenKind == .keyword(.var),
              varDecl.bindings.count == 1, let binding = varDecl.bindings.first,
              let pattern = binding.pattern.as(IdentifierPatternSyntax.self),
              binding.accessorBlock == nil,
              binding.initializer == nil,
              let annotation = binding.typeAnnotation?.type,
              let functionType = bareFunctionType(annotation)
        else {
            throw MacroExpansionErrorMessage(
                "@FlowUp requires a stored instance 'var' with a function-type annotation and no initial value."
            )
        }
        guard isVoid(functionType.returnClause.type) else {
            throw MacroExpansionErrorMessage(
                "@FlowUp requires a 'Void'-returning closure type: N listeners have no single combined result."
            )
        }
        if let extensionDecl = context.lexicalContext.first?.as(ExtensionDeclSyntax.self),
           extensionDecl.extendedType.as(IdentifierTypeSyntax.self)?.name.text
           != "EnvironmentValues"
        {
            throw MacroExpansionErrorMessage(
                "@FlowUp must be attached inside 'extension EnvironmentValues'."
            )
        }
        var effects = ""
        if functionType.effectSpecifiers?.throwsClause != nil {
            effects += "try "
        }
        if functionType.effectSpecifiers?.asyncSpecifier != nil {
            effects += "await "
        }
        let access =
            varDecl.modifiers.first { accessKeywords.contains($0.name.tokenKind) }
                .map { "\($0.trimmedDescription) " } ?? ""
        return Anchor(
            name: pattern.identifier.text,
            listenerType: listenerType(annotation),
            parameterCount: functionType.parameters.count,
            effects: effects,
            access: access
        )
    }

    /// The type of one listener, which every generic position takes: the
    /// declared type without `@MainActor`, and without a `@Sendable` beside
    /// it, which a main-actor function type already is. Any other type
    /// rides whole.
    ///
    /// `onFlow` takes the listener as a generic parameter, so a closure
    /// literal is typed as a plain function first and then converted. To a
    /// `@MainActor` type that conversion is the warning `converting
    /// non-Sendable function value to '@MainActor @Sendable (Int) -> ()'
    /// may introduce data races`, at every listener that does not spell
    /// `@MainActor` itself. A plain listener type has nothing to convert.
    /// The closure the caller reads keeps `@MainActor`, and `onFlow` is a
    /// `View` method, so a listener is still registered on the main actor
    /// and called there. Only the bare name `MainActor` is seen. No other
    /// global actor is dropped: its listeners would take the main actor
    /// from the `body` they are written in, and that actor's closure would
    /// call them off it.
    private static func listenerType(_ type: TypeSyntax) -> TypeSyntax {
        guard let attributed = type.as(AttributedTypeSyntax.self),
              attributed.attributes.contains(where: { attributeName($0) == "MainActor" })
        else {
            return type
        }
        let kept = attributed.attributes.filter {
            attributeName($0) != "MainActor" && attributeName($0) != "Sendable"
        }
        if kept.isEmpty, attributed.specifiers.isEmpty {
            return attributed.baseType
        }
        return TypeSyntax(attributed.with(\.attributes, kept))
    }

    private static func attributeName(_ element: AttributeListSyntax.Element) -> String? {
        element.as(AttributeSyntax.self)?.attributeName.as(IdentifierTypeSyntax.self)?.name.text
    }

    /// The function type under any type attributes; `nil` for anything
    /// that is not a function type.
    private static func bareFunctionType(_ type: TypeSyntax) -> FunctionTypeSyntax? {
        if let functionType = type.as(FunctionTypeSyntax.self) {
            return functionType
        }
        if let attributed = type.as(AttributedTypeSyntax.self) {
            return bareFunctionType(attributed.baseType)
        }
        return nil
    }

    private static func isVoid(_ type: TypeSyntax) -> Bool {
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            return identifier.name.text == "Void"
        }
        if let tuple = type.as(TupleTypeSyntax.self) {
            return tuple.elements.isEmpty
        }
        return false
    }

    private static let accessKeywords: [TokenKind] = [
        .keyword(.public), .keyword(.package), .keyword(.internal),
        .keyword(.fileprivate), .keyword(.private),
    ]
}
