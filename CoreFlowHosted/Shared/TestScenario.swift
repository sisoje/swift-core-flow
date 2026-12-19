/// Every hosted scenario the app can show, one case per scenario view.
enum TestScenario: Codable {
    case queryViewGated
    case queryViewUngated
    case mockQueryResults
    case queryViewSectionedLive
    case queryViewSectionedMocked
    case queryViewInsert
    case lazyQuery
    case memoView
    case flowUp
    case flowUpThrows
    case flowUpHeld
    case flowUpMainActor
    case unstructuredTask
    case shellCore
    case testState
    case testAction
    case testFocusState
    case focusBinding
    case testAccessibilityFocusState
    case testEnvironment
    case gestureState
    case viewModifierCore
}
