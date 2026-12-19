import CoreFlow
import SwiftUI
import Testing

extension EnvironmentValues {
    @FlowUp var flowPing: (Int) -> Void
    @FlowUp var flowSave: (String) async throws -> Void
    @FlowUp var flowRefresh: () -> Void
    @FlowUp public var flowShared: (Int) -> Void
    @FlowUp var flowMain: @MainActor (Int) -> Void
    @FlowUp var flowMainSave: @MainActor @Sendable (String) async throws -> Void
}

/// What a listener of a main-actor flow touches.
@MainActor
private final class FlowTarget {
    var value = 0

    func set(_ value: Int) {
        self.value = value
    }

    func save(_: String) async throws {}
}

/// Every spelling of a listener on a main-actor flow: a plain closure, one
/// that spells `@MainActor`, and a method. At file scope, since `@State`
/// cannot attach inside a local type.
private struct MainActorListeners: View {
    @State private var target = FlowTarget()

    var body: some View {
        Text(verbatim: "probe")
            .onFlow(\.flowMain) { target.set($0) }
            .onFlow(\.flowMain) { @MainActor in target.set($0) }
            .onFlow(\.flowMain, target.set)
            .onFlow(\.flowMainSave) { try await target.save($0) }
            .onFlow(\.flowMainSave) { @MainActor in try await target.save($0) }
            .onFlow(\.flowMainSave, target.save)
            .collectFlow(\.flowMain)
            .collectFlow(\.flowMainSave)
    }
}

/// Whether a flow's listener type, read the way `onFlow` reads it, is `Expected`.
private func listener<Tag, Closure, Expected>(
    of _: KeyPath<EnvironmentValues.Type, _FlowUpID<Tag, Closure>>,
    is _: Expected.Type
) -> Bool {
    Closure.self == Expected.self
}

/// Public surface only: the accessor's empty default and the two View
/// modifiers typechecking. Behavior (order, isolation, a throwing listener) is
/// hosted — CoreFlowHosted's FlowUp scenarios.
@MainActor
struct FlowUpTests {
    @Test func emptyDefaultCombinesToNoOp() async throws {
        EnvironmentValues().flowPing(1)
        EnvironmentValues().flowRefresh()
        try await EnvironmentValues().flowSave("x")
        EnvironmentValues().flowMain(2)
        try await EnvironmentValues().flowMainSave("y")
        EnvironmentValues().flowShared(3)
    }

    @Test func registrationAndAccumulationTypecheckInABody() {
        struct Probe: View {
            var body: some View {
                Text(verbatim: "probe")
                    .onFlow(\.flowPing) { _ in }
                    .onFlow(\.flowRefresh) {}
                    .onFlow(\.flowSave) { _ in }
                    .onFlow(\.flowMain) { _ in }
                    .onFlow(\.flowShared) { _ in }
                    .collectFlow(\.flowPing)
                    .collectFlow(\.flowRefresh)
                    .collectFlow(\.flowSave)
                    .collectFlow(\.flowMain)
                    .collectFlow(\.flowShared)
            }
        }
        _ = Probe()
    }

    @Test func aMainActorFlowHasAPlainListenerType() {
        #expect(listener(of: \.flowMain, is: ((Int) -> Void).self))
        #expect(listener(of: \.flowMainSave, is: ((String) async throws -> Void).self))
        // The two types differ, so the lines above can fail.
        #expect(!listener(of: \.flowMain, is: (@MainActor (Int) -> Void).self))
    }

    @Test func aListenerOfAMainActorFlowTypechecksInEverySpelling() {
        _ = MainActorListeners()
    }
}
