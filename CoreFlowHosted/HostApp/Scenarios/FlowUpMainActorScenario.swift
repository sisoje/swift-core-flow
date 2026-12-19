import CoreFlow
import SwiftUI

extension EnvironmentValues {
    @FlowUp var scenarioMainActorFlow: @MainActor (String) -> Void
}

/// A flow declared `@MainActor`, heard by a listener written as a plain closure.
struct FlowUpMainActorScenario: View {
    var body: some View {
        VStack {
            MainActorFlowCaller()
            MainActorFlowLeaf()
        }
        .collectFlow(\.scenarioMainActorFlow)
    }
}

struct MainActorFlowCaller: View {
    @Environment(\.scenarioMainActorFlow) private var flow
    @TestLog private var log

    var body: some View {
        Button("send") {
            log("send", "hi")
            flow("hi")
        }
    }
}

struct MainActorFlowLeaf: View {
    @TestState private var heard = ""

    var body: some View {
        Text(heard)
            .onFlow(\.scenarioMainActorFlow) { heard = $0 }
    }
}

#Preview {
    FlowUpMainActorScenario()
}
