import SwiftUI

extension TestScenario: View {
    var body: some View {
        switch self {
        case .queryViewGated: QueryViewSortScenario(gated: true)
        case .queryViewUngated: QueryViewSortScenario(gated: false)
        case .mockQueryResults: MockQueryResultsScenario()
        case .queryViewSectionedLive: QueryViewSectionedScenario(mocked: false)
        case .queryViewSectionedMocked: QueryViewSectionedScenario(mocked: true)
        case .queryViewInsert: QueryViewInsertScenario()
        case .lazyQuery: LazyQueryScenario()
        case .memoView: MemoViewScenario()
        case .flowUp: FlowUpScenario()
        case .flowUpThrows: FlowUpThrowsScenario()
        case .flowUpHeld: FlowUpHeldScenario()
        case .flowUpMainActor: FlowUpMainActorScenario()
        case .unstructuredTask: UnstructuredTaskScenario()
        case .shellCore: ShellCoreScenario()
        case .testState: TestStateScenario()
        case .testAction: TestActionScenario()
        case .testFocusState: TestFocusStateScenario()
        case .focusBinding: FocusBindingScenario()
        case .testAccessibilityFocusState: TestAccessibilityFocusStateScenario()
        case .testEnvironment: TestEnvironmentScenario()
        case .gestureState: GestureStateScenario()
        case .viewModifierCore: ViewModifierCoreScenario()
        }
    }
}
